# Zad. 2 — Rejestr

**Cel:** zarejestrować księgi w kontrakcie `Registry` (już wdrożony, adres w `$REGISTRY`).

Wdróż drugą księgę jako Bob (`$PK_B`) i zarejestruj obie:
```bash
export GB_B=$(forge create src/Guestbook.sol:Guestbook --rpc-url $RPC --private-key $PK_B --broadcast --json | jq -r .deployedTo)
cast send $REGISTRY "register(string,address)" "Alice" $GB --rpc-url $RPC --private-key $PK
cast send $REGISTRY "register(string,address)" "Bob" $GB_B --rpc-url $RPC2 --private-key $PK_B   # inny węzeł!
cast call $REGISTRY "count()(uint256)" --rpc-url $RPC3
cast call $REGISTRY "getParticipant(uint256)(string,address,address)" 0 --rpc-url $RPC
```

**Sprawdź:** `count()` = 2 na każdym węźle; druga rejestracja tego samego konta kończy się `Already registered`.
