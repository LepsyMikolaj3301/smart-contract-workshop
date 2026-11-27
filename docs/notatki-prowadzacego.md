# Notatki prowadzącego — co opowiedzieć na warsztacie

> Dla prowadzącego, nie dla uczestników (katalog `docs/` nie trafia ani do obrazu `workshop`, ani na dashboard).
> **Przebieg warsztatu (15–20 min) → [scenariusz-20min.md](scenariusz-20min.md).** Ten plik to tło i ściąga do pytań.
> Założenie: sala zna podstawy smart kontraktów (transakcja, gas, `msg.sender`). Nie tłumaczymy tego od zera — opowiadamy, **na czym to działa** i **co widać w naszej sieci**.

---

## 0. Przebieg (15–20 min)

Szczegóły minuta po minucie: [scenariusz-20min.md](scenariusz-20min.md).

| Krok | Plik zadania | Co robią |
|---|---|---|
| 0 | `00-start.md` | `make up`, `make check`, `make shell`, dashboard |
| 1 | `01-guestbook.md` | razem: Guestbook z szablonu → `forge build` → `forge create` |
| 2 | `02-wlasny-kontrakt.md` | chwila na swój mały kontrakt, potem Ty pokazujesz swój PollBox; kroki 3–4 też na PollBoxie |
| 3 | `03-wymiana.md` | rejestracja w `$REGISTRY`, Bob woła kontrakt przez węzeł 2, odczyt z 3 |
| 4 | `04-awaria.md` | `make kill NODE=validator-3`, tx przechodzi, `make revive` |

Z sekcji poniżej na warsztacie zdążysz powiedzieć najwyżej po jednym zdaniu. Reszta przydaje się przy pytaniach.

---

## 1. Czym jest Hyperledger Besu

**Jedno zdanie:** Besu to **klient Ethereum napisany w Javie** (licencja Apache 2.0). Ten sam rodzaj oprogramowania co Geth czy Nethermind, ale z funkcjami do **sieci prywatnych / konsorcjalnych**.

Co warto powiedzieć:
- **Historia:** powstał w ConsenSys (PegaSys) jako *Pantheon*. W 2019 przekazano go do Hyperledger (Linux Foundation) i przemianowano na Besu. Dziś projekt jest w **LF Decentralized Trust** (następca Hyperledger Foundation).
- **Dwa tryby życia:**
  1. **Publiczny Ethereum mainnet** — Besu działa jako *execution client* w parze z *consensus clientem* (Teku, Lighthouse, Prysm…) przez Engine API. Besu wykonuje transakcje i trzyma stan, a o kolejności bloków decyduje PoS.
  2. **Sieć prywatna/permissioned** (nasz przypadek) — konsensus jest **wbudowany w Besu** (QBFT, IBFT 2.0, Clique). Nie ma beacon chaina ani stake'u.
- **Dlaczego Besu, a nie „jakiś blockchain dla firm”:** to **ten sam EVM i ten sam JSON-RPC** co na mainnecie. Solidity, Foundry, Hardhat, MetaMask, ethers.js, viem działają bez zmian. Kontrakt napisany dziś możesz wdrożyć jutro na Ethereum.
- **Funkcje „enterprise”:** permissioning (allowlisty węzłów i kont), metryki Prometheus, pluginy, wybór konsensusu, GraphQL. Historycznie także prywatne transakcje (Tessera) — ta funkcja jest wycofywana, więc nie warto jej obiecywać.
- **Kontekst rynkowy:** GoQuorum (fork Getha od JPMorgan, potem ConsenSys) jest wygaszany, a ConsenSys poleca migrację na Besu. Besu jest dziś domyślnym wyborem dla sieci EVM w konsorcjach (pilotaże CBDC, tokenizacja aktywów, łańcuchy dostaw).
- **Wersjonowanie CalVer:** u nas `hyperledger/besu:26.11.1` = rok 2026, listopad.

---

## 2. Architektura węzła Besu

