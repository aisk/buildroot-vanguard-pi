#!/bin/sh
# Fail if any ELF file in the given root filesystem contains LSX/LASX
# instructions: the LA264 core of the 2K0300 has no SIMD unit.
set -eu

ROOT=$1
OBJDUMP=$(ls "$HOST_DIR"/bin/*-objdump | head -n 1)
bad=0

for f in $(find "$ROOT" -path "$ROOT/lib/modules" -prune -o -type f -print); do
	head -c 4 "$f" | grep -q 'ELF' || continue
	n=$("$OBJDUMP" -d "$f" 2>/dev/null |
		awk -F'\t' 'NF >= 3 { split($3, a, " "); print a[1] }' |
		grep -cE '^x?v[a-z]' || true)
	if [ "$n" -gt 0 ]; then
		echo "SIMD instructions in ${f#"$ROOT"}: $n" >&2
		bad=1
	fi
done

[ "$bad" -eq 0 ] || { echo "root filesystem contains LSX/LASX code" >&2; exit 1; }
