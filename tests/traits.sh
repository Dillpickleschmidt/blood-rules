#!/usr/bin/env bash
# Verify which production implementations the compiler sees at commit time.
source "$(dirname "$0")/fixture.sh"

mkdir -p models/src stores/src
echo 'Workspace { members: ["models", "stores"] }' >workspace.blood
echo 'Package { name: "models", src: "src" }' >models/package.blood
cat >models/src/lib.blood <<'BLOOD'
/// Define external record types.
namespace models

@derive(Copy)
pub struct Record { pub id: u64 }
BLOOD
cat >stores/package.blood <<'BLOOD'
Package {
    name: "stores"
    src: "src"
    deps: [Dep { name: "models", source: .Path { path: "../models" } }]
}
BLOOD
cat >stores/src/types.blood <<'BLOOD'
/// Store the samples.
namespace stores

@derive(Copy)
pub struct Samples { pub n: u64 }
@derive(Copy)
pub struct Frames { pub n: u64 }
@derive(Copy)
pub struct Packet<T> { pub value: T }
BLOOD
git add .
git commit -qm 'add models'
git switch -qc topic

mkdir .cache
echo .cache/ >>.git/info/exclude
echo 'namespace sample' >.cache/compiler_example.blood
echo 'Package { name: "sample" }' >.cache/package.blood

file=stores/src/traits.blood
cat >"$file" <<'BLOOD'
/// Read records from sample stores.
namespace stores

pub trait Count { fn n(x: Self) -> u64 }
pub trait Size { fn size(x: Self) -> u64 }
pub trait RecordExt { fn key(x: Self) -> u64 }
pub trait SamplesExt { fn len(x: Self) -> u64 }

impl Count for Samples { fn n(x: Samples) -> u64 { x.n } }
impl Count for Frames { fn n(x: Frames) -> u64 { x.n } }
impl Size for Packet<u64> { fn size(x: Packet<u64>) -> u64 { x.value } }
impl Size for Packet<u8> { fn size(x: Packet<u8>) -> u64 { x.value.to_u64() } }
impl RecordExt for models.Record { fn key(x: models.Record) -> u64 { x.id } }
impl SamplesExt for Samples { fn len(x: Samples) -> u64 { x.n } }
BLOOD
cat >stores/src/traits_tests.blood <<'BLOOD'
/// Simulate the sample store in tests.
namespace stores

@derive(Copy)
priv struct Fake { n: u64 }
impl SamplesExt for Fake { fn len(x: Fake) -> u64 { x.n } }
BLOOD
git add .
check 1 --staged
test "$(wc -l <"$CALLS")" = 1
grep -qF "$PWD --json show --callers --kind impls -- stores.Count stores.Size stores.RecordExt stores.SamplesExt" "$CALLS"
grep ' L16 ' "$tmp/out" >"$tmp/first"
test "$(wc -l <"$tmp/first")" = 2
grep -q 'stores.Size' "$tmp/first"
grep -q 'stores.SamplesExt' "$tmp/first"

second='impl SamplesExt for Frames { fn len(x: Frames) -> u64 { x.n } }'
echo "$second" >>"$file"
mkdir "$tmp/scratch"
TMPDIR="$tmp/scratch" check 1 --staged
grep -qF "$tmp/scratch/" "$CALLS"
diff -u "$tmp/first" "$tmp/out"
test ! -d "$(cut -d' ' -f1 "$CALLS")"
test -z "$(ls -A "$tmp/scratch")"
git restore --worktree "$file"
printf '/// Count frames.\nnamespace stores\n%s\n' "$second" >stores/src/frames.blood
check 1 --staged
diff -u "$tmp/first" "$tmp/out"
echo 'stores/src/frames.blood' >.gitignore
git add .gitignore
check 1 --staged
diff -u "$tmp/first" "$tmp/out"
mkdir stores/src/nested
mv stores/src/frames.blood stores/src/nested/
check 1 --staged
diff -u "$tmp/first" "$tmp/out"
mv stores/src/nested/frames.blood stores/src/
rmdir stores/src/nested
git rm -qf .gitignore
check 1
test "$(grep -c ' L16 ' "$tmp/out")" = 1
grep -q 'stores.Size' "$tmp/out"

git add .
git commit -qm 'add traits'
check 1 --base main
grep -q 'stores.Size' "$tmp/out"
echo >>"$file"
git add "$file"
check 0 --staged
test ! -s "$CALLS"

sed -i '/^pub trait Size/i // blood-rules expect L16: A package interface fixes this contract.' "$file"
git add "$file"
check 0 --staged
test ! -s "$CALLS"
check 0 --base main
git commit -qm 'document the package interface'
echo 'impl Size for Frames { fn size(x: Frames) -> u64 { x.n } }' >>"$file"
git add .
check 0 --staged
test ! -s "$CALLS"
check 1
grep -q 'L16 has no matching' "$tmp/out"
sed -i '/^\/\/ blood-rules/d' "$file"
git add .
git commit -qm 'support frames'
check 0 --base main
git worktree add -q --detach "$tmp/worktree" HEAD
cd "$tmp/worktree"
echo 'pub trait Empty { fn empty(x: Self) -> bool }' >>"$file"
git add "$file"
check 1 --staged
grep -q 'stores.Empty' "$tmp/out"
grep -qF "$PWD --json show" "$CALLS"
