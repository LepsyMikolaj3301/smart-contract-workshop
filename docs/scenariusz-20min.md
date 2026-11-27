# Scenariusz 15–20 min — własny kontrakt na własnej sieci Besu

> Dla prowadzącego. Tło i odpowiedzi na pytania: [notatki-prowadzacego.md](notatki-prowadzacego.md).

**Cel:** każdy wdraża z Tobą Guestbook z szablonu i próbuje napisać swój mały kontrakt. Wymianę przez rejestr i awarię walidatora pokazujesz na swoim PollBoxie, a sala powtarza to na swoim kontrakcie. Kto nie napisał swojego, robi to samo na Guestbooku.

**Zasada, która trzyma rozwidlenie w ryzach:** od kroku 2 wszyscy pracują na zmiennej `$MOJ`.
- **Ma swój kontrakt:** `export MOJ=<adres swojego kontraktu>`.
- **Nie ma:** `export MOJ=$GB`, czyli Guestbook z kroku 1.

Komendy są potem identyczne. Różnią się tylko nazwy funkcji.

---

## Przed warsztatem

**Uczestnicy, dzień wcześniej** (obrazy ważą ok. 1,8 GB: Besu 884 MB + Foundry 865 MB):
```bash
git clone <repo> && cd smart-contract-workshop
make up && docker compose --profile tools build     # ~5–10 min, z internetem
make down
```

**Ty:**
- `make reset && make up`: świeży łańcuch, bo Alicja może się zarejestrować w `Registry` tylko raz.
- `cp docs/demo/PollBox.sol mine/`: Twój przykład do kroków 2–4.
- Otwórz w edytorze [demo/Guestbook.sol](demo/Guestbook.sol): gotowe rozwiązanie TODO do wklejenia.
- Dashboard na projektorze, drugi terminal na hoście (do `make kill`).

---

## 0:00–3:00 · Teoria i start (plik `00-start.md`)

Pierwsze zdanie: **„Wpiszcie `make up`, potem `make check`, potem `make shell`.”**
Kiedy to się uruchamia, mówisz (dashboard na ekranie):

> „Na każdym laptopie działa teraz prawdziwa sieć Ethereum: 3 węzły Hyperledger Besu. Ten sam EVM co na mainnecie, więc Solidity i Foundry działają bez zmian. Różni się tylko konsensus.
>
> Smart kontrakt to program pod adresem w blockchainie. Wywołujecie go transakcją, a każdy węzeł wykonuje ten sam kod i dostaje ten sam wynik. `cast send` zmienia stan, `cast call` tylko czyta.
>
> Zamiast Proof of Stake mamy QBFT, czyli Proof of Authority. Walidatorzy są znani z góry, co 2 sekundy jeden z nich proponuje blok, a blok wchodzi, gdy podpiszą go 2 z 3. Gas jest liczony, ale kosztuje zero. Na koniec wyłączymy jednego walidatora.”

**Gotowy** jest ten, kto w `make check` widzi 3 numery bloków i „dashboard OK”, a w terminalu ma otwartą powłokę `workshop`. Na dole `00-start.md` jest ściąga z komendami.

---

## 3:00–7:00 · Guestbook razem (plik `01-guestbook.md`)

Uzupełniasz TODO 1–6 na projektorze, a oni piszą równolegle w swoim edytorze.
```bash
cp contracts/src/templates/Guestbook.template.sol mine/Guestbook.sol    # host
forge build                                                             # workshop
forge create src/mine/Guestbook.sol:Guestbook --rpc-url $RPC1 --private-key $PK --broadcast
export GB=0x...                                                         # adres z "Deployed to:"
cast send $GB "sign(string)" "Hello!" --value 0.1ether --rpc-url $RPC1 --private-key $PK
cast call $GB "count()(uint256)" --rpc-url $RPC3                        # → 1
```

**Puenta:** „`forge create` to zwykła transakcja, tylko bez adresata. Wysłaliście przez węzeł 1, a przeczytaliście z węzła 3.”

**Kto nie nadąża z TODO:** wdraża gotowy `src/Guestbook.sol:Guestbook` (reszta komendy bez zmian) i dalej idzie z resztą sali. Ważne, żeby **każdy** wyszedł z tego kroku z ustawionym `$GB`.

---

## 7:00–10:00 · Własny kontrakt (plik `02-wlasny-kontrakt.md`, piszą sami)

