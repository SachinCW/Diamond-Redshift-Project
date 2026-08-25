#!/bin/bash
set -e

echo "=== Phase 2: Deploying Database DDL (Tables Only — No Stored Procedures) ==="
echo "Students will create stored procedures manually in Redshift Query Editor."

echo "Setting up database schemas, tables, and date dimension..."
aws redshift-data execute-statement \
  --workgroup-name ent-dw-1 \
  --database dev \
  --sql file://sql/tickit_ddl_only.sql

echo "✅ Phase 2 Complete: Database DDL Deployed (schemas, tables, date dimension, IAM grants)"
echo "Next: Students create stored procedures via Redshift Query Editor v2"
