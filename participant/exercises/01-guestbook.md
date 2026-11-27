# 1 — Pierwszy kontrakt: księga gości (razem)

Edytuj na hoście w swoim edytorze: katalog `mine/` = `src/mine/` w kontenerze.
```bash
cp contracts/src/templates/Guestbook.template.sol mine/Guestbook.sol    # host
```
Uzupełnij TODO 1–6, potem w powłoce `workshop`:
```bash
forge build
forge create src/mine/Guestbook.sol:Guestbook --rpc-url $RPC --private-key $PK --broadcast
export GB=0x...                                   # adres z "Deployed to:"
cast send $GB "sign(string)" "Hello!" --value 0.1ether --rpc-url $RPC --private-key $PK
cast call $GB "count()(uint256)" --rpc-url $RPC3
```

**Sprawdź:** `count()` = 1, a `cast balance $GB --rpc-url $RPC --ether` = 0.1.
Nie kompiluje się? Wdróż gotowy `src/Guestbook.sol:Guestbook` i idź dalej.