Mówisz: **„Macie 3 minuty na mały kontrakt: `owner`, jedna funkcja zapisu, jeden `view`. W pliku jest szkielet i 5 pomysłów. Kto nie zdąży, nic się nie dzieje: dalej jedzie na swoim Guestbooku.”**

Po 3 minutach, zanim pokażesz PollBox, mówisz głośno:

> „Teraz każdy ustawia zmienną `MOJ`.
> Kto ma swój kontrakt: `forge build`, `forge create …` i `export MOJ=<adres>`.
> Kto nie ma: `export MOJ=$GB`.
> Od teraz komendy są dla wszystkich takie same, różnią się tylko nazwy funkcji.”

```bash
# ma swój kontrakt
forge build
forge create src/mine/MojKontrakt.sol:MojKontrakt --rpc-url $RPC1 --private-key $PK --broadcast
export MOJ=0x...
# nie ma swojego / nie kompiluje się
export MOJ=$GB
# wszyscy
cast code $MOJ --rpc-url $RPC1 | head -c 20; echo     # musi być 0x6080…, a nie samo 0x
```

---

## 10:00–12:00 · Twój przykład: PollBox

Na projektorze otwierasz `mine/PollBox.sol` i mówisz 3 zdania: „owner dodaje opcje, każdy głosuje raz, a waga głosu to saldo ETH głosującego”.
```bash
forge build
forge create src/mine/PollBox.sol:PollBox --rpc-url $RPC1 --private-key $PK --broadcast --constructor-args "Pizza czy kebab?"
export MOJ=0x...
cast send $MOJ "addOption(string)" "Pizza" --rpc-url $RPC1 --private-key $PK
cast send $MOJ "addOption(string)" "Kebab" --rpc-url $RPC1 --private-key $PK
cast interface out/PollBox.sol/PollBox.json
```

**Kluczowy moment:** na wyniku `cast interface` pokazujesz, jak każdy znajdzie swoje dwie funkcje:
- **funkcja bez `view`** = zapis, wysyłana przez `cast send`, np. `"vote(uint256)" 0`;
- **funkcja z `view`** = odczyt przez `cast call`, z typem wyniku w drugim nawiasie, np. `"tally(uint256)(uint256)" 0`.

Wyświetl tę tabelę i zostaw ją na ekranie do końca:

| | funkcja zapisu (`cast send`) | funkcja odczytu (`cast call`) |
|---|---|---|
| **swój kontrakt** | z `cast interface out/<Plik>.sol/<Kontrakt>.json`, np. `"like()"` | np. `"likes()(uint256)"` |
| **Guestbook** (nie ma swojego) | `"sign(string)" "Hej od Boba"` | `"count()(uint256)"` |
| **PollBox** (Ty) | `"vote(uint256)" 0` | `"tally(uint256)(uint256)" 0` |

---

## 12:00–15:00 · Wymiana przez rejestr (plik `03-wymiana.md`)

Pokazujesz na PollBoxie, a oni od razu powtarzają ze swoimi funkcjami z tabeli.
```bash
# Alice ogłasza kontrakt w rejestrze (węzeł 1): komenda identyczna dla wszystkich
cast send $REGISTRY "register(string,address)" "Alice" $MOJ --rpc-url $RPC1 --private-key $PK

# Bob znajduje adres w rejestrze (węzeł 2): identyczna dla wszystkich
export ADR=$(cast call $REGISTRY "getParticipant(uint256)(string,address,address)" 0 --rpc-url $RPC2 | tail -1)

# Bob wywołuje funkcję zapisu przez węzeł 2
cast send $ADR "vote(uint256)" 0 --rpc-url $RPC2 --private-key $PK_B                    # Ty (PollBox)
cast send $ADR "sign(string)" "Hej od Boba" --rpc-url $RPC2 --private-key $PK_B         # Guestbook
cast send $ADR "<swoja funkcja zapisu>" --rpc-url $RPC2 --private-key $PK_B             # swój kontrakt

# odczyt z węzła 3
cast call $ADR "tally(uint256)(uint256)" 0 --rpc-url $RPC3      # Ty → ~1e20 (waga = saldo Boba)
cast call $ADR "count()(uint256)" --rpc-url $RPC3               # Guestbook → 2
cast call $ADR "<swoja funkcja odczytu>" --rpc-url $RPC3        # swój kontrakt
```

