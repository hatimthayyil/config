#!/usr/bin/env bash
# Usage: update.sh <update>
# Applies .#ci.updates.<update> and writes `changed`, `key` and `installable`,
# the flake output to build, to GITHUB_OUTPUT.
set -euo pipefail

spec=$(nix eval --json ".#ci.updates.$1")
package=$(jq -r '.package // empty' <<<"$spec")
trigger=$(jq -r '.trigger // empty' <<<"$spec")
mapfile -t inputs < <(jq -r '.inputs[]' <<<"$spec")

eagle=.#nixosConfigurations.eagle
if [[ -n $package ]]; then
  subject=$package
  installable=$eagle.pkgs.$package
else
  subject=$trigger
  installable=$eagle.config.system.build.toplevel
fi

current() {
  if [[ -n $package ]]; then
    nix eval --raw "$installable.version"
  else
    jq -er --arg input "$trigger" '.nodes[.nodes.root.inputs[$input]].locked.rev' flake.lock
  fi
}

before=$(current)
if [[ -n $package ]]; then
  nix run .#update-packages -- "$package"
elif ((${#inputs[@]})); then
  nix flake update "${inputs[@]}"
else
  nix flake update
  nix run .#update-packages
fi
after=$(current)

{
  if [[ $before == "$after" ]]; then
    echo "changed=false"
  else
    echo "changed=true"
  fi
  echo "key=$subject@$after on $(git rev-parse HEAD)"
  echo "installable=$installable"
} >>"$GITHUB_OUTPUT"
