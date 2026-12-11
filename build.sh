#!/bin/sh
set -eu

project_dir=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)

exec psql -X --set=ON_ERROR_STOP=1 --single-transaction "$@" \
    --file="$project_dir/sql/01_schema.sql" \
    --file="$project_dir/sql/04_views.sql" \
    --file="$project_dir/sql/06_seed.sql"
