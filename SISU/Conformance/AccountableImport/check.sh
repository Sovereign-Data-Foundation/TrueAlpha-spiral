#!/bin/sh
set -eu
cd "$(dirname "$0")"
sh build.sh
python3 -V
python3 -m unittest -v
