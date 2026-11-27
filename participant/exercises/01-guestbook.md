# 1 — Pierwszy kontrakt: księga gości (razem)

Plik edytujesz **na hoście** w swoim edytorze. Komendy `forge` i `cast` wpisujesz w **powłoce `workshop`** (`make shell`).
Po każdym kroku jest **✔ Sprawdź**: nie idź dalej, dopóki się nie zgadza.

## Krok A — skopiuj szablon (host, katalog repo)

```bash
cp contracts/src/templates/Guestbook.template.sol mine/Guestbook.sol
```
✔ W edytorze widzisz `mine/Guestbook.sol` z komentarzami `TODO 1` … `TODO 6`.

## Krok B — uzupełnij TODO 1–6 (razem z prowadzącym)

Zapisz plik. W powłoce `workshop`:
```bash
forge build
```
✔ Nie ma linii zaczynającej się od `Error`: na końcu jest `Compiler run successful!` albo `No files changed, compilation skipped`. Ostrzeżenia (`warning`, `note`, `help`) możesz zignorować.
Błąd? Linia z `-->` pokazuje plik i numer wiersza, np. `Expected ';'` = brakuje średnika.

## Krok C — wdróż kontrakt

```bash
forge create src/mine/Guestbook.sol:Guestbook --rpc-url $RPC1 --private-key $PK --broadcast
```
✔ W wyniku jest linia `Deployed to: 0x…`. Skopiuj ten adres i zapisz go w zmiennej:
```bash
export GB=0x...                  # wklej adres z "Deployed to:"
cast code $GB --rpc-url $RPC1 | head -c 20; echo
```
✔ `cast code` zwraca `0x6080…`. Samo `0x` oznacza zły adres: skopiuj go jeszcze raz.

## Krok D — podpisz księgę i dołącz napiwek (zapis = `cast send`)

```bash
cast send $GB "sign(string)" "Hello!" --value 0.1ether --rpc-url $RPC1 --private-key $PK
```
✔ W wyniku jest `status 1 (success)`.

## Krok E — odczytaj stan z innego węzła (odczyt = `cast call`)

```bash
cast call $GB "count()(uint256)" --rpc-url $RPC3
cast balance $GB --rpc-url $RPC3 --ether
```
✔ `count()` = `1`, saldo = `0.100000000000000000`. Wysłałeś przez węzeł 1, a czytasz z węzła 3.

## Gdy coś nie działa

| Objaw | Co zrobić |
|---|---|
| `forge build`: `Expected ';'` albo `Undeclared identifier` | literówka w TODO; wiersz pokazuje linia `-->` |
| `Error: parser error` | pusta zmienna `$GB` (np. po `exit` z powłoki): powtórz `export GB=0x...` |
| `cast call` zwraca długi ciąg `0x000…` zamiast liczby | brak typu wyniku: `"count()(uint256)"`, nie `"count()"` |
| Nie zdążyłeś z TODO | wdróż gotową wersję: `forge create src/Guestbook.sol:Guestbook …` (reszta komendy bez zmian) |
