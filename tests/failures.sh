#!/usr/bin/env bash
# Ensure incomplete reports cannot turn an unchecked site into a passing check.
source "$(dirname "$0")/fixture.sh"

mkdir src
echo 'Package { name: "sample", src: "src" }' > package.blood
cat >src/sample.blood <<'BLOOD'
/// Read sample counts.
namespace sample

// blood-rules expect L16: The external API specifies this interface.
pub trait Count { fn count(x: Self) -> u64 }
pub trait Size { fn size(x: Self) -> u64 }

test "samples are available" { assert true }
BLOOD
git add .
cat >"$tmp/bin/blood" <<'SH'
#!/usr/bin/env bash
echo "$PWD" >>"$CALLS"
printf '%s\n' "$REPORT"
exit "${STATUS:-0}"
SH
export REPORT='{"ok":true,"count":2,"items":[
{"target":"sample.Count","edges":"impls","count":0,"callers":[]},
{"target":"sample.Count","edges":"impls","count":0,"callers":[]}]}'
echo '/// Unstaged comment.' >>src/sample.blood
check 2 --staged
grep -q 'unexpected Blood result' "$tmp/out"
grep -q ' L03 error ' "$tmp/out"
if grep -q 'no matching' "$tmp/out"; then exit 1; fi
test ! -d "$(cat "$CALLS")"
STATUS=1 check 2 --staged
grep -q 'trait query failed' "$tmp/out"
test ! -d "$(cat "$CALLS")"

cat >src/sample.blood <<'BLOOD'
/// Select the sample set.
namespace sample
// blood-rules expect B02: An external interface fixes the order.
pub fn flags(a: bool, b: bool) -> bool { a && b }
BLOOD
git add .
export REPORT='{"schema_version":1,"count":0,"errors":0,"warnings":0,"advice":0,"findings":[]}'
STATUS=1 check 2
grep -q 'coverage incomplete' "$tmp/out"
if grep -q 'no matching' "$tmp/out"; then exit 1; fi
REPORT='invalid' check 2
REPORT='{"schema_version":2,"count":0,"errors":0,"warnings":0,"advice":0,"findings":[]}' check 2
REPORT='{"schema_version":1,"count":1,"errors":0,"warnings":0,"advice":1,"findings":[]}' check 2
REPORT='{"schema_version":1,"count":1,"errors":0,"warnings":1,"advice":0,"findings":[
{"rule":"bool_param_flag","severity":"warning","message":"a warning","span":{"file":"src/sample.blood","line":4,"col":1}}
]}' check 1
grep -q ' bool_param_flag warning ' "$tmp/out"
grep -q 'B02 has no matching' "$tmp/out"

echo '/// Invalid input.
namespace sample
pub fn missing(' >src/sample.blood
git add .
check 2 --staged
grep -q 'syntax error' "$tmp/err"
test ! -s "$CALLS"
