#!/usr/bin/env bash
# Writes the current database schema to drift_schemas/drift_schema_v<N>.json.
# Run it whenever lib/data/db/tables.dart changes and schemaVersion is raised
# (CLAUDE.md: every schema change needs a migration and a migration test).
# Then run: dart run build_runner build
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
dart run drift_dev schema dump lib/data/db/app_database.dart drift_schemas/
