.PHONY: restart migrations clean-docker

clean-docker:
	@echo "Deep cleaning Docker (including ALL unused images)..."
	@echo "Stopping and removing ALL containers..."
	@# Force stop and remove all containers if any exist
	@if [ -n "$$(docker ps -aq)" ]; then docker stop $$(docker ps -aq) && docker rm $$(docker ps -aq); fi
	@# Run reset.sh to remove project containers and bind mounts (just in case)
	@cd docker && echo "y" | ./reset.sh
	@echo "Pruning unused volumes..."
	@docker volume prune -f
	@echo "Pruning ALL unused system data..."
	@docker system prune -af

restart:
	@echo "Restarting Supabase..."
	@# Run reset.sh non-interactively by piping 'y'
	@cd docker && echo "y" | ./reset.sh
	@echo "Starting services..."
	@# Explicitly load .env file to avoid "variable not set" errors
	@cd docker && docker compose --env-file .env -f docker-compose.yml -f ./dev/docker-compose.dev.yml up -d
	@echo "Waiting for database to be ready..."
	@until docker exec supabase-db pg_isready -U postgres; do sleep 1; done
	@$(MAKE) migrations

migrations:
	@echo "Running migrations..."
	@if [ -d "supabase/migrations" ]; then \
		for file in supabase/migrations/*.sql; do \
			if [ -f "$$file" ]; then \
				echo "Applying $$file..."; \
				docker exec -i supabase-db psql -U postgres -d postgres < "$$file"; \
			fi \
		done \
	else \
		echo "No migrations directory found at supabase/migrations"; \
	fi