# Zad. 0 — Jedna sieć, trzy kopie

**Cel:** sprawdzić, że nie ma jednego serwera — każdy z 3 walidatorów ma pełną kopię stanu. Cała sieć działa na Twoim laptopie.

Jesteś w powłoce `docker compose run --rm workshop` — zmienne `$RPC1 $RPC2 $RPC3`, `$PK`, `$ME` są już ustawione.

```bash
cast block-number --rpc-url $RPC1
cast block-number --rpc-url $RPC3
cast balance $ME --rpc-url $RPC1 --ether
cast balance $ME --rpc-url $RPC2 --ether
cast chain-id --rpc-url $RPC1
```

**Sprawdź:** numery bloków różnią się najwyżej o 1, saldo jest identyczne, chain id = 1337.
Otwórz dashboard (http://localhost:3000) — co ~2 s powstaje nowy blok.

> Wniosek: każdy węzeł ma pełną kopię danych, a walidatorzy uzgadniają każdy blok (konsensus QBFT).
