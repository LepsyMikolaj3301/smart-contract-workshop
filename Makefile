.PHONY: up check shell down kill revive test reset smoke
up:     ; docker compose up -d --build        # sieć (3 walidatory) + dashboard na http://localhost:3000
# mine/ musi istnieć przed każdym `docker compose run workshop` — inaczej Docker tworzy go jako root i nie da się do niego pisać
mine:   ; mkdir -p mine
check: mine  # krok 0: forge w kontenerze, numer bloku na każdym z 3 węzłów, dashboard
	docker compose run --rm -T workshop bash -c 'forge --version | head -1; for r in $$RPC1 $$RPC2 $$RPC3; do echo "$$r → blok $$(cast block-number --rpc-url $$r)"; done'
	@curl -sf -o /dev/null http://localhost:3000 && echo "dashboard OK (http://localhost:3000)" || echo "dashboard NIE odpowiada"
shell: mine  ; docker compose run --rm workshop    # powłoka z Foundry, kontami i adresem Registry
down:   ; docker compose down                 # stop (stan łańcucha zostaje)
reset:  ; docker compose down -v              # stop + skasowanie łańcucha
kill:   ; docker stop $(NODE)                 # make kill NODE=validator-3
revive: ; docker start $(NODE)
test: mine   ; docker compose run --rm --entrypoint forge workshop test -vv
smoke:  ; bash scripts/smoke-test.sh
