# Database Setup

## Prerequisites
- PostgreSQL 15+ installed and running locally
- `psql` command-line tool available

## Local Setup

1. Create the database:
   ```bash
   createdb familyapp
   ```

2. Set the connection URL:
   ```bash
   export DATABASE_URL=postgresql://your_user:your_password@localhost:5432/familyapp
   ```

3. Run migrations:
   ```bash
   ./run_migrations.sh
   ```

## Migrations
Migration files are in `migrations/` and are applied in alphabetical order. Each file is run via `psql`. Name new migrations with a sequential prefix (e.g., `002_create_users_table.sql`).
