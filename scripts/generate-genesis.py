#!/usr/bin/env python3
"""Buduje network/genesis.json (QBFT) oraz .env z enode'ami walidatorów dla docker compose."""
import json, glob, os, re

root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
keys = os.path.join(root, "network", "keys")
read = lambda p: open(p).read().strip()

def rlp_bytes(b: bytes) -> bytes:
    if len(b) == 1 and b[0] < 0x80: return b
    return rlp_len(len(b), 0x80) + b

def rlp_list(items: list) -> bytes:
    payload = b"".join(items)
    return rlp_len(len(payload), 0xC0) + payload

def rlp_len(n: int, offset: int) -> bytes:
    if n < 56: return bytes([offset + n])
    nb = n.to_bytes((n.bit_length() + 7) // 8, "big")
    return bytes([offset + 55 + len(nb)]) + nb

validators = sorted(glob.glob(os.path.join(keys, "validator-*.address")))
addrs = [read(p) for p in validators]
# QBFT extraData = RLP([vanity(32B), [validators], vote=[], round=0, seals=[]])
extra = rlp_list([
    rlp_bytes(b"\x00" * 32),
    rlp_list([rlp_bytes(bytes.fromhex(a[2:])) for a in addrs]),
    rlp_list([]),
    rlp_bytes(b""),
    rlp_list([]),
])

BIG = hex(10**9 * 10**18)       # 1 mld ETH dla deployera/walidatorów
HUNDRED = hex(100 * 10**18)     # 100 ETH dla uczestnika
alloc = {read(os.path.join(keys, "deployer.address"))[2:]: {"balance": BIG}}
for p in glob.glob(os.path.join(keys, "participants", "*.address")):
    alloc[read(p)[2:]] = {"balance": HUNDRED}

genesis = {
    "config": {
        "chainId": 1337, "berlinBlock": 0, "londonBlock": 0, "shanghaiTime": 0,
        "zeroBaseFee": True,
        "qbft": {"blockperiodseconds": 2, "epochlength": 30000, "requesttimeoutseconds": 4},
    },
    "nonce": "0x0", "timestamp": "0x0", "gasLimit": "0x2faf080", "difficulty": "0x1",
    "mixHash": "0x63746963616c2062797a616e74696e65206661756c7420746f6c6572616e6365",
    "coinbase": "0x0000000000000000000000000000000000000000",
    "alloc": alloc, "extraData": "0x" + extra.hex(),
}
json.dump(genesis, open(os.path.join(root, "network", "genesis.json"), "w"), indent=2)

with open(os.path.join(root, ".env"), "w") as f:
    for i in range(1, len(addrs) + 1):
        f.write(f"VALIDATOR_{i}_ENODE=enode://{read(os.path.join(keys, f'validator-{i}.pub'))}@172.25.0.1{i}:30303\n")
# konta dla kontenera uczestnika (Alice/Bob/Carol = participant-01..03; wszystko to klucze testowe)
names = ["", "_B", "_C"]
parts = sorted(glob.glob(os.path.join(keys, "participants", "*.address")))
with open(os.path.join(root, "network", "accounts.env"), "w") as f:
    f.write(f"DEPLOYER_PK={read(os.path.join(keys, 'deployer.key'))}\n")
    for sfx, p in zip(names, parts):
        f.write(f"PK{sfx}={read(p[:-8] + '.key')}\nADDR{sfx}={read(p)}\n")
print(f"genesis.json: {len(addrs)} walidatorów, {len(alloc)} kont w alloc")
