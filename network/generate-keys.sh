#!/bin/bash
# (Opcjonalne — repo ma już wygenerowane klucze.) Nowe klucze: N walidatorów, deployer i M uczestników.
# Potem: python3 scripts/generate-genesis.py. Wymaga `cast` (Foundry).
set -euo pipefail
ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"; KEYS="$ROOT_DIR/network/keys"
NUM_VALIDATORS=${1:-3}; NUM_PARTICIPANTS=${2:-3}
newkey() {
  cast wallet new --json | python3 -c '
import json, sys
d = json.load(sys.stdin); d = (d["data"] if isinstance(d, dict) else d)[0]
open(sys.argv[1] + ".key", "w").write(d["private_key"] + "\n")
open(sys.argv[1] + ".address", "w").write(d["address"] + "\n")
open(sys.argv[1] + ".pub", "w").write(d["public_key"][2:] + "\n")' "$1"
  chmod 644 "$1.key"
}
rm -rf "$KEYS"; mkdir -p "$KEYS/participants"
for i in $(seq 1 "$NUM_VALIDATORS"); do newkey "$KEYS/validator-$i"; done
newkey "$KEYS/deployer"
for i in $(seq -f '%02g' 1 "$NUM_PARTICIPANTS"); do newkey "$KEYS/participants/participant-$i"; done
