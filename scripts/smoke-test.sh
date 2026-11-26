#!/bin/bash
# Test end-to-end na lokalnej sieci (po `make up`): konsensus, Registry, Guestbook, awarie, Vault, swap.
# Uruchamia skrypt wewnątrz kontenera workshop:  bash scripts/smoke-test.sh
cd "$(dirname "$0")/.."
if [ -z "${INSIDE:-}" ]; then
  trap 'docker start validator-1 validator-2 validator-3 >/dev/null 2>&1' EXIT
  docker compose run --rm -T -e INSIDE=1 -v "$PWD/scripts/smoke-test.sh:/smoke.sh:ro" --entrypoint /workshop/entrypoint.sh workshop bash /smoke.sh
  exit $?
fi
PASS=0; FAIL=0
ok(){ echo "  ✔ $*"; PASS=$((PASS+1)); }; bad(){ echo "  ✘ $*"; FAIL=$((FAIL+1)); }
check(){ [ "$1" = "$2" ] && ok "$3 ($1)" || bad "$3 — oczekiwano '$2', jest '$1'"; }
num(){ awk '{print $1}'; }
dep(){ forge create "$@" --broadcast --json 2>/dev/null | jq -r .deployedTo; }
send(){ cast send "$@" >/dev/null 2>&1; }
D="--rpc-url $RPC --private-key $PK"; DB="--rpc-url $RPC2 --private-key $PK_B"

echo "== 0. Konsensus =="
b1=$(cast block-number --rpc-url $RPC1); b3=$(cast block-number --rpc-url $RPC3)
[ $(( b1>b3 ? b1-b3 : b3-b1 )) -le 2 ] && ok "bloki zgodne ($b1/$b3)" || bad "bloki rozjechane"
check "$(cast balance $ADDR --rpc-url $RPC1)" "$(cast balance $ADDR --rpc-url $RPC3)" "saldo identyczne na węzłach 1 i 3"

echo "== 1-3. Guestbook + Registry =="
GB=$(dep src/Guestbook.sol:Guestbook $D); [ -n "$GB" ] && ok "Guestbook $GB" || bad deploy
GBB=$(dep src/Guestbook.sol:Guestbook $DB)
send $REGISTRY "register(string,address)" Alice $GB $D && ok "Alice zarejestrowana"
send $REGISTRY "register(string,address)" Bob $GBB $DB && ok "Bob zarejestrowany (węzeł 2)"
check "$(cast call $REGISTRY 'count()(uint256)' --rpc-url $RPC3 | num)" 2 "Registry.count() na węźle 3"
send $REGISTRY "register(string,address)" A2 $GB $D && bad "podwójna rejestracja" || ok "podwójna rejestracja odrzucona"
send $GB "sign(string)" hi --value 0.1ether $DB && ok "Bob podpisał księgę Alice"
check "$(cast call $GB 'count()(uint256)' --rpc-url $RPC3 | num)" 1 "count() na węźle 3"
send $GB "withdraw()" $DB && bad "withdraw nie-ownera" || ok "withdraw tylko dla ownera"
send $GB "withdraw()" $D && ok "owner wypłacił"

echo "== 4. Awarie (kworum 2 z 3) =="
echo "  (pominięte: walidatorów zatrzymujesz z hosta — make kill / make revive, patrz zad. 4)"

echo "== 5. Vault 2-of-2 + timelock =="
V=$(dep src/Vault.sol:Vault $D --constructor-args "[$ADDR,$ADDR_B]" 2 20); [ -n "$V" ] && ok "Vault $V" || bad deploy
send $V --value 1ether $D; send $V "requestWithdraw(address,uint256)" $ADDR_C 0.5ether $D; send $V "approve(uint256)" 0 $D
send $V "execute(uint256)" 0 $D && bad "execute bez 2. zatwierdzenia" || ok "wymaga 2 zatwierdzeń"
send $V "approve(uint256)" 0 $DB
send $V "execute(uint256)" 0 $D && bad "timelock" || ok "timelock blokuje"
before=$(cast balance $ADDR_C --rpc-url $RPC3); sleep 22
send $V "execute(uint256)" 0 $D && ok "execute po opóźnieniu"
check "$(python3 -c "print($(cast balance $ADDR_C --rpc-url $RPC3) - $before)")" 500000000000000000 "Carol dostała 0.5 ETH"

echo "== 6. Swap =="
A=$(dep src/token/WorkshopToken.sol:WorkshopToken $D --constructor-args AT ATK 1000)
B=$(dep src/token/WorkshopToken.sol:WorkshopToken $DB --constructor-args BT BTK 500)
send $A "approve(address,uint256)" $SWAP 100ether $D
send $SWAP "createOffer(address,uint256,address,uint256)" $A 100ether $B 50ether $D && ok "oferta"
ID=$(( $(cast call $SWAP 'offerCount()(uint256)' --rpc-url $RPC3 | num) - 1 ))
send $SWAP "fillOffer(uint256)" $ID $DB && bad "fill bez approve" || ok "fill bez approve odrzucony"
send $B "approve(address,uint256)" $SWAP 50ether $DB; send $SWAP "fillOffer(uint256)" $ID $DB && ok "wymiana"
check "$(cast call $A 'balanceOf(address)(uint256)' $ADDR_B --rpc-url $RPC3 | num)" 100000000000000000000 "Bob ma 100 ATK"

echo; echo "WYNIK: $PASS ok, $FAIL błędów"; [ "$FAIL" = 0 ]
