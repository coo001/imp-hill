#!/bin/sh
# Usage: tools/set-namespace.sh <namespace>
# Moves both packages from their current namespace to <namespace>
# (a g1... address or a registered user name): the two gnomod.toml module
# paths and the redcode import in the realm. gnoweb links need no change,
# the realm builds them from its own path at init.
set -eu
new="$1"
case "$new" in
  *[!a-z0-9_]*|"") echo "namespace must be lower-case letters, digits or _" >&2; exit 2 ;;
esac
root=$(cd "$(dirname "$0")/.." && pwd)
old=$(sed -n 's|^module = "gno.land/p/\(.*\)/redcode"|\1|p' "$root/p/redcode/gnomod.toml")
[ -n "$old" ] || { echo "cannot read the current namespace" >&2; exit 1; }
for f in "$root/p/redcode/gnomod.toml" "$root/r/imphill/gnomod.toml" "$root"/r/imphill/*.gno; do
  sed -i.bak -e "s|gno.land/p/$old/redcode|gno.land/p/$new/redcode|g" \
             -e "s|gno.land/r/$old/imphill|gno.land/r/$new/imphill|g" "$f"
  rm -f "$f.bak"
done
echo "namespace: $old -> $new"
grep -rn "gno.land/[pr]/$old/" "$root/p" "$root/r" && { echo "old namespace still present" >&2; exit 1; } || true
