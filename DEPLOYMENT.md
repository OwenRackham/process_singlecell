# Deployment Guide

This guide covers deploying the single-cell RNA-seq analysis pipeline to a remote server.

## Prerequisites

### On the Remote Server

The remote server should have:

- **Linux/Unix operating system** (macOS also works, but Linux is recommended for production)
- **Conda or Miniconda** installed
- **Nextflow** (>=22.10.0) installed
- **Git** installed
- **Sufficient resources**:
  - Disk space: At least 100GB free (more for large datasets and reference genomes)
  - RAM: 64GB+ recommended for STARsolo alignment
  - CPU: 16+ cores recommended for optimal performance

### Optional but Recommended

- **SLURM/PBS** cluster scheduler (if deploying on HPC)
- **Singularity/Apptainer** or **Docker** (for containerized execution)
- **SSH access** configured

## Deployment Methods

### Method 1: Direct Git Clone (Recommended)

This is the simplest method for deploying to a server:

```bash
# SSH into your remote server
ssh user@your-server.com

# Navigate to your deployment directory
cd /path/to/deployment

# Clone the repository
git clone https://github.com/your-username/process_singlecell.git
cd process_singlecell

# Set up the environment
conda env create -f environment.yml
conda activate scrna-seq-pipeline

# Verify installation
nextflow -version
STAR --version
fastqc --version
```

### Method 2: Using rsync or scp

If you prefer to copy files directly:

```bash
# From your local machine
rsync -avz --exclude 'work/' --exclude 'results/' \
  /Users/owenrackham/Documents/workspace/process_singlecell/ \
  user@your-server.com:/path/to/deployment/process_singlecell/

# Then SSH into server and set up environment
ssh user@your-server.com
cd /path/to/deployment/process_singlecell
conda env create -f environment.yml
conda activate scrna-seq-pipeline
```

### Method 3: Archive and Transfer

```bash
# Create a tarball (excluding work and results)
tar --exclude='work' --exclude='results' \
    --exclude='.git' \
    -czf process_singlecell.tar.gz \
    /Users/owenrackham/Documents/workspace/process_singlecell/

# Transfer to server
scp process_singlecell.tar.gz user@your-server.com:/path/to/deployment/

# On server, extract and set up
ssh user@your-server.com
cd /path/to/deployment
tar -xzf process_singlecell.tar.gz
cd process_singlecell
conda env create -f environment.yml
conda activate scrna-seq-pipeline
```

## Server Configuration

### 1. Set Up Directory Structure

```bash
# Create directories for data and results
mkdir -p /path/to/data/raw
mkdir -p /path/to/data/references
mkdir -p /path/to/results
```

### 2. Configure Nextflow for Your Environment

Edit `nextflow.config` or create a server-specific config file:

#### For SLURM Cluster

Create `conf/server.config`:

```nextflow
process {
    executor = 'slurm'
    queue = 'normal'  // Change to your queue name
    clusterOptions = '-A your-account'  // Your SLURM account
}

params {
    outdir = '/path/to/results'
    reference_dir = '/path/to/data/references'
}
```

Run with:
```bash
nextflow run main.nf -c conf/server.config
```

#### For Local Server

```nextflow
process {
    executor = 'local'
    cpus = 16
    memory = '64 GB'
}

params {
    outdir = '/path/to/results'
    reference_dir = '/path/to/data/references'
}
```

### 3. Set Up Data Directories

```bash
# Organize your input data
# The pipeline expects structure like:
# /path/to/data/raw/
#   ├── sample1/
#   │   ├── sample1_R1_001.fastq.gz
#   │   ├── sample1_R2_001.fastq.gz
#   │   ├── sample1_I1_001.fastq.gz
#   │   └── sample1_I2_001.fastq.gz
#   └── sample2/
#       └── ...
```

## Running the Pipeline on Remote Server

### Basic Execution

```bash
# Activate environment
conda activate scrna-seq-pipeline

# Run pipeline
nextflow run main.nf \
    --input /path/to/data/raw \
    --outdir /path/to/results
```

### With Custom Configuration

```bash
nextflow run main.nf \
    -c conf/server.config \
    --input /path/to/data/raw \
    --outdir /path/to/results
```

### Running in Background (with nohup or screen)

```bash
# Using nohup
nohup nextflow run main.nf \
    --input /path/to/data/raw \
    --outdir /path/to/results \
    > pipeline.log 2>&1 &

# Or using screen/tmux
screen -S pipeline
nextflow run main.nf --input /path/to/data/raw --outdir /path/to/results
# Press Ctrl+A then D to detach
```

## Updating the Pipeline

If you've made changes to the pipeline on GitHub:

```bash
# On the remote server
cd /path/to/deployment/process_singlecell
git pull origin main

# Update conda environment if environment.yml changed
conda env update -f environment.yml --prune
```

## Monitoring and Logs

### Nextflow Logs

```bash
# View Nextflow execution logs
tail -f .nextflow.log

# View pipeline execution report
open results/pipeline_info/execution_report.html
```

### Process Monitoring

```bash
# Check running Nextflow processes
ps aux | grep nextflow

# Monitor resource usage
htop  # or top
```

## Troubleshooting

### Permission Issues

```bash
# Ensure you have write permissions
chmod -R u+w /path/to/results
chmod -R u+w /path/to/data/references
```

### Environment Issues

```bash
# Verify conda environment is activated
conda info --envs
conda activate scrna-seq-pipeline

# Check tool versions
which nextflow
which STAR
which fastqc
```

### Network Issues (Reference Download)

If the server doesn't have internet access, download references locally and transfer:

```bash
# On local machine with internet
nextflow run main.nf --download_reference

# Transfer reference directory
rsync -avz /path/to/references/GRCh38/ \
  user@server:/path/to/data/references/GRCh38/
```

## Security Considerations

1. **SSH Keys**: Use SSH key authentication instead of passwords
2. **File Permissions**: Restrict access to sensitive data directories
3. **Firewall**: Configure firewall rules appropriately
4. **Backup**: Regularly backup results and reference data
5. **Secrets**: Never commit API keys or passwords to Git

## Backup Strategy

```bash
# Backup results
tar -czf results_backup_$(date +%Y%m%d).tar.gz /path/to/results/

# Backup reference data (less frequently needed)
tar -czf references_backup.tar.gz /path/to/data/references/
```

## Performance Optimization

1. **Use local storage** for work directory (fast SSD)
2. **Configure Nextflow cache** to avoid re-downloading references
3. **Adjust resource allocation** in `conf/modules.config` based on your server
4. **Use Singularity/Docker** for reproducible containerized execution

## Example Deployment Script

Create a deployment script `deploy.sh`:

```bash
#!/bin/bash
set -e

# Configuration
REPO_URL="https://github.com/your-username/process_singlecell.git"
DEPLOY_DIR="/path/to/deployment"
ENV_NAME="scrna-seq-pipeline"

# Clone or update repository
if [ -d "$DEPLOY_DIR/process_singlecell" ]; then
    echo "Updating existing repository..."
    cd "$DEPLOY_DIR/process_singlecell"
    git pull
else
    echo "Cloning repository..."
    cd "$DEPLOY_DIR"
    git clone "$REPO_URL"
    cd process_singlecell
fi

# Set up conda environment
echo "Setting up conda environment..."
conda env create -f environment.yml || conda env update -f environment.yml --prune

# Activate and verify
echo "Verifying installation..."
source "$(conda info --base)/etc/profile.d/conda.sh"
conda activate "$ENV_NAME"
nextflow -version
STAR --version

echo "Deployment complete!"
```

Make it executable:
```bash
chmod +x deploy.sh
```
