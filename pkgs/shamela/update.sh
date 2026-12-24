# shellcheck shell=bash
# Moves package.nix to the newest Linux release. Run it from the repository root.
package=pkgs/shamela/package.nix

field() { sed -n "s/^  $1 = \"\(.*\)\";\$/\1/p" "$package"; }
fetch() { curl --fail --silent --show-error --location --retry 5 --max-time 60 "$1"; }
fail() {
  echo "error: $1" >&2
  exit 1
}

version=$(field version)
build=$(field build)

# The page comes from a cache that can be weeks old; an unseen query string
# gets a current copy.
page=$(fetch "https://shamela.ws/page/download?$(date +%s)")
latest=$(grep -oP 'shamela-linux-\K[0-9.]+(?=\.tar\.xz)' <<<"$page" | sort -V | tail -n 1) ||
  fail "the download page links to no Linux release"

if [[ $(printf '%s\n' "$version" "$latest" | sort -V | tail -n 1) == "$version" ]]; then
  # The program compares its build number with this one to offer an update.
  released=$(fetch https://dev.shamela.ws/versions/linux.php | cut -d '|' -f 2)
  [[ $released =~ ^[0-9]+$ ]] || fail "the update check returned no build number"
  ((released <= build)) ||
    fail "build $released is out, but the download page has nothing newer than $version (build $build)"
  echo "$version (build $build) is the newest release"
  exit 0
fi

download=$(nix --extra-experimental-features nix-command store prefetch-file --json \
  "https://dev.shamela.ws/downloads/shamela-linux-$latest.tar.xz")
hash=$(jq -r .hash <<<"$download")
new_build=$(tar -tf "$(jq -r .storePath <<<"$download")" |
  sed -n 's|^shamela/app/linux/64/\([0-9]\+\)/.*|\1|p' | sort -n | tail -n 1)
[[ -n $new_build ]] || fail "release $latest has no program under app/linux/64"

sed -i \
  -e "s|^  version = \".*\";|  version = \"$latest\";|" \
  -e "s|^  build = \".*\";|  build = \"$new_build\";|" \
  -e "s|^      hash = \"sha256-.*\";|      hash = \"$hash\";|" \
  "$package"
echo "$version (build $build) -> $latest (build $new_build)"
