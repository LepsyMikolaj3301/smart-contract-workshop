# Zad. 3 — Wymiana podpisów i ETH

**Cel:** podpisać cudzą księgę przez *jeden* węzeł i zobaczyć wpis na *innym*.

Bob podpisuje księgę Alicji z napiwkiem, wysyłając przez węzeł 2:
```bash
cast send $GB "sign(string)" "Pozdrowienia od Boba" --value 0.05ether --rpc-url $RPC2 --private-key $PK_B
```
Odczytaj wynik przez węzeł 3:
```bash
cast call $GB "count()(uint256)" --rpc-url $RPC3
cast call $GB "getEntry(uint256)(address,string,uint256,uint256)" 1 --rpc-url $RPC3
```
Właściciel wypłaca napiwki, ktoś inny nie może (spróbuj!):
```bash
cast send $GB "withdraw()" --rpc-url $RPC --private-key $PK_B   # Not owner
cast send $GB "withdraw()" --rpc-url $RPC --private-key $PK
```

**Sprawdź:** wpis widać na wszystkich węzłach; `withdraw()` od nie-właściciela kończy się błędem `Not owner`.
