#!/usr/bin/env bash
# Runs before conda removes the package from $PREFIX.
set -o pipefail

rm -rf "$PREFIX/pkgs/weka"
rm -f "$PREFIX/pkgs/accelerated-weka-install.log"
