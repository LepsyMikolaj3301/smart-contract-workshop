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

## Kto dopisuje bloki? Proof of Authority (QBFT)

Na mainnecie Ethereum walidatorem zostaje każdy, kto zablokuje stake (PoS). U nas **walidatorzy są znani z góry**: 3 węzły Besu zapisane w `genesis.json`. Co ~2 s jeden proponuje blok, a blok wchodzi, gdy podpiszą go **2 z 3** (⌈2N/3⌉). Blok jest od razu ostateczny, a gas kosztuje 0.

> Smart kontrakty działają tak samo w PoS i w PoA. Zmienia się tylko to, *kto* uzgadnia kolejność transakcji. W kroku 4 sprawdzicie, co się dzieje, gdy jeden walidator padnie.

## Plan warsztatu (~20 min)

| # | Krok | Czego się uczymy |
|---|---|---|
| 0 | [Start](00-start.md) | sieć działa, 3 węzły mają ten sam stan |
| 1 | [Księga gości (razem)](01-guestbook.md) | szablon → `forge build` → `forge create` |
| 2 | [Twój własny kontrakt](02-wlasny-kontrakt.md) | to samo, ale Twój pomysł |
| 3 | [Wymiana](03-wymiana.md) | rejestr kontraktów; ktoś inny woła Twój kontrakt przez inny węzeł |
| 4 | [Awaria walidatora](04-awaria.md) | kworum 2 z 3: jedna awaria nie zatrzymuje sieci |
