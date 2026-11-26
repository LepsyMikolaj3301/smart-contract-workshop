# Zad. 4 — Awaria walidatorów (sam wyłączasz węzły)

Sieć ma **3 walidatorów QBFT**. Blok wymaga podpisów **2 z 3** (kworum = ⌈2N/3⌉ = 2).
Czyli: **1 awaria — sieć działa**, **2 awarie — sieć staje** (a po powrocie kworum nadrabia).

Wyłączaj walidatory w **drugim terminalu na hoście** (w katalogu repo), a transakcje wysyłaj z powłoki `workshop`. Miej otwarty dashboard: http://localhost:3000.

## Część 1: pada 1 walidator
```bash
make kill NODE=validator-3        # (host)
```
- `cast block-number --rpc-url $RPC3` — brak odpowiedzi. Użyj `$RPC1`.
- `cast send $GB "sign(string)" "przy 1 awarii" --rpc-url $RPC1 --private-key $PK` — przejdzie (czasem z opóźnieniem kilku sekund).
- Dashboard: węzeł 3 czerwony, ale bloki płyną.

## Część 2: padają 2 walidatory
```bash
make kill NODE=validator-2        # (host)
```
```bash
cast block-number --rpc-url $RPC1
cast send $GB "sign(string)" "wisze…" --async --rpc-url $RPC1 --private-key $PK   # zwraca hash od razu
sleep 10; cast block-number --rpc-url $RPC1                                      # ten sam numer!
cast receipt <hash> --async --rpc-url $RPC1                                # brak wyniku — tx w mempoolu
```
Dashboard: baner „Konsensus utracony”, w wykresie rośnie luka.

## Część 3: odzyskanie
```bash
make revive NODE=validator-2; make revive NODE=validator-3     # (host)
```
Po chwili kworum wraca, wisząca transakcja wchodzi do bloku, a `cast receipt <hash>` pokazuje wynik.

**Eksperymenty:** co się stanie, gdy padnie `validator-1` (węzeł, do którego mówisz)? Czy da się wysłać transakcję przez `$RPC2` po padzie 1 walidatora?

> Wniosek: system nie ma jednego punktu awarii, ale bezpieczeństwo (zgoda większości walidatorów) ważniejsze jest od dostępności — bez kworum nic nie jest zatwierdzane.
> Uwaga: 3 walidatory to demonstracja tolerancji na *awarie* (crash), nie na złośliwe węzły — do tego QBFT potrzebuje ≥ 4.
