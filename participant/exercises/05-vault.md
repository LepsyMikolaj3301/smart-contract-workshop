# Zad. 5 — Sejf: multisig + timelock

**Cel:** wypłata wymaga zgody M z N właścicieli i odczekania opóźnienia.

Właściciele: Alice i Bob, 2 zatwierdzenia, opóźnienie 60 s; wypłata trafia do Carol:

```bash
forge create src/Vault.sol:Vault --rpc-url $RPC --private-key $PK --broadcast \
  --constructor-args "[$ADDR,$ADDR_B]" 2 60
export VAULT=0x...
cast send $VAULT --value 5ether --rpc-url $RPC --private-key $PK                                   # depozyt
cast send $VAULT "requestWithdraw(address,uint256)" $ADDR_C 1ether --rpc-url $RPC --private-key $PK
cast send $VAULT "approve(uint256)" 0 --rpc-url $RPC --private-key $PK                             # Alice
cast send $VAULT "execute(uint256)" 0 --rpc-url $RPC --private-key $PK                             # → Not enough approvals
cast send $VAULT "approve(uint256)" 0 --rpc-url $RPC2 --private-key $PK_B                          # Bob (inny węzeł)
cast send $VAULT "execute(uint256)" 0 --rpc-url $RPC --private-key $PK                             # → Too early
sleep 60
cast send $VAULT "execute(uint256)" 0 --rpc-url $RPC --private-key $PK                             # działa
cast balance $ADDR_C --rpc-url $RPC3 --ether
```

**Sprawdź:** `execute` bez drugiego zatwierdzenia → `Not enough approvals`; przed upływem 60 s → `Too early`; po obu warunkach — Carol dostaje 1 ETH.
