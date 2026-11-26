.PHONY: up shell down kill revive test reset smoke
up:     ; docker compose up -d --build        # sieć (3 walidatory) + dashboard na http://localhost:3000
shell:  ; docker compose run --rm workshop    # powłoka z Foundry, kontami i adresami kontraktów
down:   ; docker compose down                 # stop (stan łańcucha zostaje)
reset:  ; docker compose down -v              # stop + skasowanie łańcucha
kill:   ; docker stop $(NODE)                 # make kill NODE=validator-3
revive: ; docker start $(NODE)
test:   ; docker compose run --rm --entrypoint forge workshop test -vv
smoke:  ; bash scripts/smoke-test.sh
