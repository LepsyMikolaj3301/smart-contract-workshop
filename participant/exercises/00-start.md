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
