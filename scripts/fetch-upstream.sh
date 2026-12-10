#!/bin/sh
set -eu
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
pin=b2d6bcbcd724adb13bcf85e44cfa16bb2c8153a8
repo=https://github.com/m-vave/smk37_open.git
dest="$root/upstream"
if [ ! -e "$dest" ]; then
  git -c core.autocrlf=false clone --no-checkout "$repo" "$dest"
  git -C "$dest" config core.autocrlf false
  git -C "$dest" checkout --detach "$pin"
fi
test "$(git -C "$dest" rev-parse HEAD)" = "$pin"
test -z "$(git -C "$dest" status --porcelain --untracked-files=all)"
printf 'Pristine upstream: %s\n' "$pin"
