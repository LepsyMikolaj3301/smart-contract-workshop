# Wstęp — krótkie przypomnienie

## Smart kontrakt w 5 zdaniach

1. **Smart kontrakt to program zapisany w blockchainie** — kod (bytecode EVM) i jego stan (zmienne) leżą pod konkretnym adresem, tak jak saldo na zwykłym koncie.
2. **Wywołuje się go transakcją**: podpisujesz ją kluczem prywatnym, a każdy węzeł wykonuje ten sam kod na tych samych danych i dostaje **ten sam wynik**.
3. **Zapis kosztuje, odczyt jest darmowy**: `cast send` zmienia stan (transakcja → blok → gas), a `cast call` tylko czyta stan lokalnie z węzła.
4. **Kod po wdrożeniu jest niezmienny** — reguły (np. „wypłata wymaga 2 podpisów”) egzekwuje sieć, a nie czyjaś dobra wola. Albo cała transakcja się udaje, albo jest w całości wycofywana (`revert`), bez stanów pośrednich.
5. **Kontrakt może trzymać i przesyłać pieniądze** (ETH, tokeny), więc może być pośrednikiem, któremu nie trzeba ufać: sejfem, giełdą, rejestrem.

```
Ty ──podpisana tx──▶ węzeł RPC ──▶ mempool ──▶ walidator składa blok
                                                    │
               każdy węzeł wykonuje kod kontraktu ◀─┘  → nowy, wspólny stan
```

## Proof of Stake — kto dopisuje bloki?

Blockchain potrzebuje reguły, która mówi, **kto ma prawo zaproponować następny blok** i **kiedy blok jest ostateczny**.

- **Walidatorem zostaje się przez stake**: ktoś blokuje kapitał (w Ethereum 32 ETH) jako zabezpieczenie.
- **Proponent bloku jest losowany** spośród walidatorów, a pozostali **głosują** (atestują), że blok jest poprawny.
- **Blok jest ostateczny (finalized)**, gdy zagłosują za nim walidatorzy mający **≥ 2/3 całego stake'u**.
- **Oszustwo kosztuje**: kto podpisze dwa sprzeczne bloki, traci część stake'u (*slashing*). Bezpieczeństwo wynika z ekonomii, a nie z mocy obliczeniowej (tak jak w PoW).

### A u nas? Proof of Authority (QBFT)

Nasza sieć działa na tej samej zasadzie głosowania **2/3**, ale **walidatorzy są znani z góry** (3 węzły Besu zapisane w `genesis.json`) i nie wpłacają stake'u. Prawo do walidacji wynika z **tożsamości**, a nie z kapitału.

| | Proof of Stake (Ethereum) | Proof of Authority (nasza sieć, QBFT) |
|---|---|---|
| Kto waliduje | każdy, kto zablokuje stake | lista węzłów w genesis |
| Kara za oszustwo | slashing (utrata stake'u) | usunięcie z listy walidatorów |
| Ostateczność | ~13 min (2 epoki) | natychmiast, w każdym bloku |
| Kworum | ≥ 2/3 stake'u | ⌈2N/3⌉ podpisów → **2 z 3** |

> **Wniosek:** smart kontrakty działają tak samo w PoS i w PoA. Zmienia się tylko to, *kto* uzgadnia kolejność transakcji. W Zad. 4 sami sprawdzicie, co się dzieje, gdy kworum się rozpada.

## Plan warsztatu

| # | Scenariusz | Czego się uczymy |
|---|---|---|
| 0 | [Jedna sieć, trzy kopie](00-consensus.md) | każdy węzeł ma pełny, identyczny stan |
| 1 | [Księga gości](01-guestbook.md) | piszemy i wdrażamy pierwszy kontrakt |
| 2 | [Rejestr](02-registry.md) | wspólny kontrakt, zapisy przez różne węzły |
| 3 | [Wymiana podpisów i ETH](03-exchange.md) | transakcja z wartością: wysyłamy przez węzeł 2, czytamy z węzła 3 |
| 4 | [Awaria walidatorów](04-fault-tolerance.md) | kworum: 1 awaria — działa, 2 awarie — sieć stoi |
| 5 | [Sejf: multisig + timelock](05-vault.md) | reguły zaufania zapisane w kodzie |
| 6 | [Bonus: token + atomowa wymiana](06-bonus-swap.md) | ERC-20 i wymiana bez pośrednika |
