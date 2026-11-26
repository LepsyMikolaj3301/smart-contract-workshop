# Bonus — Własny token i atomowa wymiana

**Cel:** stworzyć dwa tokeny ERC-20 i wymienić je bez pośrednika (kontrakt `SimpleSwap`, adres w `$SWAP`). Alice i Bob grają obie strony.

## Krok 1: Tokeny
**Ścieżka A:** `cp src/templates/MyToken.template.sol src/mine/MyToken.sol` i uzupełnij TODO (mint `initialSupply * 10 ** decimals` dla `msg.sender`).
**Ścieżka B:** napisz `src/mine/MyToken.sol` od zera, dziedzicząc po `../lib/ERC20.sol` (`_mint` jest wbudowany).
Bez pisania? Użyj referencyjnego `src/token/WorkshopToken.sol:WorkshopToken`.

```bash
forge create src/mine/MyToken.sol:MyToken --rpc-url $RPC --private-key $PK --broadcast --constructor-args "AliceToken" "ATK" 1000
export ATK=0x...
forge create src/mine/MyToken.sol:MyToken --rpc-url $RPC --private-key $PK_B --broadcast --constructor-args "BobCoin" "BOB" 500
export BTK=0x...
cast call $ATK "balanceOf(address)(uint256)" $ME --rpc-url $RPC
```

## Krok 2: Wymiana (Alice oferuje 100 ATK za 50 BOB)
Alice:
```bash
cast send $ATK "approve(address,uint256)" $SWAP 100ether --rpc-url $RPC --private-key $PK
cast send $SWAP "createOffer(address,uint256,address,uint256)" $ATK 100ether $BTK 50ether --rpc-url $RPC --private-key $PK
cast call $SWAP "offerCount()(uint256)" --rpc-url $RPC      # id oferty = count - 1
```
Bob:
```bash
cast send $SWAP "fillOffer(uint256)" <id> --rpc-url $RPC2 --private-key $PK_B     # bez approve → cofnięte
cast send $BTK "approve(address,uint256)" $SWAP 50ether --rpc-url $RPC2 --private-key $PK_B
cast send $SWAP "fillOffer(uint256)" <id> --rpc-url $RPC2 --private-key $PK_B
```
**Sprawdź:** `balanceOf` — Alice ma 50 BOB, Bob ma 100 ATK. `fillOffer` bez `approve` cofa całą transakcję (atomowość). Oferta nie wypełniona? `cancelOffer(id)` zwraca tokeny.
