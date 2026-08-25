#!/bin/bash
set -e

echo "🔥 Starting TICKIT ETL Pipeline Teardown"
echo "========================================"

# Check AWS CLI configuration
if ! aws sts get-caller-identity &>/dev/null; then
    echo "❌ AWS CLI not configured or credentials invalid"
    exit 1
fi

echo "WARNING: This will delete all resources and data!"

# Function to check if stack exists
check_stack() {
    aws cloudformation describe-stacks --stack-name "$1" &>/dev/null
}

# Function to delete stack with error handling
delete_stack() {
    local stack_name="$1"
    echo "Checking $stack_name..."
    if check_stack "$stack_name"; then
        echo "Deleting $stack_name..."
        aws cloudformation delete-stack --stack-name "$stack_name"
        echo "✓ Delete initiated for $stack_name"
    else
        echo "⚠️  Stack $stack_name not found, skipping"
    fi
}

echo "Deleting CloudFormation stacks..."

delete_stack "tickit-step-functions"
delete_stack "tickit-s3-trigger"
delete_stack "tickit-glue"
delete_stack "tickit-lambda"

echo "Handling S3 bucket..."
if check_stack "tickit-s3-buckets"; then
    BUCKET=$(aws cloudformation describe-stacks \
      --stack-name tickit-s3-buckets \
      --query 'Stacks[0].Outputs[?OutputKey==`BucketName`].OutputValue' \
      --output text 2>/dev/null || echo "")
    
    if [ ! -z "$BUCKET" ] && [ "$BUCKET" != "None" ]; then
        echo "Emptying bucket: $BUCKET"
        # Delete all object versions and delete markers
        aws s3api delete-objects --bucket "$BUCKET" --delete "$(aws s3api list-object-versions --bucket "$BUCKET" --query '{Objects: Versions[].{Key: Key, VersionId: VersionId}}' --output json)" 2>/dev/null || true
        aws s3api delete-objects --bucket "$BUCKET" --delete "$(aws s3api list-object-versions --bucket "$BUCKET" --query '{Objects: DeleteMarkers[].{Key: Key, VersionId: VersionId}}' --output json)" 2>/dev/null || true
        # Remove remaining objects
        aws s3 rm s3://$BUCKET --recursive || echo "⚠️  Failed to empty bucket"
    fi
    
    echo "Deleting S3 stack..."
    aws cloudformation delete-stack --stack-name tickit-s3-buckets
else
    echo "⚠️  S3 stack not found, skipping"
fi

# Function to wait for stack deletion
wait_for_deletion() {
    local stack_name="$1"
    if check_stack "$stack_name"; then
        echo "Waiting for $stack_name deletion..."
        aws cloudformation wait stack-delete-complete --stack-name "$stack_name" || {
            echo "❌ Failed to wait for $stack_name deletion"
            return 1
        }
        echo "✓ $stack_name deleted successfully"
    fi
}

echo "Waiting for stack deletions to complete..."
wait_for_deletion "tickit-step-functions"
wait_for_deletion "tickit-s3-trigger"
wait_for_deletion "tickit-glue"
wait_for_deletion "tickit-lambda"
wait_for_deletion "tickit-s3-buckets"

echo "Deleting Redshift (last due to dependencies)..."
delete_stack "tickit-redshift"
wait_for_deletion "tickit-redshift"

echo "✅ Teardown Complete: All resources deleted"