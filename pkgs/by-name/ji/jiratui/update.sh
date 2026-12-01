#!/usr/bin/env nix-shell
#! nix-shell -i bash -p curl jq nix-prefetch-github

set -euo pipefail

owner="whyisdifficult"
repo="jiratui"

latest_version=$(curl -s https://api.github.com/repos/${owner}/${repo}/releases/latest | jq -r '.tag_name')

if [[ "$latest_version" = "$UPDATE_NIX_OLD_VERSION" ]]; then
    echo "already up to date"
    exit 0
fi

#old_src_hash=$(nix-instantiate --eval -A jiratui.src.outputHash | tr -d '"')

src_hash=$(nix-prefetch-url "https://github.com/${owner}/${repo}/releases/download/$latest_version/${repo}-$latest_version.tar.bz2")
src_hash=$(nix-hash --to-sri --type sha256 "$src_hash")

cd "$(dirname "${BASH_SOURCE[0]}")"
sed -i default.nix -e "s|sha256 =.*|sha256 = \"$src_hash\"|"
sed -i default.nix -e "/ version =/s|\"${UPDATE_NIX_OLD_VERSION}\"|\"${latest_version}\"|"
