#!/bin/sh
set -eu
cd "$(dirname "$0")"
export LEAN_PATH=.
lean --version | grep 'version 4\.11\.0,'
mkdir -p build
rm -f build/replay
for mod in AccountableImportLifecycle Replay Main; do
  lean -o "$mod.olean" -c "build/$mod.c" "$mod.lean"
done
leanc -O2 -o build/replay build/AccountableImportLifecycle.c build/Replay.c build/Main.c
