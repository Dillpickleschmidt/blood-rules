#!/usr/bin/env bash
# Capture the compiler invocations and diagnostics for an isolated repository.
set -euo pipefail
tool=$(realpath "${1:-build/blood-rules}")
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1
export COMPILER=$(command -v blood) CALLS="$tmp/calls"
mkdir "$tmp/bin" "$tmp/repo"
cat >"$tmp/bin/blood" <<'SH'
#!/usr/bin/env bash
printf '%s %s\n' "$PWD" "$*" >>"$CALLS"
exec "$COMPILER" "$@"
SH
chmod +x "$tmp/bin/blood"
export PATH=$tmp/bin:$PATH
cd "$tmp/repo"
git init -qb main

git config user.email test@example.invalid
git config user.name Test

check() {
    local expected=$1 status=0
    shift
    : >"$CALLS"
    "$tool" "$@" >"$tmp/out" 2>"$tmp/err" || status=$?
    if [[ $status -ne $expected ]]; then
        cat "$CALLS" "$tmp/out" "$tmp/err" >&2
        echo "Expected exit $expected, got $status" >&2
        exit 1
    fi
}
