#!/usr/bin/env bash
# Build the Blood grammar and Tree-sitter runtime as a standalone C library.
set -euo pipefail
here=$(dirname "$(realpath "$0")")
source "$here/fetch.sh"
out=${1:-"$here/../build/parser"}
mkdir -p "$out"
cd "$out"
if [[ -s include/tree_sitter/api.h && -s NOTICE && -s libbloodtree.a &&
      libbloodtree.a -nt "$here/build-parser.sh" && libbloodtree.a -nt "$here/fetch.sh" ]]; then
    exit 0
fi
revision=c3b7430d145ebedb7248e0b92a86780d14c8c211
grammar=https://raw.githubusercontent.com/anomalyco/blood/$revision/editors/tree-sitter
upstream=https://github.com/tree-sitter/tree-sitter
cc=${CC:-cc}
pids=()
mkdir -p cache/grammar/src
fetch "$grammar/grammar.js" cache/grammar/grammar.js 007a5a849c5c51ea44f922aa18b7c7f07eccc88c7fc68b976bda38326ef808f7 &
pids+=($!)
fetch "$grammar/src/scanner.c" cache/grammar/src/scanner.c 63b4bd8317f0d5f7c4eb933a6f0175ec2aeb244697b445eb07a72ac3d3705c5a &
pids+=($!)
fetch "$grammar/tree-sitter.json" cache/grammar/tree-sitter.json 5b0a26d9658d6caae8764d983de1e23ee4a436672822b48b82a472a742af643b &
pids+=($!)
fetch "$grammar/package.json" cache/grammar/package.json c3a1e0826f704f250371a1d643d0e11c20eb565dd6f4c40589db2c0abb0a9910 &
pids+=($!)
fetch "$upstream/releases/download/v0.26.9/tree-sitter-linux-x64.gz" cache/tree-sitter.gz 9ce82137caa65864e7ca8b869fd391cef88c9bd2a01c4371b9c4dd26c2585efb &
pids+=($!)
fetch https://codeload.github.com/tree-sitter/tree-sitter/tar.gz/refs/tags/v0.26.9 cache/runtime.tar.gz 8e14780500933f43d86662fcaa1b0ce99ebe9c220f4680bc929dce09a0e0cfc6 &
pids+=($!)
fetch "https://raw.githubusercontent.com/anomalyco/blood/$revision/LICENSE" cache/blood-LICENSE b1fe69afe2f6fe0884efc8936dab69bbdf3a319b3828a965ee1304fbd6a60021 &
pids+=($!)
for pid in "${pids[@]}"; do wait "$pid"; done

(
    cd cache
    tar -xzf runtime.tar.gz --strip-components=1 tree-sitter-0.26.9/lib tree-sitter-0.26.9/LICENSE
    gzip -dc tree-sitter.gz >tree-sitter
    chmod +x tree-sitter
    (cd grammar && ../tree-sitter generate)
    sha256sum --quiet -c <<'SUMS'
feebfd0cff6010f866b42178629c0fb814ee4d477c5c5c18d16a7d4fbdbdd634  grammar/src/parser.c
180b893c8734778fd32f372dfbc27bd6ad1cd2221f26150b31256ff6716320d2  grammar/src/tree_sitter/parser.h
b29c1c9fb7cc82f58c84b376df1297d6e2737a1d655fd356db0859e3c29c2fea  grammar/src/tree_sitter/alloc.h
31e60a1bff6f715afacce03b5b70efe42b58371b4f9595dd4af52a577ff9608c  grammar/src/tree_sitter/array.h
SUMS
    "$cc" -O2 -fPIC -Ilib/include -Ilib/src -c lib/src/lib.c -o runtime.o &
    runtime=$!
    "$cc" -O2 -fPIC -Igrammar/src -c grammar/src/parser.c -o parser.o &
    parser=$!
    "$cc" -O2 -fPIC -Igrammar/src -c grammar/src/scanner.c -o scanner.o
    wait "$runtime"
    wait "$parser"
    ar rcs libbloodtree.a parser.o scanner.o runtime.o
)
mkdir -p include/tree_sitter
cp cache/lib/include/tree_sitter/api.h include/tree_sitter/
{
    printf 'Tree-sitter 0.26.9\n\n'
    cat cache/LICENSE
    printf '\nUnicode support for Tree-sitter\n\n'
    cat cache/lib/src/unicode/LICENSE
    printf '\nBlood grammar\n\n'
    cat cache/blood-LICENSE
} >NOTICE
mv cache/libbloodtree.a .
