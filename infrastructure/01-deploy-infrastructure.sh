#!/bin/bash
set -e

echo "=== Phase 1: Deploying Foundation Infrastructure ==="

echo "Deploying S3 Buckets..."
aws cloudformation deploy \
  --template-file s3-buckets.yaml \
  --stack-name tickit-s3-buckets \
  --capabilities CAPABILITY_IAM

echo "Deploying Redshift Serverless..."
ADMIN_PASSWORD="TempPass123!"
aws cloudformation deploy \
  --template-file redshift-serverless.yaml \
  --stack-name tickit-redshift \
  --parameter-overrides AdminPassword=$ADMIN_PASSWORD \
  --capabilities CAPABILITY_IAM CAPABILITY_NAMED_IAM

echo "✅ Phase 1 Complete: Foundation Infrastructure Deployed"