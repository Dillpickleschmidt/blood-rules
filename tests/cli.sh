#!/usr/bin/env bash
# Verify CLI behavior with a real compiler and an isolated Git repository.
source "$(dirname "$0")/fixture.sh"

check 0 --help
grep -q -- '--staged' "$tmp/out"
check 0 --explain unnecessary-box
grep -q L08 "$tmp/out"
check 2 --explain L23
check 2 --staged --base main

mkdir src
echo 'Package { name: "seven", src: "src" }' >package.blood
echo '{"lexicon": true}' >blood-lint.json
cat >src/example.blood <<'BLOOD'
/// Demonstrate ownership and return values.
namespace seven

@derive(Copy)
priv struct DeviceCtx { id: u64 }
priv service DeviceCtrl { fn reset() }
priv trait DeviceErr { fn number(value: Self) -> u64 }

pub struct ExportOpts {
    pub label: str
}

@derive(Copy)
pub struct BigCopy {
    pub a: u64
    pub b: u64
    pub c: u64
    pub d: u64
    pub e: u64
    pub f: u64
    pub g: u64
    pub h: u64
    pub i: u64
    pub j: u64
}

pub fn bool_flag(a: bool, b: bool) -> bool {
    a && b
}

pub fn read_len(s: str) -> u64 {
    s.len()
}

pub fn clone_arg(s: str) -> u64 {
    read_len(s.clone())
}

pub struct Boom {}

priv fn might_fail() fails { Boom } {
    fail Boom {}
}

pub fn ignore_try() {
    let _ = try might_fail()
}

pub fn pure_stmt(s: str) -> u64 {
    s.is_empty()
    1
}
BLOOD
git add .
git commit -qm 'add example'
check 1
for id in B01 B02 B03 B04 B05 B06 B07; do
    grep -q " $id error " "$tmp/out" || { cat "$tmp/out" "$tmp/err"; exit 1; }
done
for name in ExportOpts DeviceCtx DeviceCtrl DeviceErr; do
    grep -q " B05 error .*seven\.$name" "$tmp/out"
done
cp "$tmp/out" first
check 1 --base HEAD
diff -u first "$tmp/out"
check 2 --base unknown-ref

cat >src/example.blood <<'BLOOD'
/// Check the import options.
namespace seven
// blood-rules expect B02: The exported interface fixes the argument order.
pub fn options(a: bool, b: bool) -> bool { a && b }
BLOOD
check 0
sed -i 's/b: bool/b: u64/;s/a && b/a \&\& b > 0/' src/example.blood
git add src
check 0 --staged
check 1
grep -q 'B02 has no matching' "$tmp/out"

echo 'Package { name: "seven", src: "src", ffi: Ffi {} }' >package.blood
cat >src/example.blood <<'BLOOD'
/// Read a counter through an unsafe layer.
namespace seven

service Counter { fn read() -> u64 }
layer Raw: Counter needs { std.Unsafe } { fn read() -> u64 { 1 } }

pub fn main() {
    provide { Raw, std.Unsafe } { let _ = Counter.read() }
}
BLOOD
check 1
grep -q ' L22 error ' "$tmp/out"
sed -i 's/Raw, std.Unsafe/std.Unsafe, Raw/' src/example.blood
check 1
grep -q ' L22 error ' "$tmp/out"
sed -i '/provide {/i\    // SAFETY: The caller has exclusive access to the counter.' src/example.blood
check 0

cat >src/example.blood <<'BLOOD'
/// Check the import options.
namespace seven
pub fn count() -> u64 { "bad type" }
BLOOD
check 1
grep -q 'type_mismatch' "$tmp/out"
sed -i 's/"bad type"/42/' src/example.blood
echo '{invalid' >blood-lint.json
check 2
grep -q 'blood --json lint' "$tmp/out"
