#!/bin/bash
set -e

echo "=== Phase 2: Deploying Database Infrastructure ==="

echo "Deploying Redshift Serverless..."
ADMIN_PASSWORD="TempPass123!"
aws cloudformation deploy \
  --template-file redshift-serverless.yaml \
  --stack-name tickit-redshift \
  --parameter-overrides AdminPassword=$ADMIN_PASSWORD \
  --capabilities CAPABILITY_IAM CAPABILITY_NAMED_IAM

echo "Setting up database schemas, tables, and procedures..."
aws redshift-data execute-statement \
  --workgroup-name ent-dw-1 \
  --database dev \
  --sql file://sql/tickit_star_schema_complete.sql

echo "✅ Phase 2 Complete: Database Setup Deployed"