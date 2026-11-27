# 3 — Wymiana: ktoś inny używa Twojego kontraktu

`$REGISTRY` to wspólny rejestr kontraktów (wdrożony przy `make shell`). Ty jesteś Alicją, „ktoś inny” to Bob (`$PK_B`) piszący przez **inny węzeł**.

Alice ogłasza swój kontrakt w rejestrze (węzeł 1):
```bash
cast send $REGISTRY "register(string,address)" "Alice" $MOJ --rpc-url $RPC1 --private-key $PK
```
Bob znajduje go w rejestrze (węzeł 2) i wywołuje Twoją funkcję:
```bash
cast call $REGISTRY "count()(uint256)" --rpc-url $RPC2
cast call $REGISTRY "getParticipant(uint256)(string,address,address)" 0 --rpc-url $RPC2   # nazwa, właściciel, kontrakt
cast send $MOJ "like()" --rpc-url $RPC2 --private-key $PK_B          # podmień na swoją funkcję
```
Wynik czytasz z trzeciego węzła:
```bash
cast call $MOJ "likes()(uint256)" --rpc-url $RPC3                     # podmień na swój view
```

**Sprawdź:**
- wynik Boba widać na węźle 3, chociaż wysłał go przez węzeł 2,
- druga rejestracja tego samego konta kończy się błędem `Już zarejestrowano`,
- jeśli masz funkcję tylko dla ownera: wywołana przez Boba kończy się revertem.
