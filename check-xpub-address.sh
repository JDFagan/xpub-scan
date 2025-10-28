#!/usr/bin/env bash
# Usage: ./check-xpub-address.sh <XPUB> <ADDRESS>
set -euo pipefail

if [ $# -ne 2 ]; then
  echo "Usage: $0 <XPUB> <ADDRESS>"
  exit 1
fi

XPUB="$1"
ADDR="$2"
MAX_INDEX="${MAX_INDEX:-19}"     # export MAX_INDEX=49 to scan deeper
CHAINS="${CHAINS:-0 1}"          # export CHAINS="0" or "1" to narrow

echo "🔍 Checking if '$ADDR' derives from XPUB"
echo "   Searching m/{${CHAINS// /,}}/0..${MAX_INDEX} (external+internal by default)"
echo

# One container, loop inside. No network egress.
docker run --rm --network none \
  --entrypoint sh xpubscan \
  -lc '
XPUB="$1"; ADDR="$2"; MAX_INDEX="$3"; CHAINS="$4"

echo "→ Scanning chains: $CHAINS"
found=0
for a in $CHAINS; do
  echo "  • chain m/$a"
  i=0
  while [ "$i" -le "$MAX_INDEX" ]; do
    printf "    m/%s/%s... " "$a" "$i"
    # Call the CLI once, bounded to the exact account/index.
    # NOTE: ENTRYPOINT is overridden, so we call the script directly:
    out=$(node /app/lib/scan.js "$XPUB" --address "$ADDR" --account "$a" --index "$i" 2>/dev/null || true)
    if printf "%s" "$out" | grep -q "has been derived from this xpub"; then
      echo "✅ MATCH"
      echo
      printf "%s\n" "$out"
      found=1
      break
    else
      echo "no"
    fi
    i=$((i+1))
  done
  [ "$found" -eq 1 ] && break
done

[ "$found" -eq 1 ] || { echo; echo "❌ No match in requested range."; exit 1; }
' -- "$XPUB" "$ADDR" "$MAX_INDEX" "$CHAINS"
