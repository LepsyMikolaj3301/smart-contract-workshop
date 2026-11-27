#!/bin/bash
# Test end-to-end: własny kontrakt PollBox na uruchomionej sieci (3 walidatory).
# Uruchomienie z hosta:  cp docs/demo/PollBox.sol mine/ && make pollbox   (skrypt działa w kontenerze workshop)
set -u
PASS=0; FAIL=0
ok(){ echo "  ✔ $*"; PASS=$((PASS+1)); }; bad(){ echo "  ✘ $*"; FAIL=$((FAIL+1)); }
num(){ awk '{print $1}'; }
D="--rpc-url $RPC1 --private-key $PK"
DB="--rpc-url $RPC2 --private-key $PK_B"
DC="--rpc-url $RPC3 --private-key $PK_C"
send(){ cast send "$@" >/dev/null 2>&1; }

echo "== 0. Konsensus przed testem =="
b1=$(cast block-number --rpc-url $RPC1); b2=$(cast block-number --rpc-url $RPC2); b3=$(cast block-number --rpc-url $RPC3)
echo "  węzły: $b1 / $b2 / $b3"
[ $(( (b1>b2?b1-b2:b2-b1) + (b2>b3?b2-b3:b3-b2) )) -le 4 ] && ok "bloki zgodne" || bad "bloki rozjechane"

echo "== 1. Wdrażam własny kontrakt PollBox (Alice, węzeł 1) =="
OUT=$(forge create src/mine/PollBox.sol:PollBox --rpc-url $RPC1 --private-key $PK --broadcast --json --constructor-args 'Pytanie e2e' 2>/dev/null); P=$(printf '%s' "$OUT" | sed -n 's/.*"deployedTo"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' | head -1)
[ -n "$P" ] && [ "$P" != "null" ] && ok "PollBox wdrożony: $P" || { bad "deploy PollBox"; exit 1; }
check(){ [ "$1" = "$2" ] && ok "$3" || bad "$3 — jest '$1', oczekiwano '$2'"; }
check "$(cast call $P 'name()(string)' --rpc-url $RPC1)" '"Pytanie e2e"' "nazwa widoczna na węźle 1"
check "$(cast call $P 'name()(string)' --rpc-url $RPC3)" '"Pytanie e2e"' "nazwa widoczna na węźle 3"

echo "== 2. Opcje i uprawnienia =="
send $P "addOption(string)" "Piec" $D && ok "opcja 0: Piec" || bad "addOption"
send $P "addOption(string)" "Kebab" $D && ok "opcja 1: Kebab" || bad "addOption"
check "$(cast call $P 'optionCount()(uint256)' --rpc-url $RPC2 | num)" 2 "optionCount() na węźle 2"
send $P "addOption(string)" "Sushi" $DB && bad "addOption przez Boba (nie-owner)" || ok "Bob nie dodał opcji"
send $P "close()" $DB && bad "close przez Boba (nie-owner)" || ok "Bob nie zamknął głosowania"

echo "== 3. Głosowanie ważone saldem =="
send $ADDR_B --value 50ether $D && ok "Alice → Bob: +50 ETH" || echo "  (transfer pominięty — niewystarczające środki; nieistotne dla testu)"
W_BOB=$(cast balance $ADDR_B --rpc-url $RPC1)   # waga = saldo w chwili głosu (drobny spal gasu pomijamy)
W_CAROL=$(cast balance $ADDR_C --rpc-url $RPC1)
send $P "vote(uint256)" 0 $DB && ok "Bob głosuje na Piec (waga ≈ $W_BOB)" || bad "głos Boba"
send $P "vote(uint256)" 1 $DC && ok "Carol głosuje na Kebaba (waga ≈ $W_CAROL, z węzła 3)" || bad "głos Carol"
send $P "vote(uint256)" 1 $DB && bad "drugi głos Boba" || ok "podwójny głos odrzucony"
send $P "vote(uint256)" 9 $DC && bad "głos na brakującą opcję" || ok "głos na brakującą opcję odrzucony"

echo "== 4. Wyniki na wszystkich walidatorach =="
for N in RPC1 RPC2 RPC3; do
  R="${!N}"
  T0=$(cast call $P 'tally(uint256)(uint256)' 0 --rpc-url $R | num)
  T1=$(cast call $P 'tally(uint256)(uint256)' 1 --rpc-url $R | num)
  awk -v a="$T0" -v b="$W_BOB" 'BEGIN{exit !(a>0 && a<=b && b-a<1e18)}' && ok "tally(0) = waga Boba ($T0) na $N" || bad "tally(0) na $N: $T0 vs waga $W_BOB"
  awk -v a="$T1" -v b="$W_CAROL" 'BEGIN{exit !(a>0 && a<=b && b-a<1e18)}' && ok "tally(1) = waga Carol ($T1) na $N" || bad "tally(1) na $N: $T1 vs waga $W_CAROL"
  check "$(cast call $P 'winner()(uint256)' --rpc-url $R | num)" 0 "winner() = 0 (Piec) na $N"
  awk -v a="$T0" -v b="$T1" 'BEGIN{exit !(a>b)}' && ok "tally(0) > tally(1) na $N" || bad "Bob ma mniej głosów niż Carol? ($T0 vs $T1)"
  check "$(cast call $P 'isClosed()(bool)' --rpc-url $R)" "false" "isClosed() = false na $N"
done

echo "== 5. Zamknięcie i skutki =="
send $P "close()" $D && ok "Alice zamknęła głosowanie" || bad "close"
check "$(cast call $P 'isClosed()(bool)' --rpc-url $RPC3)" "true" "isClosed() = true na węźle 3"
send $P "vote(uint256)" 0 $DC && bad "głos po zamknięciu" || ok "głos po zamknięciu odrzucony"
send $P "addOption(string)" "Ramen" $D && bad "addOption po zamknięciu" || ok "addOption po zamknięciu odrzucone"
check "$(cast call $P 'winner()(uint256)' --rpc-url $RPC2 | num)" 0 "winner() nadal 0 po zamknięciu"

echo
echo "WYNIK: $PASS ok, $FAIL błędów"; [ "$FAIL" = 0 ]
