# Environment Setup

This document describes how to set up the conda environment for the single-cell RNA-seq analysis pipeline.

## Prerequisites

- Conda or Miniconda installed
- Nextflow (>=22.10.0) - can be installed via conda or separately
- All other dependencies (STAR, FastQC, MultiQC, R packages) are included in the conda environment

## Quick Setup

### 1. Create Conda Environment

```bash
# Create the environment from the environment.yml file
conda env create -f environment.yml

# Activate the environment
conda activate scrna-seq-pipeline
```

### 2. Install Nextflow

Nextflow can be installed via conda:

```bash
conda install -c bioconda nextflow
```

Or follow the [Nextflow installation instructions](https://www.nextflow.io/docs/latest/getstarted.html#installation).

### 3. Verify Installation

Check that all tools are available:

```bash
# Check FastQC
fastqc --version

# Check MultiQC
multiqc --version

# Check R and Seurat
R --version
Rscript -e "packageVersion('Seurat')"

# Check Nextflow
nextflow -version

# Check STAR
STAR --version
```

## Alternative: Manual R Package Installation

If you prefer to install R packages manually instead of via conda:

```bash
# Activate the environment
conda activate scrna-seq-pipeline

# Start R
R

# Install packages
install.packages(c("Seurat", "dplyr", "ggplot2", "Matrix", "data.table"))
```

Or install from Bioconductor if needed:

```r
if (!require("BiocManager", quietly = TRUE))
    install.packages("BiocManager")

BiocManager::install("Seurat")
```

## Updating the Environment

To update packages in the environment:

```bash
conda activate scrna-seq-pipeline
conda env update -f environment.yml --prune
```

## Removing the Environment

To remove the conda environment:

```bash
conda env remove -n scrna-seq-pipeline
```

## Troubleshooting

### R Package Installation Issues

If R packages fail to install via conda, try installing them manually in R:

```r
install.packages("package_name", dependencies = TRUE)
```

### STAR Not Found

STAR should be included in the conda environment. If it's not found:

```bash
# Reinstall STAR
conda activate scrna-seq-pipeline
conda install -c bioconda star
```

Verify STAR is working:

```bash
STAR --version
```

### Nextflow Execution Issues

If Nextflow cannot find tools, ensure the conda environment is activated before running:

```bash
conda activate scrna-seq-pipeline
nextflow run main.nf
```

## Notes

- The conda environment includes all dependencies (STAR, FastQC, MultiQC, R packages)
- Nextflow can be installed via conda or separately
- STARsolo is part of STAR and is used for alignment and counting (open-source alternative to Cell Ranger)
- Some R packages may need to be installed manually if not available via conda
- The environment is configured for Linux/macOS; Windows users may need adjustments
- The pipeline automatically downloads the GRCh38 reference genome and generates the STAR index

