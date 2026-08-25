#!/bin/bash
set -e

echo "🚀 Starting TICKIT ETL Pipeline Deployment"
echo "=========================================="

# Phase 1: Foundation Infrastructure
./infrastructure/01-deploy-infrastructure.sh

# Phase 3: Database Setup (before processing components)
./infrastructure/02-deploy-database.sh

# Phase 2: Processing Components
./infrastructure/03-deploy-processing.sh

# Phase 4: Orchestration
./infrastructure/04-deploy-orchestration.sh

echo ""
echo "🎉 TICKIT ETL Pipeline Deployment Complete!"
echo "=========================================="
echo "Next steps:"
echo "1. Upload sample data to S3 bronze folder"
echo "2. Execute Step Function via AWS Console"
echo "3. Monitor execution and verify results"