# Zad. 1 — Twoja księga gości

**Cel:** napisać i wdrożyć własny smart kontrakt.

Pracujesz w `src/mine/` (w kontenerze; plik zostaje też na hoście w `./mine/`). Kontrakty nie mają zewnętrznych zależności — działa offline.

## Ścieżka A — uzupełnij luki
```bash
cp src/templates/Guestbook.template.sol src/mine/Guestbook.sol
nano src/mine/Guestbook.sol          # uzupełnij komentarze TODO 1–6
forge build
```

## Ścieżka B — od zera
Napisz `src/mine/Guestbook.sol` o interfejsie:
- `owner()` — adres twórcy
- `sign(string)` payable — dopisuje wpis (autor, treść, napiwek = `msg.value`, czas), emituje `Signed`
- `count()`, `getEntry(uint256)`
- `withdraw()` — tylko owner, wypłaca całe saldo

## Wdrożenie (jesteś Alicją)
```bash
forge create src/mine/Guestbook.sol:Guestbook --rpc-url $RPC --private-key $PK --broadcast
export GB=0x...deployedTo...
cast call $GB "owner()(address)" --rpc-url $RPC
cast send $GB "sign(string)" "Hello!" --value 0.1ether --rpc-url $RPC --private-key $PK
cast call $GB "count()(uint256)" --rpc-url $RPC
```

**Sprawdź:** `owner()` to Twój adres, `count()` zwraca 1, a kontrakt ma saldo 0.1 ETH (`cast balance $GB --rpc-url $RPC`).
Referencja: `src/Guestbook.sol`.
