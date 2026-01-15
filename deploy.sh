#!/bin/bash
set -e

# Configuration - Update these variables for your setup
REPO_URL="https://github.com/your-username/process_singlecell.git"
DEPLOY_DIR="${DEPLOY_DIR:-/opt/pipelines}"
ENV_NAME="scrna-seq-pipeline"

echo "=========================================="
echo "Single-Cell RNA-Seq Pipeline Deployment"
echo "=========================================="

# Check if conda is available
if ! command -v conda &> /dev/null; then
    echo "Error: Conda is not installed or not in PATH"
    exit 1
fi

# Clone or update repository
if [ -d "$DEPLOY_DIR/process_singlecell" ]; then
    echo "Updating existing repository..."
    cd "$DEPLOY_DIR/process_singlecell"
    git pull
else
    echo "Cloning repository..."
    mkdir -p "$DEPLOY_DIR"
    cd "$DEPLOY_DIR"
    git clone "$REPO_URL"
    cd process_singlecell
fi

# Set up conda environment
echo "Setting up conda environment..."
if conda env list | grep -q "^${ENV_NAME} "; then
    echo "Environment exists, updating..."
    conda env update -f environment.yml --prune -n "$ENV_NAME"
else
    echo "Creating new environment..."
    conda env create -f environment.yml -n "$ENV_NAME"
fi

# Activate and verify
echo "Verifying installation..."
source "$(conda info --base)/etc/profile.d/conda.sh"
conda activate "$ENV_NAME"

echo "Checking tool versions..."
nextflow -version || echo "Warning: Nextflow not found"
STAR --version || echo "Warning: STAR not found"
fastqc --version || echo "Warning: FastQC not found"

echo ""
echo "=========================================="
echo "Deployment complete!"
echo "=========================================="
echo "To use the pipeline:"
echo "  1. Activate environment: conda activate $ENV_NAME"
echo "  2. Run pipeline: nextflow run main.nf --input /path/to/data"
echo ""
echo "See DEPLOYMENT.md for detailed usage instructions."
