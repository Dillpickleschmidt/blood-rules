#!/usr/bin/env bash
# Compare what Git will commit with the check on the same files in a clean checkout.
source "$(dirname "$0")/fixture.sh"

mkdir src
echo 'Package { name: "sample", src: "src" }' > package.blood
cat >src/capture.blood <<'BLOOD'
/// Read the capture count.
namespace sample

test "the count starts empty" { assert true }
BLOOD
git add .
sed -i '/^test /d' src/capture.blood
mkdir bin
ln -s "$(command -v git)" bin/git
PATH=$PWD/bin check 1 --staged
grep -qF 'src/capture.blood:4:1 L03 error' "$tmp/out"
cp "$tmp/out" "$tmp/staged"
git restore --worktree src/capture.blood
git commit -qm 'add test fixture'
check 1
grep -F L03 "$tmp/out" | diff -u "$tmp/staged" -
git mv src/capture.blood src/capture_tests.blood
cat >src/capture.blood <<'BLOOD'
/// Read the capture count.
namespace sample
// test "inside a comment" { assert false }
pub fn banner() -> str { "test" }
BLOOD
git add src
PATH=$PWD/bin check 0 --staged
check 0
