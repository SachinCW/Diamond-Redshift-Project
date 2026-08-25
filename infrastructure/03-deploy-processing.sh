#!/bin/bash
set -e

echo "=== Phase 2: Deploying Processing Components ==="

echo "Deploying Lambda Functions..."
aws cloudformation deploy \
  --template-file lambda-functions.yaml \
  --stack-name tickit-lambda \
  --capabilities CAPABILITY_IAM CAPABILITY_NAMED_IAM

echo "Deploying Glue Jobs..."
aws cloudformation deploy \
  --template-file glue-jobs.yaml \
  --stack-name tickit-glue \
  --capabilities CAPABILITY_IAM CAPABILITY_NAMED_IAM

echo "Uploading Glue scripts to S3..."
BUCKET=$(aws cloudformation describe-stacks \
  --stack-name tickit-s3-buckets \
  --query 'Stacks[0].Outputs[?OutputKey==`BucketName`].OutputValue' \
  --output text)

aws s3 cp glue-scripts/ s3://$BUCKET/scripts/ --recursive
aws s3 cp lambda/ s3://$BUCKET/scripts/lambda/ --recursive

echo "✅ Phase 2 Complete: Processing Components Deployed"