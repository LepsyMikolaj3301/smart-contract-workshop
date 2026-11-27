# 4 — Awaria walidatora (ostatni test)

Sieć ma **3 walidatorów QBFT**. Blok wymaga podpisów **2 z 3**, więc jedną awarię sieć powinna przeżyć.
Potrzebujesz **dwóch terminali**: hosta (katalog repo, komendy `make`) i powłoki `workshop` (komendy `cast`). Miej otwarty dashboard: http://localhost:3000.

W komendach `cast` użyj **swoich** funkcji z kroku 3: zamiast `"like()"` wpisz swoją funkcję zapisu, zamiast `"likes()(uint256)"` swoją funkcję odczytu.
Sprawdź, czy masz adres kontraktu: `echo $ADR` (jeśli pusto: `export ADR=$MOJ`).

## Krok A — wyłącz walidatora 3 (host)

```bash
make kill NODE=validator-3
```
✔ Na dashboardzie węzeł 3 robi się czerwony, a bloki dalej przybywają (wolniej).

## Krok B — sprawdź, że węzeł 3 nie odpowiada (`workshop`)

```bash
cast block-number --rpc-url $RPC3
```
✔ Błąd `dns error` / `Name or service not known`: węzeł leży.

## Krok C — wyślij transakcję przez węzeł 1 (`workshop`)

```bash
cast send $ADR "like()" --rpc-url $RPC1 --private-key $PK_B
```
✔ `status 1 (success)`, czasem dopiero po kilku sekundach: sieć czeka na timeout martwego proponenta.

## Krok D — odczytaj wynik z węzła 2 (`workshop`)

```bash
cast call $ADR "likes()(uint256)" --rpc-url $RPC2
```
✔ Widzisz efekt transakcji z kroku C.

## Krok E — włącz walidatora z powrotem (host)

```bash
make revive NODE=validator-3
```
✔ Po kilku sekundach węzeł 3 jest znowu zielony.

## Krok F — czy węzeł 3 dogonił resztę? (`workshop`)

```bash
cast call $ADR "likes()(uint256)" --rpc-url $RPC3
```
✔ Ten sam wynik co w kroku D. Błąd albo stara wartość? Odczekaj 10 s i powtórz.

> **Wniosek:** nie ma jednego punktu awarii. Przy 3 walidatorach przeżywamy 1 awarię (crash). Na złośliwy węzeł QBFT potrzebuje co najmniej 4 walidatorów.