```
                ┌──────────────────────────── węzeł Besu ────────────────────────────┐
  cast / forge  │  API: JSON-RPC (HTTP/WS) · GraphQL                                 │
  dashboard ───▶│   ETH  NET  WEB3  TXPOOL  QBFT   (u nas włączone w docker-compose) │
                │──────────────────────────────────────────────────────────────────── │
                │  Transaction pool (mempool) ◀─── gossip tx od innych węzłów         │
                │──────────────────────────────────────────────────────────────────── │
                │  Konsensus (wymienny):  QBFT | IBFT2 | Clique | Engine API (PoS)    │
                │──────────────────────────────────────────────────────────────────── │
                │  EVM — wykonanie transakcji (Berlin/London/Shanghai z genesis)      │
                │──────────────────────────────────────────────────────────────────── │
                │  World state: Merkle Patricia Trie (Bonsai / Forest) na RocksDB     │
                │──────────────────────────────────────────────────────────────────── │
                │  P2P: devp2p / RLPx, discovery, port 30303, enode://pubkey@ip:port  │
                └──────────────────────────────────────────────────────────────────────┘
```

Warstwy, od góry:
1. **API** — jedyne miejsce, przez które rozmawiamy z węzłem. `cast call` → `eth_call`, `cast send` → `eth_sendRawTransaction` (transakcję podpisuje `cast` lokalnie, a węzeł dostaje już podpisaną). Węzeł **nie zna kluczy prywatnych** uczestników.
2. **Mempool** — transakcja wysłana do węzła 2 jest rozgłaszana (gossip) do pozostałych. Do bloku wkłada ją **proponent**, niezależnie od tego, który węzeł ją przyjął. Przy utracie kworum (2 awarie) transakcja **czeka w mempoolu**, dopóki kworum nie wróci.
3. **Konsensus** — wymienny moduł. To jedyna warstwa, która różni naszą sieć od mainnetu.
4. **EVM** — identyczny jak na mainnecie, ale *tylko w zakresie hard forków włączonych w genesis*. U nas to Shanghai, więc w `foundry.toml` jest `evm_version = "shanghai"`. Kontrakt skompilowany pod Cancun (np. `TSTORE`, `MCOPY`) nie zadziała. **Kompilator musi celować w fork łańcucha.**
5. **Stan** — trie Merkle (hash stanu siedzi w nagłówku bloku, `stateRoot`). Bonsai to domyślny format: płaski stan + „trie logs”, dużo mniej miejsca na dysku niż klasyczny Forest.
6. **P2P** — węzły znajdują się po `enode://<klucz publiczny>@<ip>:30303`. U nas są to **bootnodes** w `.env`, generowane przez `scripts/generate-genesis.py`.

---

## 3. Co my właściwie uruchomiliśmy

### 3.1 Topologia

```
 Laptop uczestnika (wszystko na 127.0.0.1, nic nie wychodzi na zewnątrz)
 ┌───────────────────────────────────────────────────────────────────────────┐
 │ docker network "workshop" 172.25.0.0/24                                   │
 │                                                                           │
 │   validator-1 (.11) ◀──p2p──▶ validator-2 (.12) ◀──p2p──▶ validator-3 (.13)│
 │      :8545                      :8546                      :8547          │
 │        ▲  ▲                       ▲                          ▲            │
 │        │  └──── dashboard (nginx, :3000) — odpytuje RPC co ~2 s ─┘         │
 │        │                                                                  │
 │   workshop (Foundry: forge, cast, solc) — $RPC1/$RPC2/$RPC3, konta A/B/C  │
 │        └─ ./mine  ⇄  src/mine   (Twoje kontrakty zostają na hoście)        │
 └───────────────────────────────────────────────────────────────────────────┘
```

- **3 walidatory Besu** — każdy ma własny klucz (`network/keys/validator-N.key`) i własny wolumen z bazą (`validator-N-data`). Każdy jest **jednocześnie walidatorem i węzłem RPC**. W produkcji się to rozdziela (patrz krok 4).
- **Dashboard** — statyczny HTML + nginx, odpytuje węzły przez JSON-RPC: `eth_blockNumber`, `eth_getBlockByNumber`, `net_peerCount`, `qbft_getValidatorsByBlockNumber`. Warto powiedzieć, że **to zwykły klient RPC** — ta sama droga co `cast`.
- **Kontener `workshop`** — Foundry. `entrypoint.sh` czeka na sieć i wdraża `Registry`.
  - 💡 **Ciekawostka:** adres `$REGISTRY` jest znany **przed wdrożeniem**. Adres kontraktu z `CREATE` to `keccak256(rlp(deployer, nonce))[12:]`, a deployer ma nonce 0 (`cast compute-address`). Dlatego entrypoint sprawdza tylko, czy pod tym adresem jest już kod.

