#!/usr/bin/env bash
# Distinguish a type from a fetched package from a local type with a similar name.
source "$(dirname "$0")/fixture.sh"

export XDG_CACHE_HOME="$tmp/cache" GIT_ALLOW_PROTOCOL=file
git init -qb main "$tmp/common"
echo 'Package { name: "common", version: "0.1.0" }' >"$tmp/common/package.blood"
cat >"$tmp/common/order.blood" <<'BLOOD'
/// Identify orders.
namespace common

@derive(Copy)
pub struct Order { pub id: u64 }
BLOOD
git -C "$tmp/common" add .
git -C "$tmp/common" -c user.name=Test -c user.email=test@example.invalid commit -qm 'add orders'
rev=$(git -C "$tmp/common" rev-parse HEAD)
cat >package.blood <<BLOOD
Package {
    name: "client"
    src: "src"
    deps: [Dep { name: "common", source: .Git { url: "file://$tmp/common", rev: "$rev" } }]
}
BLOOD
mkdir src
cat >src/local.blood <<'BLOOD'
/// Represent local orders.
namespace commoner

@derive(Copy)
pub struct Order { pub id: u64 }
BLOOD
env -u BLOOD_OFFLINE blood pkg lock
git add .
git commit -qm 'use a locked package'
cat >src/orders.blood <<'BLOOD'
/// Get order numbers.
namespace client

pub trait OrderExt { fn number(order: Self) -> u64 }
impl OrderExt for common.Order { fn number(order: common.Order) -> u64 { order.id } }

pub trait LocalExt { fn id(order: Self) -> u64 }
impl LocalExt for commoner.Order { fn id(order: commoner.Order) -> u64 { order.id } }
BLOOD
git add .
check 1 --staged
test "$(wc -l <"$CALLS")" = 1
grep -q ' L16 .*client.LocalExt' "$tmp/out"
test "$(wc -l <"$tmp/out")" = 1
cp "$tmp/out" "$tmp/staged"
check 1
diff -u "$tmp/staged" "$tmp/out"
