# 2 — Twój własny kontrakt

Masz chwilę na **mały** kontrakt: `owner`, jedna funkcja zapisu, którą może wywołać ktoś inny, jedna funkcja `view`.
Kto nie zdąży, w krokach 3–4 używa swojego Guestbooka (`export MOJ=$GB`).

## Krok A — utwórz plik (host)

Utwórz `mine/MojKontrakt.sol` i wklej szkielet:
```solidity
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

contract MojKontrakt {
    address public owner;
    constructor() { owner = msg.sender; }

    // przykład: licznik lajków (podmień na swój pomysł)
    uint256 public likes;
    function like() external { likes++; }
}
```
Pomysły:
- **Licznik lajków:** jak w szkielecie.
- **Skarbonka:** `deposit()` payable, `withdraw()` tylko dla ownera.
- **Tablica ogłoszeń:** `post(string)` zapisuje ostatnie ogłoszenie i autora.
- **Głosowanie tak/nie:** `vote(bool)`, jeden głos na adres.
- **Lista obecności:** `checkIn()`, mapping `present[address]`.

Nazwa kontraktu po `contract` może być inna niż `MojKontrakt`, ale wtedy podmień ją też w komendach poniżej.

## Krok B — skompiluj (powłoka `workshop`)

```bash
forge build
```
✔ Nie ma linii zaczynającej się od `Error`: na końcu jest `Compiler run successful!` albo `No files changed, compilation skipped`. Ostrzeżenia (`warning`, `note`, `help`) możesz zignorować.

## Krok C — wdróż

```bash
forge create src/mine/MojKontrakt.sol:MojKontrakt --rpc-url $RPC1 --private-key $PK --broadcast
```
Konstruktor przyjmuje argumenty? Dopisz je **na samym końcu**: `... --broadcast --constructor-args "tekst" 42`.

✔ Linia `Deployed to: 0x…`. Zapisz adres:
```bash
export MOJ=0x...                 # wklej adres z "Deployed to:"
cast code $MOJ --rpc-url $RPC1 | head -c 20; echo
```
✔ `cast code` zwraca `0x6080…`.

## Krok D — wypróbuj swoje funkcje

Zobacz, jakie funkcje ma kontrakt i jak je wywołać:
```bash
cast interface out/MojKontrakt.sol/MojKontrakt.json
```
- funkcja **bez** `view` → zapis: `cast send $MOJ "like()" --rpc-url $RPC1 --private-key $PK`
- funkcja **z** `view` → odczyt: `cast call $MOJ "likes()(uint256)" --rpc-url $RPC1` (typ wyniku w drugim nawiasie)

✔ Po `cast send` jest `status 1 (success)`, a `cast call` pokazuje zmianę.

| Objaw | Co zrobić |
|---|---|
| `forge create`: `could not find artifact` | nazwa po `:` musi być dokładnie taka jak po słowie `contract` w pliku |
| `Constructor argument count mismatch` | `--constructor-args` musi być na samym końcu komendy (po `--broadcast`), a liczba argumentów zgadzać się z konstruktorem |
| `execution reverted, data: "0x"` | nie ma takiej funkcji: sprawdź sygnaturę w `cast interface` (same typy, bez spacji: `vote(bool)`) |
