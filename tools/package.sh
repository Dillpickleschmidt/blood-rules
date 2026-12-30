#!/usr/bin/env bash
# Pack the verified binary with the licenses of its linked dependencies.
set -euo pipefail
cd "$(dirname "$0")/.."
version=$(build/blood-rules --version)
archive="blood-rules-${version#blood-rules }-linux-x86_64.tar.gz"
mkdir -p build/dist
dir=$(mktemp -d build/package.XXXXXXXX)
trap 'rm -rf "$dir"' EXIT
cp build/blood-rules LICENSE README.md "$dir"
{
    cat build/parser/NOTICE
    printf '\nBlood compiler runtime\n\n'
    cat .cache/blood/LICENSE .cache/blood/THIRD-PARTY-NOTICES.md .cache/blood/UNICODE-LICENSE.txt
} >"$dir/NOTICE"
tar --sort=name --mtime=@0 --owner=0 --group=0 --numeric-owner -czf "build/dist/$archive" \
    -C "$dir" blood-rules LICENSE NOTICE README.md
cd build/dist
sha256sum "$archive" >"$archive.sha256"
sha256sum --check "$archive.sha256"
