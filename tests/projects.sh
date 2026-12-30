#!/usr/bin/env bash
# Check the exact compiler invocations and file paths in a mixed repository.
source "$(dirname "$0")/fixture.sh"

package() {
    local dir=$1 name=$2
    mkdir -p "$dir/src"
    echo "Package { name: \"$name\", src: \"src\" }" >"$dir/package.blood"
    cat >"$dir/src/lib.blood" <<BLOOD
/// Count the samples.
namespace $name
pub fn count() -> u64 { 1 }
BLOOD
}

package library/pkg/left left
package library/pkg/right right
package library/pkg/left/nested nested
package utility health
package examples/set/foo/bar other
echo 'Workspace { members: ["pkg/*"] }' >library/workspace.blood
echo 'Workspace { members: ["set/**"] }' >examples/workspace.blood
for dir in left right; do
    echo 'pub fn flags(a: bool, b: bool) -> bool { a && b }' >>"library/pkg/$dir/src/lib.blood"
done
sed -i '/^pub fn flags/i // blood-rules expect B02: The interface fixes the parameter order.' library/pkg/left/src/lib.blood
sed -i 's/{ 1 }/{ "bad" }/' library/pkg/left/nested/src/lib.blood
git add .
check 0 --staged
test ! -s "$CALLS"
check 1
cat >"$tmp/expected" <<EOF
$PWD/examples --json lint
$PWD/library --json lint
$PWD/library/pkg/left/nested --json lint
$PWD/utility --json lint
EOF
diff -u "$tmp/expected" "$CALLS"
grep -F 'library/pkg/left/nested/src/lib.blood:3:' "$tmp/out" | grep -q type_mismatch
grep -q '^library/pkg/right/src/lib.blood:4:1 B02 ' "$tmp/out"
test "$(grep -c ' B02 ' "$tmp/out")" = 1
sed -i 's/{ "bad" }/{ 1 }/' library/pkg/left/nested/src/lib.blood
sed -i '/^pub fn flags/d' library/pkg/right/src/lib.blood
check 0

package library/spare spare
echo 'Workspace { members: ["pkg/left", "pkg/right"] }' >library/workspace.blood
check 0
grep -qxF "$PWD/library/spare --json lint" "$CALLS"
test "$(wc -l <"$CALLS")" = 5

printf '/// Read example data.\nnamespace extra\nfn bad() -> u64 { true }\n' > utility/extra.blood
check 2
grep -q '^utility/extra.blood coverage incomplete .*outside the source directory' "$tmp/out"
sed -i 's/src: "src"/src: "."/' utility/package.blood
check 1
grep -q '^utility/extra.blood:3:.*type_mismatch' "$tmp/out"
rm utility/extra.blood

printf '/// More samples.\nnamespace loose\n' >orphan.blood
check 2
grep -q '^orphan.blood coverage incomplete' "$tmp/out"
rm orphan.blood
package library main_package
check 2
grep -q "must list '.'" "$tmp/out"
echo 'Workspace { members: [".", "pkg/*"] }' >library/workspace.blood
check 0

git add .
git commit -qm 'add the mixed workspace'
echo 'pub trait Count { fn count(x: Self) -> u64 }' >>utility/src/lib.blood
echo 'pub trait Read { fn read(x: Self) -> u64 }' >>library/pkg/left/src/lib.blood
git add utility library/pkg/left
echo 'invalid input' >>library/pkg/right/src/lib.blood
mkdir "$tmp/scratch"
TMPDIR="$tmp/scratch" check 1 --staged
grep -q ' L16 .*left.Read' "$tmp/out"
grep -qF "$PWD/utility --json show" "$CALLS"
grep -F "$tmp/scratch/" "$CALLS" | grep -qF '/library --json show'
test "$(wc -l <"$CALLS")" = 2

git restore library/pkg/right
package library/pkg/extra extra
echo 'library/pkg/extra/' >>.git/info/exclude
TMPDIR="$tmp/scratch" check 1 --staged
grep -F "$tmp/scratch/" "$CALLS" | grep -qF '/library --json show'

echo 'Workspace { members: [".", "pkg/left", "pkg/right", "pkg/extra"] }' >library/workspace.blood
git add library/workspace.blood
check 2 --staged
grep -q '^library coverage incomplete .*pkg/extra' "$tmp/out"

git restore --staged --worktree library
echo 'invalid input' >>utility/src/lib.blood
cat >"$tmp/bin/blood" <<'SH'
#!/usr/bin/env bash
test ! -e ../library || exit 1
exec "$COMPILER" "$@"
SH
check 1 --staged
grep -q ' L16 .*health.Count' "$tmp/out"
