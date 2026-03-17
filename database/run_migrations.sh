#!/bin/bash
set -e

if [ -z "$DATABASE_URL" ]; then
  echo "Error: DATABASE_URL environment variable is not set."
  echo "Usage: DATABASE_URL=postgresql://user:pass@localhost:5432/familyapp ./run_migrations.sh"
  exit 1
fi

MIGRATIONS_DIR="$(dirname "$0")/migrations"

echo "Running migrations from $MIGRATIONS_DIR..."

for migration in "$MIGRATIONS_DIR"/*.sql; do
  if [ -f "$migration" ]; then
    echo "Applying: $(basename "$migration")"
    psql "$DATABASE_URL" -f "$migration"
    echo "Done: $(basename "$migration")"
  fi
done

echo "All migrations applied successfully."
