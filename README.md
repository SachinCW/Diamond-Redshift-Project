# TICKIT ETL Pipeline - AWS Data Engineering Project

Complete ETL pipeline using AWS services with automated CI/CD deployment via GitHub Actions.

## Architecture
- **S3**: Data lake (bronze/silver/gold layers)
- **AWS Glue**: ETL processing
- **AWS Lambda**: Event-driven processing
- **Amazon Redshift Serverless**: Data warehouse
- **Step Functions**: Orchestration
- **GitHub Actions**: CI/CD deployment

## Setup Instructions

### 1. Create GitHub Repository
1. Create new repository on GitHub
2. Initialize with this code
3. Create `development` and `master` branches

### 2. Clone Repository Locally
```bash
git clone <your-repo-url>
cd <repo-name>
git checkout -b development
git push origin development
```

### 3. Configure AWS Secrets in GitHub
1. Go to repository **Settings** → **Secrets and variables** → **Actions**
2. Add repository secrets:
   - `AWS_ACCESS_KEY_ID`: Your AWS access key
   - `AWS_SECRET_ACCESS_KEY`: Your AWS secret key

### 4. Development Workflow

#### Create Feature Branch
```bash
git checkout development
git checkout -b feature/your-feature-name
# Make changes
git add .
git commit -m "Your changes"
git push origin feature/your-feature-name
```

#### Deploy to Development
1. Create PR: `feature/your-feature-name` → `development`
2. Merge PR → Triggers development deployment
3. Test in development environment

#### Deploy to Production
1. Create PR: `development` → `master`
2. Merge PR → Triggers production deployment

### 5. Manual Deployment
Go to **Actions** tab → **Deploy TICKIT ETL Infrastructure** → **Run workflow**

## Deployment Phases
- **Infrastructure**: S3 buckets, IAM roles
- **Database**: Redshift setup
- **Processing**: Glue jobs, Lambda functions
- **Orchestration**: Step Functions

## Triggering ETL Pipeline
1. Upload `tickit.done` file to S3 bronze folder
2. Step Function automatically executes
3. Monitor progress in AWS Console

## File Structure
```
├── .github/workflows/          # CI/CD workflows
├── infrastructure/
│   ├── glue-scripts/          # ETL scripts
│   ├── lambda/                # Lambda functions
│   ├── sql/                   # Database schemas
│   ├── *.yaml                 # CloudFormation templates
│   └── *.sh                   # Deployment scripts
```

## Environment Variables
- `AWS_REGION`: us-east-1 (default)
- `ENVIRONMENT`: development/production