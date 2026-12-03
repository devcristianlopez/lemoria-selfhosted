.PHONY: install up down logs ps backup restore update clean

install:
	./install.sh

up:
	docker compose --profile mcp up -d

down:
	docker compose --profile mcp down

logs:
	docker compose logs -f api worker web

ps:
	docker compose ps

backup:
	./scripts/backup.sh

restore:
	@test -n "$(FILE)" || (echo "usage: make restore FILE=backups/lemoria-....dump" && exit 1)
	./scripts/restore.sh "$(FILE)"

update:
	./scripts/update.sh

clean:
	docker compose --profile mcp down
	@echo "Containers removed. Data volume lemoria_selfhosted_pgdata was kept."
