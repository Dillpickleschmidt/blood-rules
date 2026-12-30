#!/usr/bin/env bash
# Run the upstream Bloodier CLI with the same parser and dependencies in CI and locally.
set -euo pipefail
cd "$(dirname "$0")/.."
source tools/fetch.sh
dir=.cache/bloodier
mkdir -p "$dir"
if [[ ! "$dir/ready" -nt tools/format.sh ]]; then
    fetch https://codeload.github.com/onurceri/bloodier/tar.gz/refs/tags/v0.5.0 "$dir/bloodier.tar.gz" ef4fdf32dc34e6974ef23f707775c8d4f53f442b146659ce4dd43985885528e6 &
    formatter=$!
    fetch https://registry.npmjs.org/prettier/-/prettier-3.10.3.tgz "$dir/prettier.tgz" ffa3b7561988ecf005bf73684c2a04364470f11c8c12834224bc8915d797467c &
    prettier=$!
    fetch https://registry.npmjs.org/web-tree-sitter/-/web-tree-sitter-0.27.3.tgz "$dir/web-tree-sitter.tgz" 8f7c536178c3cfa411d68bd0fa34712ed8cc73c1cedc779d65a35751097d4018
    wait "$formatter"
    wait "$prettier"
    (
        cd "$dir"
        tar -xzf bloodier.tar.gz --strip-components=1
        for name in prettier web-tree-sitter; do
            mkdir -p "node_modules/$name"
            tar -xzf "$name.tgz" --strip-components=1 -C "node_modules/$name"
        done
        cp assets/tree-sitter-blood.wasm node_modules/web-tree-sitter/web-tree-sitter.wasm src/
        touch ready
    )
fi
exec node "$dir/src/cli.mjs" "${1:---check}" package.blood src/*.blood
