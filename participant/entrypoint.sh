#!/bin/bash
# Czeka na sieć, wdraża Registry (jeśli jeszcze go nie ma) i otwiera powłokę z gotowymi zmiennymi.
# Bezpieczne przy kilku `make shell` naraz i przy padniętym validator-1.
set -uo pipefail

# Pierwszy odpowiadający węzeł (nie tylko validator-1 — ten może leżeć w kroku 4).
live_node(){ for r in "$RPC1" "$RPC2" "$RPC3"; do
  [ "$(timeout 3 cast block-number --rpc-url "$r" 2>/dev/null || echo 0)" -gt 1 ] && { echo "$r"; return 0; }
done; return 1; }

for i in $(seq 1 45); do NODE=$(live_node) && break; echo "czekam na sieć… ($((i*2)) s)"; sleep 2; done
if [ -z "${NODE:-}" ]; then
  echo "Brak połączenia z żadnym walidatorem po 90 s." >&2
  echo "Na hoście: 'make up', a jeśli sieć była restartowana (make reset/up), wyjdź i uruchom 'make shell' ponownie." >&2
  exit 1
fi

# Adres jest deterministyczny: konto deployera, nonce 0 (na świeżej sieci).
DEPLOYER=$(cast wallet address "$DEPLOYER_PK")
export REGISTRY=$(cast compute-address "$DEPLOYER" --nonce 0 | awk '{print $NF}')
has_registry(){ [ "$(cast code "$REGISTRY" --rpc-url "$NODE" 2>/dev/null || echo 0x)" != "0x" ]; }
if ! has_registry; then
  echo "Wdrażam Registry…"
  # Druga powłoka uruchomiona w tym samym czasie dostanie tu błąd (nonce 0 już zajęty) — to nic, czekamy niżej na wdrożenie pierwszej.
  forge script script/Deploy.s.sol:DeployAll --rpc-url "$NODE" --broadcast --slow --private-key "$DEPLOYER_PK" >/dev/null 2>&1 || true
  for i in $(seq 1 30); do has_registry && break; sleep 1; done
  has_registry || echo "UWAGA: Registry nie jest wdrożony ($REGISTRY) — krok 3 nie zadziała. Wyjdź i uruchom 'make shell' ponownie." >&2
fi
[ "$NODE" != "$RPC1" ] && echo "UWAGA: validator-1 nie odpowiada — \$RPC wskazuje na niego, używaj --rpc-url \$RPC2."
unset DEPLOYER_PK NODE
export ME=$ADDR ADDR_A=$ADDR PK_A=$PK
cat <<MSG

Sieć: 3 walidatory (RPC1/RPC2/RPC3), chain id 1337, gas = 0.   Dashboard: http://localhost:3000
Konta (po 100 ETH):  Alice  \$PK   / \$ADDR   (domyślne, \$ME)
                     Bob    \$PK_B / \$ADDR_B
                     Carol  \$PK_C / \$ADDR_C
Rejestr kontraktów: \$REGISTRY=$REGISTRY
Zadania: ls /workshop/exercises   |   Twoje pliki: src/mine/

MSG
exec "${@:-bash}"