### 3.2 `network/genesis.json` — pokaż go na ekranie

| Pole | Wartość | Co powiedzieć |
|---|---|---|
| `chainId` | 1337 | ochrona przed replay (EIP-155): podpisana tx z tej sieci nie zadziała na innej |
| `berlinBlock`, `londonBlock`, `shanghaiTime` | 0 | wszystkie forki od bloku 0 → dlatego `evm_version = shanghai` |
| `zeroBaseFee` + `BESU_MIN_GAS_PRICE=0` | | **gas jest liczony, ale nic nie kosztuje**. Limit gasu nadal chroni przed nieskończoną pętlą |
| `gasLimit` | `0x2faf080` = 50 mln | limit gasu na blok |
| `qbft.blockperiodseconds` | 2 | nowy blok co ~2 s (widać na dashboardzie) |
| `qbft.requesttimeoutseconds` | 4 | po ilu sekundach bez bloku zmienia się runda (→ krok 4) |
| `qbft.epochlength` | 30000 | co ile bloków resetują się oczekujące głosy na zmianę walidatorów |
| `alloc` | 4 konta | prealokacja ETH: deployer (1 mld) + Alice/Bob/Carol (po 100) |
| `extraData` | RLP | **tu jest lista walidatorów**: `RLP([vanity 32B, [adresy walidatorów], vote, round, seals])` |
| `mixHash` | `0x6374…6365` | 💡 to ASCII: **„ctical byzantine fault tolerance”** — końcówka „practical BFT”. Magiczna stała, po której Besu rozpoznaje bloki IBFT/QBFT |
| `difficulty` | 1 | brak PoW, pole szczątkowe |

Puenta: **cała „władza” w sieci wynika z tego pliku.** Kto jest w `extraData`, ten podpisuje bloki. Każdy węzeł musi mieć *bajt w bajt* ten sam genesis — inaczej hash bloku 0 się różni i węzły się nie połączą.

---

## 4. QBFT — konsensus, który widzą na dashboardzie

### 4.1 Rodowód
PBFT (Castro & Liskov, 1999) → **IBFT** (Istanbul BFT, Quorum/AMIS, 2017) → IBFT 2.0 → **QBFT**, zalecany dziś w Besu. Należy do rodziny **klasycznego BFT**: znany zbiór uczestników, głosowanie, natychmiastowa ostateczność. Działa inaczej niż „najdłuższy łańcuch” z PoW.

### 4.2 Jedna runda = jeden blok

```
 proponent (round-robin)      pozostali walidatorzy
        │  PROPOSAL (blok) ──────────▶ │
        │ ◀──────── PREPARE ────────── │   „widzę ten blok i jest poprawny”
        │ ◀──────── COMMIT  ────────── │   „zobowiązuję się do niego” + podpis (commit seal)
        ▼
 ≥ ⌈2N/3⌉ commitów  →  blok zapisany, seals trafiają do extraData nagłówka  →  FINALNY
```

- **Proponent zmienia się po kolei** (round-robin po liście walidatorów).
- **Ostateczność natychmiastowa:** blok z kworum podpisów nigdy nie zostanie cofnięty. Nie ma reorgów ani „czekania na 12 potwierdzeń” (dla porównania: PoS finalizuje po ~13 min).
- **Round change:** jeśli w ciągu `requesttimeoutseconds` (4 s) nie powstanie blok, walidatorzy wysyłają ROUND-CHANGE i następny w kolejce zostaje proponentem. Timeout rośnie z każdą kolejną nieudaną rundą.

### 4.3 Ile awarii przeżyjemy

Kworum = ⌈2N/3⌉. Tolerancja na złośliwe węzły (Byzantine): f = ⌊(N−1)/3⌋.

| N walidatorów | kworum | przeżyje *crash* | przeżyje *złośliwych* |
|---|---|---|---|
| 1 | 1 | 0 | 0 |
| 3 | 2 | **1** | **0** ⚠️ |
| 4 | 3 | 1 | 1 |
| 5 | 4 | 1 | 1 |
| 7 | 5 | 2 | 2 |

