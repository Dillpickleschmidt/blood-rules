#!/usr/bin/env bash
# Prepare the verification tools inside this checkout.
set -euo pipefail
cd "$(dirname "$0")/.."
source tools/fetch.sh
mkdir -p .cache
cd .cache

compiler() {
    local url=https://github.com/anomalyco/blood/releases/download/v0.0.28/blood-0.0.28-linux-x86_64.tar.gz
    local digest=6722f48ec0407017595c0539682077132385607710f1657e3766884a6483365b
    fetch "$url" blood.tar.gz "$digest"
    if [[ ! blood/ready -nt blood.tar.gz || ! -x blood/blood ]]; then
        mkdir -p blood
        tar -xzf blood.tar.gz -C blood
        touch blood/ready
    fi
}

architecture() {
    local url=https://github.com/anveld-dev/bandage/releases/download/v0.3.2/bandage-linux-x86_64.tar.gz
    local digest=4da31f48cc2dc969cf232aa2c87f689bb8029cabb8216953aed4f25d2b51c78a
    fetch "$url" bandage.tar.gz "$digest"
    if [[ ! bandage -nt bandage.tar.gz || ! -x bandage ]]; then
        tar --no-same-owner -xzf bandage.tar.gz bandage
        touch bandage
    fi
}

compiler &
pid=$!
architecture
wait "$pid"