Na koniec pokazujesz jeszcze, że Bob nie może tego, co tylko owner:
```bash
cast send $ADR "addOption(string)" "Sushi" --rpc-url $RPC2 --private-key $PK_B   # → Tylko owner
```
Na Guestbooku odpowiednik to `"withdraw()"` jako Bob, który kończy się błędem `Nie jesteś właścicielem`.

**Puenta:** „Bob nie znał adresu. Znalazł go w rejestrze, wysłał transakcję przez węzeł 2, a wynik widać na węźle 3. Nie ma centralnego serwera.”
**Pytanie do sali przy PollBoxie:** „`tally` to ~100 ETH w wei, bo głos waży tyle, ile głosujący ma ETH. Czy to uczciwe głosowanie?”

---

## 15:00–18:00 · Awaria jednego walidatora (plik `04-awaria.md`)

Pokazujesz u siebie, a oni robią to samo równolegle: w drugim terminalu `make`, w powłoce `workshop` komendy `cast`.
```bash
make kill NODE=validator-3                                     # host; dashboard: węzeł 3 czerwony
cast block-number --rpc-url $RPC3                              # dns error = węzeł leży

# transakcja przez węzeł 1 (przechodzi, czasem po ~5–7 s)
cast send $ADR "vote(uint256)" 1 --rpc-url $RPC1 --private-key $PK_C                # Ty: głosuje Carol, bo Bob już głosował
cast send $ADR "sign(string)" "przy awarii" --rpc-url $RPC1 --private-key $PK_B     # Guestbook
cast send $ADR "<swoja funkcja zapisu>" --rpc-url $RPC1 --private-key $PK_B         # swój kontrakt

cast call $ADR "winner()(uint256)" --rpc-url $RPC2             # Ty; odpowiednik u nich: swoja funkcja odczytu na $RPC2

make revive NODE=validator-3                                   # host
cast call $ADR "tally(uint256)(uint256)" 1 --rpc-url $RPC3     # po kilku sekundach węzeł 3 zna nową transakcję
```

**Co mówisz:**
- Przy kill: „2 z 3 to nadal kworum. Bloki są wolniejsze, bo martwy węzeł co trzecią kolejkę miał proponować blok i sieć czeka 4 s na timeout.”
- Po revive: „węzeł 3 sam dogonił resztę, nic nie zginęło”.
- `winner()` zwraca **0 (Pizza)**, chociaż każda opcja ma po jednym głosie. Bob ma o kilka wei więcej niż Carol, a głos waży tyle, ile saldo. To dobry moment, żeby pokazać, że kontrakt robi dokładnie to, co napisano, a nie to, co mieliśmy na myśli.
- Jeśli ktoś zapyta o dwie awarie: „sieć staje, bo woli stanąć, niż zatwierdzić coś bez zgody większości”.

---

## 18:00–20:00 · Podsumowanie

> **„Prywatny blockchain ma sens, gdy walidatorami są różne organizacje, które sobie nie ufają. Jeśli wszystkie kontroluje jedna firma, to jest to wolna baza danych.”**

---

## Co jeśli…

| Sytuacja | Reakcja |
|---|---|
| **Ktoś nie napisał swojego kontraktu** | `export MOJ=$GB` i dalej funkcje z wiersza „Guestbook”: `sign(string)` / `count()(uint256)` |
| **Swój kontrakt się nie kompiluje** | Nie poprawiasz go na sali. `export MOJ=$GB`, a poprawia po warsztacie |
| **Nie zdążył nawet z Guestbookiem** | `forge create src/Guestbook.sol:Guestbook …`, potem `export GB=…` i `export MOJ=$GB` |
| `Error: parser error` | Pusta zmienna, zwykle po `exit` z powłoki. Ponownie `export GB=…` / `MOJ=…` |
| `execution reverted, data: "0x"` | Zła sygnatura funkcji. Pokaż `cast interface` i przypomnij, że w sygnaturze są same typy, bez spacji |
| `cast send` przechodzi, a odczyt się nie zmienia | Zły adres. Sprawdzić `cast code $ADR` |
| `Już zarejestrowano` | To konto już jest w rejestrze. Pominąć rejestrację i iść do `getParticipant`, albo zarejestrować jako Carol (`--private-key $PK_C`) |
| `Permission denied` przy `cp` do `mine/` | `sudo chown -R $USER mine` |
| Ktoś nie pobrał obrazów | Siada z sąsiadem |
| Brak czasu | Skracasz krok 2 do 1 minuty, a wszyscy jadą na Guestbooku. Awarię zostaw, to najmocniejszy punkt |