Pytanie do sali: „Dlaczego 4 walidatory, a nie 3, skoro oba przeżywają jedną awarię?” Odpowiedź: przy 3 jeden **złośliwy** węzeł + jeden zwykły crash = sieć może zrobić coś złego albo stanąć. Przy 4 jeden kłamca nie zbierze kworum na fałszywy blok. **Nasze 3 to demonstracja awarii, nie bezpieczeństwa przed atakiem.**

### 4.4 Co zmierzyłem przed warsztatem (warto powiedzieć!)

Pomiar na tej konfiguracji (`blockperiodseconds=2`, `requesttimeoutseconds=4`):
- 3/3 walidatory: ~6 bloków na 12 s,
- **1 padnięty: tylko ~2 bloki na 12 s** — sieć działa, ale **wolniej**,
- 2 padnięte: 0 bloków (numer stoi),
- po `revive` wszystkie 3 węzły dogoniły ten sam numer bloku w < 40 s.

**Dlaczego przy 1 awarii jest wolniej?** Martwy walidator co trzecią rundę jest proponentem. Wtedy sieć czeka 4 s na timeout i robi round change. Stąd w treści kroku 4 dopisek „czasem z opóźnieniem kilku sekund”. To dobry moment, żeby pokazać, że **dostępność degraduje się stopniowo, a bezpieczeństwo nie.**

### 4.5 Zarządzanie walidatorami (na zadane pytanie)
Walidatorów dodaje się i usuwa **głosowaniem obecnych walidatorów**: `qbft_proposeValidatorVote(adres, true)` przez JSON-RPC. Głos jedzie w nagłówku bloku, a przy większości lista w `extraData` się zmienia. Druga opcja: lista walidatorów w **smart kontrakcie** (validator contract). Moduł `QBFT` jest włączony w API, więc można pokazać:
```bash
cast rpc qbft_getValidatorsByBlockNumber latest --rpc-url $RPC1
```

---

## 5. Punkty do omówienia przy zadaniach

**Krok 0 — start.** Numery bloków mogą się różnić o 1, bo każdy węzeł importuje blok chwilę po innych. `cast call` czyta **lokalną** kopię stanu wybranego węzła: nie robi transakcji i nie idzie przez konsensus.

**Krok 1 — Guestbook.** `forge create` = transakcja z `to = null` i `data = initcode`. Konstruktor wykonuje się raz, a na łańcuchu zostaje *runtime bytecode*. Event `Signed` to log w receipt. `payable` + `msg.value`, wzorzec `withdraw` (pull, nie push), kontrola dostępu przez `require(msg.sender == owner)`.

**Krok 2 — własny kontrakt.** Dajesz ~3 min, potem pokazujesz PollBox; kroki 3–4 demonstrujesz na nim, a sala powtarza na swoim kontrakcie. Powiedz, żeby był mały (jedna funkcja zapisu, jeden `view`). Najczęstsze błędy: brak `;`, brak `external`/`public`, `--constructor-args` przed `--broadcast` (zjada kolejne flagi, musi być na końcu). Kto nie zdąży, używa swojego Guestbooka w kroku 3.

**Krok 3 — wymiana (Registry).** Zapis przez węzeł 1 i 2, odczyt z 3. Pokaż, że **każdy węzeł przyjmuje transakcje**, ale tylko proponent je układa. `mapping isRegistered` + `require` = prosta kontrola unikalności (`Już zarejestrowano`). Pytanie: „czy Bob może zarejestrować się dwa razy z innego konta?” (tak — Sybil; tożsamość ≠ adres). Pole w rejestrze nazywa się `guestbook`, ale przyjmuje adres dowolnego kontraktu.

**Krok 4 — awaria (punkt kulminacyjny).**
- 2 z 3 to nadal kworum, więc sieć działa. Bloki są wolniejsze: martwy walidator co trzecią rundę miał proponować blok i sieć czeka 4 s na timeout (sekcja 4.4). W teście tx przeszła po ~7 s, a po `revive` węzeł 3 dogonił resztę w ~8 s.
- Na pytanie „a dwie awarie?”: brak kworum = sieć staje. **Bezpieczeństwo > dostępność**: transakcja wisi w mempoolu i wchodzi do bloku po powrocie kworum.
- Na pytanie „a gdy padnie `validator-1`?”: to Twój węzeł RPC. Sieć działa dalej, ale musisz przełączyć się na `$RPC2`. W produkcji walidatory stoją za firewallem, a ruch obsługują osobne węzły RPC.

