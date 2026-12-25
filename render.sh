#!/bin/sh
# Render the Pivot Root PDF. The author address comes from PIVOT_EMAIL.
set -eu
here=$(dirname "$0")
out=${1:-$HOME/Desktop/PivotRoot/pivot-root-vps-strategy.pdf}
tmp=$(mktemp "$here/.page.XXXXXX.html")
trap 'rm -f "$tmp"' EXIT
sed "s|{{EMAIL}}|$PIVOT_EMAIL|g" "$here/index.html" > "$tmp"
weasyprint -q "$tmp" "$out"
echo "wrote $out"
