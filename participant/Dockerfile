# Budowanie z korzenia repo (robi to docker compose):  docker build -f participant/Dockerfile -t workshop-participant .
FROM ghcr.io/foundry-rs/foundry:latest
USER root
RUN apt-get update && apt-get install -y --no-install-recommends jq curl nano && rm -rf /var/lib/apt/lists/*
USER foundry
WORKDIR /workshop
COPY --chown=foundry:foundry contracts/ /workshop/contracts/
COPY --chown=foundry:foundry participant/exercises/ /workshop/exercises/
COPY --chown=foundry:foundry participant/entrypoint.sh /workshop/entrypoint.sh
# kompilacja przy budowaniu: pobiera i cache'uje solc, więc na warsztacie nie trzeba internetu
RUN cd contracts && forge build
WORKDIR /workshop/contracts
ENTRYPOINT ["/workshop/entrypoint.sh"]
