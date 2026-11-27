# 0 — Start: czy wszystko działa?

Na hoście, w katalogu repo:
```bash
make up        # = docker compose up -d --build: 3 walidatory + dashboard
make check     # wersja forge, numer bloku na każdym z 3 węzłów, dashboard OK
make shell     # powłoka z Foundry, kontami i adresem $REGISTRY (zostaw ją otwartą)
```

Otwórz http://localhost:3000: trzy zielone węzły, nowy blok co ~2 s.

W powłoce `workshop`:
```bash
forge --version
cast block-number --rpc-url $RPC1; cast block-number --rpc-url $RPC3
cast balance $ME --rpc-url $RPC2 --ether      # 100 ETH, na każdym węźle tyle samo
```

**Sprawdź:** numery bloków różnią się najwyżej o 1, saldo jest wszędzie takie samo.

## Ściąga: podstawowe komendy

**Host** (katalog repo):
| Komenda | Co robi |
|---|---|
| `make up` / `make down` | start / stop sieci (stan łańcucha zostaje) |
| `make shell` | powłoka `workshop` z Foundry; wyjście: `exit` |
| `make kill NODE=validator-3` / `make revive NODE=validator-3` | wyłącz / włącz walidatora (krok 4) |
| `make reset` | stop + skasowanie łańcucha (start od zera) |

**Zmienne w powłoce `workshop`:**
| Zmienna | Znaczenie |
|---|---|
| `$RPC1` `$RPC2` `$RPC3` (`$RPC` = `$RPC1`) | adresy węzłów 1–3 |
| `$PK` / `$ADDR` (= `$ME`) | Alice: klucz / adres (Ty) |
| `$PK_B` / `$ADDR_B`, `$PK_C` / `$ADDR_C` | Bob, Carol: „ktoś inny” |
| `$REGISTRY` | adres wspólnego rejestru kontraktów |

**Foundry:**
| Komenda | Co robi |
|---|---|
| `forge build` | kompiluje wszystkie kontrakty (też `src/mine/`) |
| `forge create <plik>:<Kontrakt> --rpc-url $RPC --private-key $PK --broadcast` | wdraża kontrakt; adres w linii `Deployed to:` |
| `... --broadcast --constructor-args "tekst" 42` | argumenty konstruktora, zawsze na końcu |
| `cast call <adres> "count()(uint256)" --rpc-url $RPC` | **odczyt** (darmowy, bez transakcji); po `()` typ wyniku |
| `cast send <adres> "sign(string)" "hej" --rpc-url $RPC --private-key $PK` | **zapis** = transakcja podpisana kluczem |
| `... --value 0.1ether` | dołącza ETH do transakcji (funkcja `payable`) |
| `cast balance <adres> --rpc-url $RPC --ether` | saldo konta lub kontraktu |
| `cast block-number --rpc-url $RPC` | numer ostatniego bloku |
| `cast receipt <hash> --rpc-url $RPC` | szczegóły wykonanej transakcji |

Zapisuj adresy kontraktów: `export GB=0x...`, potem używaj `$GB`.
