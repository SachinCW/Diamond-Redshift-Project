# GitHub Actions Deployment Guide

## Setup Requirements

### 1. AWS Credentials
Add these secrets to your GitHub repository:
- `AWS_ACCESS_KEY_ID`
- `AWS_SECRET_ACCESS_KEY`

**Steps:**
1. Go to GitHub repo → Settings → Secrets and variables → Actions
2. Click "New repository secret"
3. Add both AWS credentials

### 2. IAM Permissions
Your AWS user/role needs these permissions:
- CloudFormation (full access)
- S3 (full access)
- Lambda (full access)
- Glue (full access)
- Redshift (full access)
- Step Functions (full access)
- IAM (create/manage roles)

## Workflows

### Deploy Infrastructure
**File:** `deploy-infrastructure.yml`

**Trigger:** Manual (workflow_dispatch)

**Options:**
- **notification_email**: Email for ETL notifications
- **deploy_phase**: Choose what to deploy
  - `all` - Complete deployment
  - `infrastructure` - S3 buckets only
  - `database` - Redshift setup
  - `processing` - Lambda/Glue jobs
  - `orchestration` - Step Functions

**Usage:**
1. Go to Actions tab in GitHub
2. Select "Deploy TICKIT ETL Infrastructure"
3. Click "Run workflow"
4. Fill in parameters and run

### Teardown Infrastructure
**File:** `teardown-infrastructure.yml`

**Trigger:** Manual (workflow_dispatch)

**Safety:** Requires typing "DESTROY" to confirm

**Usage:**
1. Go to Actions tab in GitHub
2. Select "Teardown TICKIT ETL Infrastructure"
3. Click "Run workflow"
4. Type "DESTROY" in confirmation field
5. Run workflow

## Deployment Order

For manual phase deployment:
1. **infrastructure** - Creates S3 buckets
2. **database** - Sets up Redshift
3. **processing** - Deploys Lambda/Glue jobs
4. **orchestration** - Creates Step Functions + S3 triggers

## Post-Deployment

After successful deployment:
1. Upload `tickit.done` to `s3://ent-dw-ticket-sales-{account}/bronze/`
2. This triggers the ETL pipeline automatically
3. Monitor execution in Step Functions console

## Cost Management

- Use teardown workflow when done testing
- Redshift Serverless charges by usage
- Lambda/Glue charge per execution
- S3 charges for storage