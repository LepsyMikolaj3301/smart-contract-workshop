# 3 — Wymiana: ktoś inny używa Twojego kontraktu

**Idea:** Ty (Alice) ogłaszasz swój kontrakt we wspólnym rejestrze `$REGISTRY`. Bob nie zna jego adresu: odczytuje go z rejestru, wywołuje Twoją funkcję przez **węzeł 2**, a wynik czytasz z **węzła 3**.

Wszystko robisz w powłoce `workshop` (`make shell`). Po każdym kroku jest **✔ Sprawdź**: nie idź dalej, dopóki się nie zgadza.

## Krok A — czy masz adres swojego kontraktu?

```bash
echo $MOJ                              # adres z kroku 2 ("Deployed to: 0x...")
cast code $MOJ --rpc-url $RPC1 | head -c 20; echo
```
✔ `echo` wypisuje `0x…` (42 znaki), a `cast code` zwraca długi ciąg zaczynający się od `0x6080…`.
- Puste `echo`? Wyszedłeś z powłoki (`exit` kasuje wszystkie `export`). Wpisz ponownie: `export MOJ=0x...` (adres z kroku 2).
- `cast code` zwraca samo `0x`? Pod tym adresem nie ma kontraktu (literówka albo łańcuch był resetowany). Wdróż jeszcze raz (krok 2).
- Nie masz własnego kontraktu? Użyj Guestbooka: `export MOJ=$GB`.

## Krok B — jakie funkcje ma Twój kontrakt?

```bash
forge build
cast interface out/MojKontrakt.sol/MojKontrakt.json     # podmień obie nazwy na nazwę swojego pliku i kontraktu
```
Wybierz dwie funkcje:
- **zapis**: bez `view`, np. `function like() external;` → w `cast send` piszesz `"like()"`,
- **odczyt**: z `view` i `returns`, np. `function likes() external view returns (uint256);` → w `cast call` piszesz `"likes()(uint256)"` (w drugim nawiasie typ wyniku).

Sygnatura to nazwa i **same typy** parametrów, bez nazw i spacji: `vote(uint256)`, nie `vote(uint256 id)`.

| Kontrakt | Bob wysyła (zapis) | Ty czytasz (odczyt) |
|---|---|---|
| licznik lajków | `"like()"` | `"likes()(uint256)"` |
| Guestbook | `"sign(string)" "Hej od Boba" --value 0.01ether` | `"count()(uint256)"` |
| głosowanie tak/nie | `"vote(bool)" true` | `"yes()(uint256)"` |
| lista obecności | `"checkIn()"` | `"present(address)(bool)" $ADDR_B` |

## Krok C — Alice rejestruje kontrakt (węzeł 1)

```bash
cast send $REGISTRY "register(string,address)" "Alice" $MOJ --rpc-url $RPC1 --private-key $PK
cast call $REGISTRY "isRegistered(address)(bool)" $ADDR --rpc-url $RPC1
```
✔ `cast send` wypisuje `status 1 (success)`, a `isRegistered` zwraca `true`.

## Krok D — Bob znajduje kontrakt w rejestrze (węzeł 2)

```bash
cast call $REGISTRY "count()(uint256)" --rpc-url $RPC2
cast call $REGISTRY "getParticipant(uint256)(string,address,address)" 0 --rpc-url $RPC2
export ADR=$(cast call $REGISTRY "getParticipant(uint256)(string,address,address)" 0 --rpc-url $RPC2 | tail -1)
echo $ADR $MOJ
```
✔ `count` = 1. `getParticipant` wypisuje 3 linie: `"Alice"`, Twój adres (`$ADDR`) i adres kontraktu. `$ADR` = `$MOJ`.
Na Twojej sieci jesteś jedynym uczestnikiem, więc wpis ma numer `0`.

## Krok E — Bob wywołuje Twój kontrakt (węzeł 2, klucz Boba)

Podmień `"like()"` na swoją funkcję zapisu z kroku B (z argumentami):
```bash
cast send $ADR "like()" --rpc-url $RPC2 --private-key $PK_B
```
✔ `status 1 (success)`, a w polu `from` jest adres Boba (`echo $ADDR_B`).

## Krok F — wynik czytasz z innego węzła (węzeł 3)

Podmień `"likes()(uint256)"` na swoją funkcję odczytu:
```bash
cast call $ADR "likes()(uint256)" --rpc-url $RPC3
```
✔ Widzisz efekt transakcji Boba, chociaż wysłał ją przez węzeł 2.

**Dla dociekliwych (30 s):**
- Zarejestruj się drugi raz (krok C): błąd `Już zarejestrowano`. Jedno konto = jeden wpis.
- Jeśli masz funkcję tylko dla ownera, wywołaj ją jako Bob (`--private-key $PK_B`): transakcja zostanie odrzucona (revert).

## Gdy coś nie działa

| Objaw | Przyczyna i rozwiązanie |
|---|---|
| `Error: parser error` | Pusta zmienna (`$MOJ`, `$ADR`). Krok A, potem `export`. |
| `Już zarejestrowano` | To konto już jest w rejestrze (np. po wcześniejszej próbie). Idź do kroku D albo zarejestruj jako Carol: `--private-key $PK_C`. |
| `execution reverted, data: "0x"` | Kontrakt nie ma takiej funkcji (literówka, inne typy, brak argumentu). Sprawdź sygnaturę w kroku B. |
| `execution reverted` z tekstem (np. `Tylko owner`) | Funkcja istnieje, ale Twój kontrakt odrzucił wywołanie przez `require`. Tekst mówi dlaczego. |
| `cast send` przechodzi, ale odczyt się nie zmienia | Zły adres: pod nim nie ma kontraktu, a transakcja na zwykły adres też „się udaje”. Sprawdź `cast code $ADR` (krok A). |
| Odczyt na węźle 3 pokazuje starą wartość | Blok jeszcze nie doszedł. Odczekaj 2 s i powtórz. |
| `dns error` / `Name or service not known` na `$RPC3` | Walidator 3 jest wyłączony (`make revive NODE=validator-3` na hoście). |
