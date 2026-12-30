#!/usr/bin/env bash
# Run the same checks on a developer machine and in CI.
set -euo pipefail
cd "$(dirname "$0")/.."
if [[ $# -gt 0 && ( $# -ne 2 || $1 != --base ) ]]; then
    echo 'Usage: tools/check.sh [--base REF]' >&2
    exit 2
fi
tools/toolchain.sh &
tools=$!
tools/format.sh --check &
format=$!
tools/build-parser.sh &
parser=$!
wait "$tools"
wait "$format"
wait "$parser"
export BLOOD_TOOLCHAIN=local BLOOD_OFFLINE=1
export PATH="$PWD/.cache/blood:$PWD/.cache:$PATH"
blood --version
bandage --version
bandage architecture --fail-on error
bandage dead-code --open-world --fail-on never
blood check
tools/build.sh
build/blood-rules "$@" &
lint=$!
blood test
wait "$lint"
for suite in staged headers projects traits cli failures; do
    "tests/$suite.sh"
    echo "passed $suite"
done
