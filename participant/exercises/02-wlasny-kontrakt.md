# 2 — Twój własny kontrakt (5 min)

Napisz **mały** kontrakt w `mine/MojKontrakt.sol` (host). Wystarczy: `owner`, jedna funkcja, którą może wywołać **ktoś inny**, jedna funkcja `view` i event.

```solidity
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

contract MojKontrakt {
    address public owner;
    constructor() { owner = msg.sender; }
    // tu Twoja funkcja + event
}
```

Pomysły (wybierz jeden):
- **Licznik lajków:** `like()` zwiększa licznik, `likes()` zwraca wynik.
- **Skarbonka:** `deposit()` payable, `withdraw()` tylko dla ownera.
- **Tablica ogłoszeń:** `post(string)` nadpisuje ostatnie ogłoszenie i zapisuje autora.
- **Głosowanie tak/nie:** `vote(bool)`, jeden głos na adres.
- **Lista obecności:** `checkIn()`, mapping `present[address]`.

```bash
forge build
forge create src/mine/MojKontrakt.sol:MojKontrakt --rpc-url $RPC --private-key $PK --broadcast
# konstruktor z argumentami?  ... --broadcast --constructor-args "tekst" 42   (zawsze na końcu)
export MOJ=0x...
```

Nie zdążysz? W kroku 3 użyj swojego Guestbooka (`$GB`).
