#!/bin/bash
# Czeka na sieć, wdraża Registry + SimpleSwap (jeśli jeszcze ich nie ma) i otwiera powłokę z gotowymi zmiennymi.
set -euo pipefail
until [ "$(cast block-number --rpc-url "$RPC1" 2>/dev/null || echo 0)" -gt 1 ]; do echo "czekam na sieć…"; sleep 2; done

# Adresy są deterministyczne: konto deployera, nonce 0 i 1 (na świeżej sieci).
DEPLOYER=$(cast wallet address "$DEPLOYER_PK")
export REGISTRY=$(cast compute-address "$DEPLOYER" --nonce 0 | awk '{print $NF}')
export SWAP=$(cast compute-address "$DEPLOYER" --nonce 1 | awk '{print $NF}')
if [ "$(cast code "$REGISTRY" --rpc-url "$RPC1")" = "0x" ]; then
  echo "Wdrażam Registry i SimpleSwap…"
  forge script script/Deploy.s.sol:DeployAll --rpc-url "$RPC1" --broadcast --slow --private-key "$DEPLOYER_PK" >/dev/null
fi
unset DEPLOYER_PK
export ME=$ADDR ADDR_A=$ADDR PK_A=$PK
cat <<MSG

Sieć: 3 walidatory (RPC1/RPC2/RPC3), chain id 1337, gas = 0.   Dashboard: http://localhost:3000
Konta (po 100 ETH):  Alice  \$PK   / \$ADDR   (domyślne, \$ME)
                     Bob    \$PK_B / \$ADDR_B
                     Carol  \$PK_C / \$ADDR_C
Kontrakty współdzielone: \$REGISTRY=$REGISTRY   \$SWAP=$SWAP
Zadania: ls /workshop/exercises   |   Twoje pliki: src/mine/

MSG
exec "${@:-bash}"
