#!/usr/bin/env bash
# Build the CLI with its native syntax reader.
set -euo pipefail
cd "$(dirname "$0")/.."
tools/build-parser.sh
if [[ ! build/libsyntax.a -nt build/parser/libbloodtree.a ||
      ! build/libsyntax.a -nt src/syntax.c || ! build/libsyntax.a -nt tools/build.sh ]]; then
    "${CC:-cc}" -O2 -Wall -Wextra -Werror -Ibuild/parser/include -c src/syntax.c -o build/syntax.o
    ar rcs build/syntax.a build/syntax.o
    mv build/syntax.a build/libsyntax.a
fi
BLOOD_CPU=generic blood build --release -o build/blood-rules
