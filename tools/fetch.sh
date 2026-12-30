#!/usr/bin/env bash
# Download a build input only if its checksum is absent from the local cache.
set -euo pipefail

fetch() {
    local url=$1 path=$2 digest=$3
    if [[ -f "$path" ]] && echo "$digest  $path" | sha256sum -c --status; then
        return
    fi
    local temp
    temp=$(mktemp "$path.XXXXXXXX")
    if curl --retry 3 -fsSL "$url" -o "$temp" && echo "$digest  $temp" | sha256sum --quiet -c; then
        mv "$temp" "$path"
    else
        rm -f "$temp"
        echo "Cannot verify $url" >&2
        return 1
    fi
}
