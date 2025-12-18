#!/bin/bash

# Deploy Source Bucket (One-time setup for bucket owner)
# Creates ent-dw-ticket-sales-source-data-030798167757 with requester pays and cross-account access

set -e

echo "🚀 Creating TICKIT source bucket with requester pays..."

# Deploy the complete source bucket setup
aws cloudformation deploy \
  --template-file source-bucket-complete.yaml \
  --stack-name tickit-source-bucket \
  --no-fail-on-empty-changeset

echo "✅ Source bucket created successfully!"
echo "📋 Upload your CSV files to: ent-dw-ticket-sales-source-data-030798167757"
echo "📋 Users can now deploy their own buckets and copy data using:"
echo "   aws cloudformation deploy --template-file s3-buckets.yaml --stack-name tickit-data-bucket --capabilities CAPABILITY_IAM"