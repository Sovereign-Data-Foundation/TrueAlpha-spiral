#!/bin/sh
set -eu
cd "$(dirname "$0")"
src=$(pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cp ../../AccountableLifecycle.lean accountable_lifecycle_checker.py vectors.json check.py "$tmp/"
cd "$tmp"
python3.12 -V
lean --version
sha256sum AccountableLifecycle.lean accountable_lifecycle_checker.py vectors.json check.py
python3.12 check.py -v
python3.12 -O -m unittest -v check
cmp "$src/Vectors.lean" Vectors.lean
sha256sum Vectors.lean
lean -DwarningAsError=true -o AccountableLifecycle.olean AccountableLifecycle.lean
LEAN_PATH=. lean -DwarningAsError=true Vectors.lean
echo "PASS including generated Lean examples"
