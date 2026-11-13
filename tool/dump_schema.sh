#!/usr/bin/env bash
# Run this whenever lib/data/db/tables.dart changes and schemaVersion is raised
# (CLAUDE.md: every schema change needs a migration and a migration test).
# Order: 1) dart run build_runner build   2) this script.
#
# It writes the current schema to drift_schemas/drift_schema_v<N>.json and
# regenerates the helper code that the migration test uses
# (test/generated_migrations/). Commit both.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
dart run drift_dev schema dump lib/data/db/app_database.dart drift_schemas/
dart run drift_dev schema generate drift_schemas/ test/generated_migrations/
