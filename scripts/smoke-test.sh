#!/bin/bash
# E2E warsztatu: kroki 0–4 tak, jak robią je uczestnicy (+ pokaz PollBoxa, jeśli jest docs/demo/PollBox.sol — branch prowadzacy).
# Z hosta, po `make up`, na świeżym łańcuchu (`make reset && make up`):   make smoke
# Część „hostowa” (cp do mine/, make kill/revive) robi ten skrypt, komendy cast/forge idą w kontenerze workshop.
set -u
if [ -z "${INSIDE:-}" ]; then
  cd "$(dirname "$0")/.."
  mkdir -p mine
  F=(mine/_e2e_Guestbook.sol mine/_e2e_MojKontrakt.sol mine/_e2e_PollBox.sol)
  trap 'rm -f "${F[@]}"; docker start validator-1 validator-2 validator-3 >/dev/null 2>&1' EXIT
  LOG=$(mktemp); OUT=""
  run(){ docker compose run --rm -T -e INSIDE=1 -e STEP="$1" -e GB="${GB:-}" -e MOJ="${MOJ:-}" \
           -v "$PWD/scripts/smoke-test.sh:/smoke.sh:ro" workshop bash /smoke.sh 2>&1 | sed -n '/^== /,$p' | tee -a "$LOG"; }
  get(){ grep -o "^$1=0x[0-9a-fA-F]*" "$LOG" | tail -1 | cut -d= -f2; }
  ok(){ echo "  ✔ $*" | tee -a "$LOG"; }; bad(){ echo "  ✘ $*" | tee -a "$LOG"; }

  echo "== 0. Start (host)" | tee -a "$LOG"
  curl -sf -o /dev/null http://localhost:3000 && ok "dashboard odpowiada" || bad "dashboard nie odpowiada"
  miss=0
  for f in README.md 00-start.md 01-guestbook.md 02-wlasny-kontrakt.md 03-wymiana.md 04-awaria.md; do
    curl -sf -o /dev/null "http://localhost:3000/participant/exercises/$f" || { bad "dashboard nie serwuje $f"; miss=1; }
  done; [ $miss = 0 ] && ok "dashboard serwuje zadania 00–04"

  # Krok 1 (host): uczestnik kopiuje szablon do mine/ i uzupełnia TODO 1–6
  cp contracts/src/templates/Guestbook.template.sol mine/_e2e_Guestbook.sol || bad "cp szablonu do mine/ (uprawnienia?)"
  sed -i -e 's|// TODO 1:.*|owner = msg.sender;|' \
    -e 's|// TODO 2:.*|entries.push(Entry(msg.sender, _message, msg.value, block.timestamp));|' \
    -e 's|// TODO 3:.*|hasSigned[msg.sender] = true;|' -e 's|// TODO 4:.*|emit Signed(msg.sender, _message, msg.value);|' \
    -e 's|return 0;|return entries.length;|' \
    -e 's|// TODO 6:.*|require(msg.sender == owner, unicode"Nie jesteś właścicielem"); (bool ok, ) = owner.call{value: address(this).balance}(""); require(ok);|' \
    -e '/^ *\/\/ *\(następnie\|podpowiedź\|TODO 5\)/d' mine/_e2e_Guestbook.sol
  # Krok 2 (host): własny kontrakt ze szkieletu z 02-wlasny-kontrakt.md (pomysł „licznik lajków”)
  cat > mine/_e2e_MojKontrakt.sol <<'SOL'
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

