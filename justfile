build:
    nh os build . -kK -o "${XDG_STATE_HOME:-$HOME/.local/state}/nix/eagle-build"

# Follow flake.lock. --update none keeps the running input pins; --update emx,llm-agents updates those inputs and keeps the rest
[arg("update", long="update", short="u")]
switch update="":
    #!/usr/bin/env bash
    set -euo pipefail
    update={{ quote(update) }}
    if [[ -z $update ]]; then
        exec nh os switch .
    fi
    names=()
    if [[ $update != none ]]; then
        IFS=, read -ra names <<< "$update"
    fi
    jq '
        ($ARGS.positional - (.nodes.root.inputs | keys)) as $unknown
        | if $unknown == [] then empty
          else "unknown inputs: \($unknown | join(", "))\n" | halt_error end
    ' flake.lock --args "${names[@]}"
    # The pins come from nix.registry in modules/base.nix, which registers every input.
    overrides="$(jq -r '
        .flakes[] | select(.from.id != "self" and (.from.id | IN($ARGS.positional[]) | not)) | .to as $t
        | ($t.path | capture("^(?<p>/nix/store/[^/]+)(/(?<d>.*))?$")) as $m
        | "--override-input", .from.id,
          ("path:\($m.p)?lastModified=\($t.lastModified)&narHash=\($t.narHash)"
           + (if $t.rev then "&rev=\($t.rev)" else "" end)
           + (if $m.d then "&dir=\($m.d)" else "" end))
    ' /etc/nix/registry.json --args "${names[@]}")"
    mapfile -t pins <<< "$overrides"
    if (( ${#names[@]} > 0 )); then
        nix flake update "${names[@]}"
    fi
    nh os switch . -- "${pins[@]}"

clean:
    nh clean all

# Update every input and pinned package. Shamela is separate because CI, whose downloads its site refuses, leaves it out
update:
    nix flake update
    nix run .#update-packages
    nix run .#update-packages -- shamela

upgrade:
    just update && just build && just switch

# Rollback to previous generation, or a specific one: just rollback 42
rollback gen="":
    #!/usr/bin/env bash
    if [ -z "{{gen}}" ]; then
        sudo nixos-rebuild switch --rollback
    else
        sudo nix-env --profile /nix/var/nix/profiles/system --switch-generation "{{gen}}" && sudo /nix/var/nix/profiles/system/bin/switch-to-configuration switch
    fi

# List available NixOS generations
generations:
    sudo nix-env --list-generations --profile /nix/var/nix/profiles/system

# Explain a failed switch: list failed units (system + user) and their journal
why:
    #!/usr/bin/env bash
    set -euo pipefail

    found=0
    for scope in system user; do
        if [ "$scope" = user ]; then
            units="$(systemctl --user --failed --no-legend --plain | awk '{print $1}')"
            jctl=(journalctl --user -b -n 50 --no-pager)
        else
            units="$(systemctl --failed --no-legend --plain | awk '{print $1}')"
            jctl=(journalctl -b -n 50 --no-pager)
        fi

        while read -r unit; do
            [ -z "$unit" ] && continue
            found=1
            echo
            echo "=== $scope: $unit ==="
            "${jctl[@]}" -u "$unit"
        done <<< "$units"
    done

    [ "$found" -eq 1 ] || echo "No failed units. Nothing to explain."

emx:
    nh os switch . -- --override-input emx path:$HOME/code/emx && emx

# Sync nixbuild.net account substituters from the flake (modules/infrastructure/caches.nix).
# Account level is required: ssh-env settings are ignored for ssh-ng remote-store builds.
nixbuild-sync-caches:
    #!/usr/bin/env bash
    set -euo pipefail
    ssh() { sudo ssh -i /etc/ssh/ssh_host_ed25519_key -o IdentitiesOnly=yes hatim@eu.nixbuild.net "$@"; }
    caches="$(nix eval --json .#caches)"
    current_subs="$(ssh api settings substituters --show | jq -r '.substituters[]')"
    for s in $(jq -r '.substituters[]' <<< "$caches"); do
        grep -qxF "$s" <<< "$current_subs" || ssh api settings substituters --add "$s" > /dev/null
    done
    current_keys="$(ssh api settings trusted-public-keys --show | jq -r '.trustedPublicKeys[]')"
    for k in $(jq -r '."trusted-public-keys"[]' <<< "$caches"); do
        grep -qxF "$k" <<< "$current_keys" || ssh api settings trusted-public-keys --add "$k" > /dev/null
    done
    ssh api settings substituters --show
    ssh api settings trusted-public-keys --show

# Reconcile ~/.vscode/extensions with the flake (modules/vscode.nix).
# Extensions live outside the system closure, so a broken one cannot block a rebuild.
vscode-sync:
    #!/usr/bin/env bash
    set -euo pipefail
    target="$HOME/.vscode/extensions"
    link="${XDG_STATE_HOME:-$HOME/.local/state}/nix/vscode-extensions"
    mkdir -p "$(dirname "$link")" "$target"
    nix build --out-link "$link" .#vscode-extensions
    store="$(readlink -f "$link")/share/vscode/extensions"
    find "$target" -maxdepth 1 -type l -lname '/nix/store/*' -delete
    for ext in "$store"/*; do
        ln -sfn "$ext" "$target/$(basename "$ext")"
    done
    rm -f "$target/extensions.json" "$target/.init-default-profile-extensions"
    code --list-extensions > /dev/null
    echo "linked $(find "$store" -maxdepth 1 -mindepth 1 | wc -l) extensions"

# Show packages that would be rebuilt for system configuration (with nix-community cache)
forecast:
    nix-forecast -c ".#nixosConfigurations.eagle" -b https://cache.nixos.org -b https://nix-community.cachix.org -s | grep -v "\.service\|\.conf\|\.pub\|\.rules\|\.d\|\.sh\|\.pam\|\.json"

# Install Claude plugins declared in settings.json; report undeclared ones
claude-plugins:
    #!/usr/bin/env bash
    set -euo pipefail
    settings=home/hatim/claude/settings.json
    known="$(claude plugin marketplace list --json)"
    jq -r --argjson known "$known" '.extraKnownMarketplaces | to_entries[]
        | select(.key as $k | $known | map(.name) | index($k) | not)
        | .value.source | .repo // .url // .path' "$settings" |
    while read -r src; do
        claude plugin marketplace add "$src"
    done
    installed="$(claude plugin list --json | jq '[.[] | select(.scope == "user") | .id]')"
    jq -r --argjson installed "$installed" '.enabledPlugins | to_entries[]
        | select(.key as $k | $installed | index($k) | not)
        | "\(.key)\t\(.value)"' "$settings" |
    while IFS=$'\t' read -r id enabled; do
        claude plugin install -s user "$id"
        [ "$enabled" = true ] || claude plugin disable -s user "$id"
    done
    jq -r --slurpfile s "$settings" '.[] | select(.scope == "user" and (.id | in($s[0].enabledPlugins) | not))
        | "undeclared plugin: \(.id)"' <<< "$(claude plugin list --json)"
    jq -r --slurpfile s "$settings" '($s[0].extraKnownMarketplaces + ($s[0].enabledPlugins | with_entries(.key |= split("@")[1]))) as $d
        | .[] | select(.name | in($d) | not) | "undeclared marketplace: \(.name)"' <<< "$(claude plugin marketplace list --json)"

# Print agent-skills manifest entries for skills installed with `npx skills add -g`.
skills-promote:
    #!/usr/bin/env bash
    set -euo pipefail
    lock=home/hatim/agents/.skill-lock.json
    entries="$(jq -c '[.skills | to_entries[] | select(.value.sourceType == "github")
        | (.value.source | ascii_downcase | split("/")) as [$owner, $repo]
        | {name: .key, $owner, $repo, path: .value.skillPath,
           skill: (.value.skillPath | split("/") | if length > 1 then .[-2] | ascii_downcase else $repo end)}]' "$lock")"
    if [[ $entries == "[]" ]]; then
        echo "nothing to promote in $lock"
        exit 0
    fi
    system="$(nix eval --raw --impure --expr builtins.currentSystem)"
    versions="$(ENTRIES="$entries" nix eval --json --impure --inputs-from . "agents-nix#agent-skills.$system.github" \
        --apply "g: map (e: (g.\${e.owner}.\${e.repo}.\${e.skill} or { version = null; }).version) (builtins.fromJSON (builtins.getEnv \"ENTRIES\"))")"
    jq -r --argjson v "$versions" 'def q: if test("^[A-Za-z_][A-Za-z0-9_-]*$") then . else @json end;
        to_entries[] | .value as $e | $v[.key] as $ver
        | if $ver == null then "missing: \($e.name) (\($e.owner)/\($e.repo) \($e.path))"
          else "\($e.name | q) = github.\($e.owner | q).\($e.repo | q).\($e.skill | q);" end' <<< "$entries"
    jq -r --argjson v "$versions" 'to_entries[] | select($v[.key] != null) | "\(.value.name): agents.nix pins \($v[.key])"' <<< "$entries" >&2
    echo "Add the lines above to the manifest in modules/agent-skills.nix, then run: npx skills remove -g <name>..." >&2
