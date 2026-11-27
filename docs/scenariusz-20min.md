# Scenariusz 15–20 min — własny kontrakt na własnej sieci Besu

> Dla prowadzącego. Tło i odpowiedzi na pytania: [notatki-prowadzacego.md](notatki-prowadzacego.md).

**Cel jednym zdaniem:** każdy uczestnik razem z Tobą wdraża Guestbook z szablonu, potem pisze i wdraża swój mały kontrakt, daje go do użycia „komuś innemu” przez rejestr i sprawdza, że sieć przeżywa awarię jednego walidatora.

---

## ⚠️ Warunek konieczny: wszystko gotowe PRZED startem

Obrazy ważą ok. **1,8 GB** (Besu 884 MB + Foundry 865 MB). Pobieranie na sali nie zmieści się w 20 minutach.
Wyślij uczestnikom dzień wcześniej:

```bash
git clone <repo> && cd smart-contract-workshop
make up && docker compose --profile tools build     # pobiera i buduje wszystko (~5–10 min, z internetem)
make down
```

Ty przed warsztatem:
- `make reset && make up`, żeby mieć świeży łańcuch (Alicja może się zarejestrować w `Registry` tylko raz),
- `cp docs/demo/PollBox.sol mine/`, czyli Twój gotowy kontrakt na koniec,
- dashboard na projektorze + drugi terminal na hoście (do `make kill`).

---

## Minuta po minucie

### 0:00–3:00 · Teoria + start (mówisz, oni uruchamiają)

Pierwsze zdanie: „Wpiszcie `make up`, potem `make check`, potem `make shell`”. Plik: `00-start.md`.
W tym czasie, z dashboardem na ekranie:

> „Na każdym laptopie działa teraz prawdziwa sieć Ethereum: **3 węzły Hyperledger Besu**. Ten sam EVM co na mainnecie, więc Solidity i Foundry działają bez zmian. Różni się tylko konsensusem.
>
> Smart kontrakt to program pod adresem w blockchainie. Wywołujecie go transakcją, a każdy węzeł wykonuje ten sam kod i dostaje ten sam wynik. `cast send` zmienia stan, `cast call` tylko czyta.
>
> Zamiast Proof of Stake mamy **QBFT, czyli Proof of Authority**. Walidatorzy są znani z góry, co 2 sekundy jeden proponuje blok, a blok wchodzi, gdy podpiszą go **2 z 3**. Gas jest liczony, ale kosztuje zero. Na koniec wyłączymy jednego walidatora.”

Gotowy jest ten, kto widzi w `make check` 3 numery bloków i „dashboard OK”.

### 3:00–7:00 · Guestbook razem (4 min)

Plik: `01-guestbook.md`. Uzupełniasz TODO 1–6 **na projektorze**, oni piszą równolegle w swoim edytorze (`mine/` jest na hoście).
Gotowe rozwiązanie do wklejenia (z numerami TODO w komentarzach): [demo/Guestbook.sol](demo/Guestbook.sol).

```bash
cp contracts/src/templates/Guestbook.template.sol mine/Guestbook.sol    # host
forge build                                                             # powłoka workshop
forge create src/mine/Guestbook.sol:Guestbook --rpc-url $RPC --private-key $PK --broadcast
export GB=0x...
cast send $GB "sign(string)" "Hello!" --value 0.1ether --rpc-url $RPC --private-key $PK
cast call $GB "count()(uint256)" --rpc-url $RPC3
```

Puenta: „`forge create` to zwykła transakcja, tylko bez adresata. Wysłaliście przez węzeł 1, przeczytaliście z węzła 3.”

### 7:00–12:00 · Własny kontrakt (5 min)

Plik: `02-wlasny-kontrakt.md` (szkielet + 5 pomysłów). Ty nic nie piszesz, chodzisz po sali.
Pilnuj, żeby był **mały**: `owner`, jedna funkcja zapisu, jeden `view`. Kto nie zdąży, w kroku 3 używa `$GB`.

