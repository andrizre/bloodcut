#!/bin/sh
# Build BloodCut CLI + GUI: tes, check, lint, lalu binary ./bloodcut dan ./bloodcut-gui
set -eu
export PATH="$HOME/.blood/bin:$PATH"
root="$(dirname "$0")"
cd "$root/app"
blood test
blood check
blood lint
blood build -o ../bloodcut
cd ../gui
blood test
blood check
blood lint
blood build -o ../bloodcut-gui
echo "selesai: $root/bloodcut dan $root/bloodcut-gui"