contract MojKontrakt {
    address public owner;
    constructor() { owner = msg.sender; }
    uint256 public likes;
    event Liked(address kto);
    function like() external { likes++; emit Liked(msg.sender); }
    function reset() external { require(msg.sender == owner, "Tylko owner"); likes = 0; }
}
SOL
  [ -f docs/demo/PollBox.sol ] && cp docs/demo/PollBox.sol mine/_e2e_PollBox.sol      # tylko na branchu prowadzacy

  run 0123
  GB=$(get GB); MOJ=$(get MOJ)
  if [ -n "$MOJ" ]; then
    echo "== 4. Awaria: make kill NODE=validator-3 (host)" | tee -a "$LOG"
    make -s kill NODE=validator-3 >/dev/null && ok "validator-3 zatrzymany" || bad "make kill"
    sleep 3; run 4a
    make -s revive NODE=validator-3 >/dev/null && ok "validator-3 uruchomiony (make revive)" || bad "make revive"
    run 4b
  else bad "brak adresu kontraktu z kroku 2 — pomijam krok 4"; fi

  P=$(grep -c '✔' "$LOG"); E=$(grep -c '✘' "$LOG"); rm -f "$LOG"
  echo; echo "WYNIK: $P ok, $E błędów"; [ "$E" = 0 ]; exit $?
fi

# ---------- w kontenerze workshop ----------
cd /workshop/contracts
ok(){ echo "  ✔ $*"; }; bad(){ echo "  ✘ $*"; }
check(){ [ "$1" = "$2" ] && ok "$3 ($1)" || bad "$3 — oczekiwano '$2', jest '$1'"; }
num(){ awk '{print $1}'; }
dep(){ forge create --broadcast --json "$@" 2>/dev/null | jq -r .deployedTo; }
reverts(){ local want="$1"; shift; cast send "$@" 2>&1 | grep -q "$want"; }
D="--rpc-url $RPC --private-key $PK"

if [ "$STEP" = 0123 ]; then
  echo "== 0. Start (powłoka workshop)"
  forge --version >/dev/null 2>&1 && ok "forge: $(forge --version | head -1)" || bad "forge"
  b1=$(cast block-number --rpc-url $RPC1); b3=$(cast block-number --rpc-url $RPC3)
  [ $(( b1>b3 ? b1-b3 : b3-b1 )) -le 1 ] && ok "bloki zgodne ($b1/$b3)" || bad "bloki rozjechane ($b1/$b3)"
  check "$(cast balance $ME --rpc-url $RPC2 --ether)" "$(cast balance $ME --rpc-url $RPC1 --ether)" "saldo Alicji takie samo na węzłach 1 i 2"
  [ "$(cast call $REGISTRY 'isRegistered(address)(bool)' $ADDR --rpc-url $RPC1)" = false ] \
    && ok "Alicja jeszcze nie w rejestrze (świeży łańcuch)" || bad "Alicja już w rejestrze — zrób make reset && make up"

  echo "== 1. Guestbook z szablonu"
  forge build >/dev/null 2>&1 && ok "forge build" || { bad "forge build"; forge build 2>&1 | tail -5; }
  GB=$(dep src/mine/_e2e_Guestbook.sol:Guestbook $D)
  [ -n "$GB" ] && [ "$GB" != null ] && ok "forge create Guestbook" || bad "forge create Guestbook"
  echo "GB=$GB"
  cast send $GB "sign(string)" "Hello!" --value 0.1ether $D >/dev/null 2>&1 && ok "sign z napiwkiem 0.1 ETH" || bad "sign"
  check "$(cast call $GB 'count()(uint256)' --rpc-url $RPC3 | num)" 1 "count() na węźle 3"
  check "$(cast balance $GB --rpc-url $RPC --ether)" 0.100000000000000000 "saldo księgi"
  check "$(cast call $GB 'owner()(address)' --rpc-url $RPC)" "$ADDR" "owner() = Alicja"
  reverts "Nie jesteś właścicielem" $GB "withdraw()" --rpc-url $RPC --private-key $PK_B && ok "withdraw Boba odrzucony" || bad "withdraw Boba"

  echo "== 2. Własny kontrakt"
  MOJ=$(dep src/mine/_e2e_MojKontrakt.sol:MojKontrakt $D)
  [ -n "$MOJ" ] && [ "$MOJ" != null ] && ok "forge create MojKontrakt" || bad "forge create MojKontrakt"
  echo "MOJ=$MOJ"

  echo "== 3. Wymiana przez rejestr"
  cast send $REGISTRY "register(string,address)" "Alice" $MOJ --rpc-url $RPC1 --private-key $PK >/dev/null 2>&1 && ok "Alicja rejestruje kontrakt (węzeł 1)" || bad "register"
  check "$(cast call $REGISTRY 'count()(uint256)' --rpc-url $RPC2 | num)" 1 "Registry.count() na węźle 2"
  check "$(cast call $REGISTRY 'getParticipant(uint256)(string,address,address)' 0 --rpc-url $RPC2 | tail -1)" "$MOJ" "getParticipant(0) zwraca adres kontraktu"
  cast send $MOJ "like()" --rpc-url $RPC2 --private-key $PK_B >/dev/null 2>&1 && ok "Bob woła like() przez węzeł 2" || bad "like() Boba"
  check "$(cast call $MOJ 'likes()(uint256)' --rpc-url $RPC3 | num)" 1 "likes() na węźle 3"
  reverts "Już zarejestrowano" $REGISTRY "register(string,address)" "Alice" $MOJ --rpc-url $RPC1 --private-key $PK && ok "podwójna rejestracja odrzucona" || bad "podwójna rejestracja"
  reverts "Tylko owner" $MOJ "reset()" --rpc-url $RPC2 --private-key $PK_B && ok "funkcja ownera odrzuca Boba" || bad "reset() Boba"

  if [ -f src/mine/_e2e_PollBox.sol ]; then
  echo "== Pokaz PollBoxa (scenariusz, 18:00)"
  P=$(dep src/mine/_e2e_PollBox.sol:PollBox $D --constructor-args "Pizza czy kebab?")
  [ -n "$P" ] && [ "$P" != null ] && ok "forge create PollBox --constructor-args" || bad "forge create PollBox"
  cast send $P "addOption(string)" "Pizza" $D >/dev/null 2>&1 && cast send $P "addOption(string)" "Kebab" $D >/dev/null 2>&1 && ok "addOption ×2" || bad "addOption"
  cast send $P "vote(uint256)" 1 --rpc-url $RPC2 --private-key $PK_B >/dev/null 2>&1 && ok "Bob głosuje przez węzeł 2" || bad "vote"
  check "$(cast call $P 'winner()(uint256)' --rpc-url $RPC3 | num)" 1 "winner() na węźle 3"
  fi
