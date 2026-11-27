# 4 — Awaria walidatora (ostatni test)

Sieć ma **3 walidatorów QBFT**. Blok wymaga podpisów **2 z 3**, więc jedną awarię sieć powinna przeżyć.
Miej otwarty dashboard: http://localhost:3000.
`"like()"` / `"likes()(uint256)"` podmień na swoje funkcje zapisu i odczytu z kroku 3 (krok B).

W **drugim terminalu na hoście** (katalog repo) wyłącz walidatora:
```bash
make kill NODE=validator-3
```
W powłoce `workshop`:
```bash
cast block-number --rpc-url $RPC3                                     # brak odpowiedzi: węzeł leży
cast send $MOJ "like()" --rpc-url $RPC1 --private-key $PK_B           # przechodzi, czasem po kilku sekundach
cast call $MOJ "likes()(uint256)" --rpc-url $RPC2
```
Dashboard: węzeł 3 czerwony, bloki dalej powstają, ale wolniej.

Przywróć węzeł (host) i sprawdź, czy dogonił resztę:
```bash
make revive NODE=validator-3
```
```bash
cast call $MOJ "likes()(uint256)" --rpc-url $RPC3                     # po chwili: ten sam wynik co na węźle 2
```

> **Wniosek:** nie ma jednego punktu awarii. Przy 3 walidatorach przeżywamy 1 awarię (crash). Na złośliwy węzeł QBFT potrzebuje co najmniej 4 walidatorów.
