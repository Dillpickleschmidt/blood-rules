#!/usr/bin/env bash
# Check only selected headers in a repository with no complete Blood project.
source "$(dirname "$0")/fixture.sh"

mkdir 'source files' vendor bin
ln -s "$(command -v git)" bin/git
path='source files/[1].blood'
printf '/// SPDX-License-Identifier: MIT\nnamespace demo\n' >"$path"
printf '/// Copyright 2026\nnamespace demo\n' >copyright.blood
printf '/// @internal\nnamespace demo\n' >internal.blood
printf '/// Read samples.\nnamespace demo\ntest "read" { assert true }\n' >BadName.blood
printf '/// Read samples.\nnamespace demo\n' >'source files/1.blood'
echo 'namespace invalid' >vendor/generated.blood
echo 'Package { name: "template" }' >package.blood
ln -s internal.blood link.blood
git add .
git commit -qm 'add fixtures'

printf '/// Read samples.\nnamespace demo\n' >"$path"
PATH=$PWD/bin check 0 --only L02 -- "$path" BadName.blood package.blood
PATH=$PWD/bin check 1 --only L02 --staged -- "$path" copyright.blood internal.blood BadName.blood
test ! -s "$CALLS"
test "$(wc -l <"$tmp/out")" = 3
for name in "$path" copyright.blood internal.blood; do
    grep -Fq "$name:1:1 L02 error" "$tmp/out"
done
git add "$path"
printf 'namespace demo\n' >"$path"
PATH=$PWD/bin check 0 --only L02 --staged -- "$path"
check 1 --only L02 -- "$path"
printf '// blood-rules expect L02: The tool supplies the description.\nnamespace demo\n' >"$path"
check 0 --only L02 -- "$path"
sed -i '/^namespace/i /// Read samples.' "$path"
check 1 --only L02 -- "$path"
grep -q 'L02 has no matching' "$tmp/out"

check 2 --only L02 -- ../escape.blood
check 2 --only L02 -- missing.blood
check 2 --only L02 -- link.blood
check 2 --only L02 --staged -- link.blood
check 2 --only L02 --staged -- other.blood
check 2 --only L02 --
check 2 --only L99 -- "$path"
cd vendor
check 2 --only L02 -- generated.blood
grep -q 'Git root' "$tmp/err"