```bash
forge build
forge create src/mine/MojKontrakt.sol:MojKontrakt --rpc-url $RPC --private-key $PK --broadcast
export MOJ=0x...
```

### 12:00–15:00 · Wymiana przez rejestr (3 min)

Plik: `03-wymiana.md`.

```bash
cast send $REGISTRY "register(string,address)" "Alice" $MOJ --rpc-url $RPC1 --private-key $PK
cast call $REGISTRY "getParticipant(uint256)(string,address,address)" 0 --rpc-url $RPC2
cast send $MOJ "<ich funkcja>" --rpc-url $RPC2 --private-key $PK_B      # Bob, węzeł 2
cast call $MOJ "<ich view>" --rpc-url $RPC3                             # odczyt z węzła 3
```

Puenta: „Bob nie znał adresu. Znalazł go w rejestrze, wysłał przez węzeł 2, a wynik widać na węźle 3. Nie ma centralnego serwera.”

### 15:00–18:00 · Awaria jednego walidatora (3 min)

Plik: `04-awaria.md`. Każdy u siebie:

```bash
make kill NODE=validator-3                                           # host
cast send $MOJ "<ich funkcja>" --rpc-url $RPC1 --private-key $PK_B   # przechodzi, czasem po ~5–7 s
make revive NODE=validator-3                                         # host
cast call $MOJ "<ich view>" --rpc-url $RPC3                          # po kilku sekundach ten sam wynik
```

Co mówisz:
- „2 z 3 to nadal kworum. Bloki są wolniejsze, bo martwy węzeł co trzecią kolejkę miał proponować blok i sieć czeka 4 s na timeout.”
- Po revive: „węzeł 3 dogonił resztę sam, nic nie zginęło”.
- Jeśli ktoś zapyta o dwie awarie: sieć staje, bo **woli stanąć, niż zatwierdzić coś bez zgody większości**.

### 18:00–20:00 · Pokaz PollBoxa + podsumowanie

Pokaż `mine/PollBox.sol`: głosowanie ważone saldem ETH, opcje dodaje tylko owner, `close()` blokuje dalsze głosy.

```bash
forge create src/mine/PollBox.sol:PollBox --rpc-url $RPC --private-key $PK --broadcast --constructor-args "Pizza czy kebab?"
export P=0x...
cast send $P "addOption(string)" "Pizza" --rpc-url $RPC --private-key $PK
cast send $P "addOption(string)" "Kebab" --rpc-url $RPC --private-key $PK
cast send $P "vote(uint256)" 1 --rpc-url $RPC2 --private-key $PK_B
cast call $P "winner()(uint256)" --rpc-url $RPC3
```

Jedno zdanie na koniec: **„Prywatny blockchain ma sens, gdy walidatorami są różne organizacje, które sobie nie ufają. Jeśli wszystkie kontroluje jedna firma, to jest to wolna baza danych.”**

---

## Ryzyka i plan B

| Problem | Reakcja |
|---|---|
| Ktoś nie pobrał obrazów | Siada z sąsiadem |
| `Permission denied` przy kopiowaniu do `mine/` (Linux/WSL) | `make shell` tworzy `mine/` sam. Jeśli katalog został już utworzony przez Dockera jako root: `sudo chown -R $USER mine` |
| Własny kontrakt się nie kompiluje | W kroku 3 i 4 użyć `$GB` (`sign(string)` / `count()`) |
| `Już zarejestrowano` w kroku 3 | Konto już było w rejestrze (np. po `make smoke`). Zarejestrować jako Carol: `--private-key $PK_C` |
| Zgubiony adres kontraktu | Wdrożyć jeszcze raz albo dodać `--json \| jq -r .deployedTo` |
| Brak czasu | Pierwszy do wycięcia: pokaz PollBoxa (wystarczy pokazać plik). Awarię zostaw, to najmocniejszy punkt |
