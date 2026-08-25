#!/bin/bash
set -e

echo "=== Phase 4: Deploying Orchestration ==="

NOTIFICATION_EMAIL=${1:-"admin@example.com"}
echo "Using notification email: $NOTIFICATION_EMAIL"

echo "Deploying Step Functions..."
aws cloudformation deploy \
  --template-file step-functions.yaml \
  --stack-name tickit-step-functions \
  --parameter-overrides NotificationEmail=$NOTIFICATION_EMAIL \
  --capabilities CAPABILITY_IAM CAPABILITY_NAMED_IAM

echo "Deploying S3 Event Trigger..."
aws cloudformation deploy \
  --template-file s3-event-trigger-simple.yaml \
  --stack-name tickit-s3-trigger \
  --capabilities CAPABILITY_IAM CAPABILITY_NAMED_IAM

echo "Configuring S3 bucket notification..."
BUCKET="ent-dw-ticket-sales-$(aws sts get-caller-identity --query Account --output text)"
LAMBDA_ARN=$(aws cloudformation describe-stacks --stack-name tickit-s3-trigger --query 'Stacks[0].Outputs[?OutputKey==`TriggerLambdaArn`].OutputValue' --output text)

# Create S3 notification configuration JSON file
cat > /tmp/s3-notification-config.json << EOF
{
  "LambdaFunctionConfigurations": [
    {
      "Id": "tickit-done-trigger",
      "LambdaFunctionArn": "$LAMBDA_ARN",
      "Events": ["s3:ObjectCreated:*"],
      "Filter": {
        "Key": {
          "FilterRules": [
            {"Name": "prefix", "Value": "bronze/"},
            {"Name": "suffix", "Value": "tickit.done"}
          ]
        }
      }
    }
  ]
}
EOF

# Configure S3 bucket notification using the JSON file
aws s3api put-bucket-notification-configuration \
  --bucket $BUCKET \
  --notification-configuration file:///tmp/s3-notification-config.json

echo "✅ Phase 4 Complete: Orchestration Deployed"
echo "S3 Event Trigger: Upload 'tickit.done' to bronze/ folder to start pipeline"