fi

if [ "$STEP" = 4a ]; then
  echo "== 4. Przy padniętym validator-3"
  timeout 5 cast block-number --rpc-url $RPC3 >/dev/null 2>&1 && bad "węzeł 3 nadal odpowiada" || ok "węzeł 3 nie odpowiada"
  b0=$(cast block-number --rpc-url $RPC1); t=$SECONDS
  timeout 60 cast send $MOJ "like()" --rpc-url $RPC1 --private-key $PK_B >/dev/null 2>&1 && ok "tx przy 1 awarii przeszła ($((SECONDS-t)) s)" || bad "tx przy 1 awarii"
  check "$(cast call $MOJ 'likes()(uint256)' --rpc-url $RPC2 | num)" 2 "likes() na węźle 2"
  sleep 6; b1=$(cast block-number --rpc-url $RPC1)
  [ "$b1" -gt "$b0" ] && ok "bloki dalej powstają ($b0 → $b1)" || bad "bloki stoją ($b0)"
fi

if [ "$STEP" = 4b ]; then
  echo "== 4. Po make revive"
  t=$SECONDS; v=""
  while [ $((SECONDS-t)) -lt 90 ]; do v=$(cast call $MOJ 'likes()(uint256)' --rpc-url $RPC3 2>/dev/null | num); [ "$v" = 2 ] && break; sleep 2; done
  check "$v" 2 "węzeł 3 dogonił resztę po $((SECONDS-t)) s, likes()"
  b1=$(cast block-number --rpc-url $RPC1); b3=$(cast block-number --rpc-url $RPC3)
  [ $(( b1>b3 ? b1-b3 : b3-b1 )) -le 1 ] && ok "bloki zgodne po revive ($b1/$b3)" || bad "bloki rozjechane po revive ($b1/$b3)"
fi
