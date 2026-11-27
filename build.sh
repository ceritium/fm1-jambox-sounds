#!/bin/sh
# SPDX-License-Identifier: GPL-3.0-only
# Jambox 0.8.1 with sounds built in (patch.sh): build/jambox-$V.fwsc.
# Needs what Jambox's BUILDING.md lists (Docker, tools/get_toolchain.sh, the AC79 SDK) and $PYTHON with Pillow + libraqm.
set -e
COMMIT=44d6a1296a05c241ce50b4d7c81b58a34429ea13   # Jambox 0.8.1, as published on its site
V=0.8.1-sounds2                                    # the identity stays 0.8.1's (FM-1_8000801)
cd "$(dirname "$0")"
SRC=.build/fm1-jambox W=.build/fw
[ -d "$SRC/.git" ] || git clone -q https://github.com/RayDNoper/fm1-jambox "$SRC"
git -C "$SRC" cat-file -e "$COMMIT" 2>/dev/null || git -C "$SRC" fetch -q origin
mkdir -p "$W" && find "$W" -mindepth 1 -delete   # emptied, not removed: the toolchain's container keeps it mounted
git -C "$SRC" archive "$COMMIT" | tar -x -C "$W"
sh patch.sh "$W"
(cd "$W" && ./build.sh --release $V)
mkdir -p build && cp "$W/build/omni-$V.fwsc" "build/jambox-$V.fwsc"
echo "build/jambox-$V.fwsc"
