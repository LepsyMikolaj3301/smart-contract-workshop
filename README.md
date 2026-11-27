# Smart Contract Workshop — własna sieć PoA na każdym laptopie

Każdy uczestnik uruchamia **własną, lokalną sieć** 3 walidatorów Hyperledger Besu (QBFT) w Dockerze, widzi ich pracę na dashboardzie, wdraża Guestbook z szablonu i własny kontrakt, daje go do użycia innym przez rejestr i wyłącza jednego walidatora, by zobaczyć, jak konsensus znosi awarię. Całość trwa 15–20 min (scenariusz: `docs/scenariusz-20min.md`). Żadnego łączenia się z cudzymi urządzeniami — wszystko działa na `localhost`.

## Start (każdy uczestnik)
Wymagania: Docker + Compose v2. Foundry na hoście niepotrzebny.
```bash
make up       # 3 walidatory + dashboard → http://localhost:3000
make check    # czy wszystko działa: forge, 3 węzły, dashboard
make shell    # powłoka z Foundry; czeka na sieć, wdraża Registry
```
W powłoce są już ustawione: `$RPC`/`$RPC1..3` (węzły 1–3), konta Alice (`$PK`, `$ADDR`, `$ME`), Bob (`$PK_B`, `$ADDR_B`), Carol (`$PK_C`, `$ADDR_C`; po 100 ETH, gas = 0), `$REGISTRY`. Chain id `1337`.
Kroki warsztatu (0 start, 1 Guestbook, 2 własny kontrakt, 3 wymiana, 4 awaria): `/workshop/exercises/` w powłoce lub http://localhost:3000/participant/exercises/. Twoje kontrakty: `./mine/` na hoście (= `src/mine/` w kontenerze).

| Komenda | Działanie |
|---|---|
| `make check` | sprawdzenie środowiska (krok 0) |
| `make kill NODE=validator-3` / `make revive NODE=validator-3` | wyłącz / włącz walidatora (krok 4) |
| `make down` / `make reset` | stop / stop + skasowanie łańcucha |
| `make test` | testy kontraktów (`forge test`) |
| `make smoke` | e2e całego warsztatu (kroki 0–4 + pokaz PollBoxa, łącznie z kill/revive validator-3); na świeżym łańcuchu |
| `make pollbox` | e2e kontraktu prowadzącego (najpierw `cp docs/demo/PollBox.sol mine/`) |

Portów (tylko `127.0.0.1`): `3000` dashboard, `8545/8546/8547` RPC węzłów 1–3. Podsieć Dockera to `172.25.0.0/24` — przy kolizji zmień ją w `docker-compose.yml` i w `scripts/generate-genesis.py` (adresy enode), potem uruchom `python3 scripts/generate-genesis.py`.

### Przed warsztatem (z internetem)
`make up && docker compose --profile tools build` — ściąga obrazy Besu, nginx, Foundry i kompilator Solidity do cache obrazu; potem wszystko działa offline.

## Struktura
| Ścieżka | Zawartość |
|---|---|
| `docker-compose.yml` | 3× Besu (stałe IP 172.25.0.11–13), dashboard (nginx), `workshop` (powłoka Foundry, profil `tools`) |
| `network/` | **gotowe, wspólne dla wszystkich** `genesis.json`, `keys/`, `accounts.env`; `.env` w korzeniu — enode'y. Regeneracja: `network/generate-keys.sh` + `scripts/generate-genesis.py` |
| `contracts/` | projekt Foundry: `src/`, `src/templates/`, `test/`, `script/Deploy.s.sol` |
| `participant/` | `Dockerfile`, `entrypoint.sh`, `exercises/00…04` |
| `docs/` | dla prowadzącego: scenariusz 20 min, notatki, `demo/PollBox.sol` (nie trafia do obrazu ani na dashboard) |

## Uwagi
- **Kworum:** QBFT wymaga ⌈2N/3⌉ podpisów — dla N=3 to 2. Jedna awaria jest przetrwana, dwie zatrzymują sieć. To tolerancja na *awarie*, nie na złośliwe węzły (potrzeba ≥ 4 walidatorów).
- Wszystkie klucze są **publiczne i jednorazowe** (sieć testowa, w repo) — nie używaj ich nigdzie indziej.
- Sieci uczestników są od siebie niezależne: „ktoś inny” z kroku 3 to konto Bob/Carol na Twojej sieci.