---

## 6. Dyskusja na koniec: kiedy prywatny blockchain ma sens?

- **Jeśli wszystkie walidatory kontroluje jedna firma, to jest to wolna, replikowana baza danych.** Wartość pojawia się, gdy walidatorami są **różne organizacje, które sobie nie ufają** (konsorcjum banków, dostawcy w łańcuchu dostaw, regulator + uczestnicy rynku).
- PoA = zaufanie oparte na **tożsamości i odpowiedzialności prawnej**, a nie na kapitale (PoS) czy prądzie (PoW).
- Zaleta EVM: kod i narzędzia są przenośne między siecią prywatną, L2 i mainnetem.
- Pytanie prowokacyjne: „Co się stanie, gdy 2 z 3 firm-walidatorów się zmówią?” (mogą cenzurować i przepisywać przyszłe reguły. Przeszłości nie przepiszą bez śladu, bo podpisy są w nagłówkach).

---

## 7. Pytania, które mogą paść

- **„Czy to prawdziwe Ethereum?”** — Ten sam EVM, format transakcji, JSON-RPC i narzędzia. Inny konsensus i genesis. MetaMask też zadziała: RPC `http://localhost:8545`, chain id 1337 (klucze są publiczne, więc tylko do testów).
- **„Ile TPS?”** — Zależy od gasu transakcji: limit 50 mln gasu na blok co 2 s. Prosty transfer to 21 000 gasu → teoretycznie ~1 200 transferów/s. W praktyce mniej, ograniczeniem jest wykonanie i sieć. Nie podawaj twardych liczb.
- **„Czemu gas, skoro jest darmowy?”** — Gas to miara pracy i ochrona przed pętlą nieskończoną. Cena 0 to tylko decyzja ekonomiczna tej sieci.
- **„Gdzie są dane?”** — W wolumenach Dockera `validator-N-data` (RocksDB). `make reset` je kasuje i łańcuch startuje od zera.
- **„Czy mogę dołączyć do sieci sąsiada?”** — Każdy ma identyczny genesis i identyczne klucze walidatorów. Technicznie dałoby się połączyć sieci, ale celowo są izolowane (porty tylko na `127.0.0.1`).

---

## 8. Stan testów (27.11.2026)

| Test | Wynik |
|---|---|
| `make check` | ✅ forge 1.9.0, 3 węzły na tym samym bloku, dashboard OK |
| `make test` (Foundry: Guestbook, Registry) | ✅ 6/6 |
| `make smoke` — e2e całego warsztatu na świeżym łańcuchu | ✅ 33/33 |
| `make pollbox` (e2e `mine/PollBox.sol`) | ✅ 34/34 |

`make smoke` robi to samo co uczestnik: kopiuje szablon do `mine/` i uzupełnia TODO, pisze własny kontrakt ze szkieletu z `02`, wykonuje komendy z `01`–`04` i z pokazu PollBoxa, a na hoście robi `make kill/revive NODE=validator-3`. Pliki testowe (`mine/_e2e_*.sol`) usuwa po sobie. Pomiar przy 1 awarii: tx przeszła po ~6 s, węzeł 3 dogonił resztę ~8 s po revive.

**Przed warsztatem:**
- `make smoke` rejestruje Alicję w `Registry` (raz na łańcuch). Po teście zrób `make reset && make up`, inaczej krok 3 zwróci `Już zarejestrowano`.
- Obraz `workshop` ma zadania i kontrakty skopiowane przy budowaniu. Po zmianach w repo: `docker compose --profile tools build`. Dashboard czyta zadania na żywo.
- `participant/Dockerfile` używa `foundry:latest` (dziś forge 1.9.0). Zbuduj obraz przed warsztatem i go nie przebudowuj albo przypnij wersję.
- `make shell` robi `mkdir -p mine`, bo inaczej Docker tworzy `mine/` jako root i kopiowanie szablonu kończy się `Permission denied` (Linux/WSL). Działa, gdy UID na hoście = 1000 (jak `foundry` w obrazie).
