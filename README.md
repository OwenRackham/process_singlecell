# Single-Cell RNA-Seq Analysis Pipeline

A comprehensive Nextflow pipeline for processing single-cell RNA sequencing data from raw FASTQ files through quality control, alignment with STARsolo (open-source), counting, and downstream analysis.

## Overview

This pipeline processes 10x Genomics single-cell RNA-seq data and performs:

- **Quality Control**: FastQC analysis of raw FASTQ files
- **Reference Management**: Automatic download and caching of GRCh38 reference genome and STAR index generation
- **Alignment & Counting**: STARsolo for read alignment and UMI counting (open-source alternative to Cell Ranger)
- **Sample Aggregation**: Merging count matrices from multiple samples
- **Downstream Analysis**: Seurat-based analysis including:
  - Quality filtering
  - Normalization and scaling
  - Dimensionality reduction (PCA, UMAP)
  - Clustering
  - Differential expression analysis

## Quick Start

### Prerequisites

- Conda or Miniconda (for environment management)
- Nextflow (>=22.10.0)
- STAR (>=2.7.0) - included in conda environment
- FastQC
- MultiQC
- R with Seurat, dplyr, ggplot2, Matrix, data.table packages
- Singularity/Apptainer or Docker (for containerized execution, optional)

### Environment Setup

The pipeline includes a conda environment file for easy dependency management:

```bash
# Create and activate the conda environment
conda env create -f environment.yml
conda activate scrna-seq-pipeline

# Install Nextflow (if not already installed)
conda install -c bioconda nextflow

# All dependencies are included in the conda environment
# See SETUP.md for detailed instructions
```

See [SETUP.md](SETUP.md) for complete environment setup instructions.

### Basic Usage

```bash
# Run the pipeline with default parameters
nextflow run main.nf

# Specify custom input directory
nextflow run main.nf --input /path/to/raw/data

# Skip downstream analysis
nextflow run main.nf --skip_downstream

# Force re-download of reference
nextflow run main.nf --download_reference
```

## Input Data Structure

The pipeline expects input data in the following structure:

```
input_directory/
├── AG_TO/
│   ├── AG_TO-*_R1_001.fastq.gz
│   ├── AG_TO-*_R2_001.fastq.gz
│   ├── AG_TO-*_I1_001.fastq.gz
│   └── AG_TO-*_I2_001.fastq.gz
└── AG_TSC/
    ├── AG_TSC-*_R1_001.fastq.gz
    ├── AG_TSC-*_R2_001.fastq.gz
    ├── AG_TSC-*_I1_001.fastq.gz
    └── AG_TSC-*_I2_001.fastq.gz
```

## Parameters

### Input/Output Parameters

- `--input`: Path to raw data directory (default: `../data/trophoblast_scrna/01.RawData/`)
- `--outdir`: Output directory (default: `results/`)

### Reference Parameters

- `--reference`: Path to reference directory (default: `../data/references/GRCh38/`, will be downloaded if missing)
- `--reference_dir`: Directory to store references (default: `../data/references/`)
- `--download_reference`: Force re-download of reference even if present (default: false)

### Pipeline Options

- `--skip_qc`: Skip quality control steps (default: false)
- `--skip_downstream`: Skip downstream analysis (default: false)
- `--samplesheet`: Optional samplesheet file (not currently used, auto-detection enabled)

## Reference Download

The pipeline automatically downloads the GRCh38 reference genome (FASTA and GTF) from Ensembl on first run and stores it in `../data/references/GRCh38/`. It also automatically generates a STAR index for alignment. On subsequent runs, the pipeline checks for the existence and completeness of the reference:

- Checks for `genome.fa` (genome FASTA from Ensembl)
- Checks for `genes.gtf` (gene annotations from Ensembl)
- Checks for `star_index/` directory (STAR alignment index)

If the reference is complete, it will be reused. To force re-download and re-indexing, use `--download_reference`.

## Output Structure

```
results/
├── fastqc/                      # FastQC reports per sample
│   ├── AG_TO/
│   └── AG_TSC/
├── starsolo/                    # STARsolo outputs
│   ├── AG_TO/
│   │   └── Solo.out/
│   └── AG_TSC/
│       └── Solo.out/
├── aggregated/                  # Merged count matrices
│   └── filtered_feature_bc_matrix/
├── downstream/                  # Downstream analysis results
│   ├── seurat_object.rds       # Seurat object
│   ├── cluster_statistics.csv   # Cluster statistics
│   ├── differential_expression_markers.csv
│   ├── top_markers_per_cluster.csv
│   └── *.png                    # Visualization plots
└── multiqc/                     # MultiQC summary report
    └── multiqc_report.html
```

## Pipeline Workflow

```
Raw FASTQ Files
    ↓
Reference Download/Check (GRCh38)
    ├── Download genome FASTA and GTF from Ensembl
    ├── Generate STAR index
    └── Check ../data/references/ for existing reference
    ↓
Quality Control (FastQC)
    ↓
STARsolo Alignment & Counting (per sample)
    ↓
Merge Count Matrices (multi-sample)
    ↓
Downstream Analysis (Seurat)
    ├── Quality Filtering
    ├── Normalization
    ├── Dimensionality Reduction (PCA, UMAP)
    ├── Clustering
    └── Differential Expression
```

## Resource Requirements

The pipeline uses different resource labels for different processes:

- **process_low**: FastQC, MultiQC (1 CPU, 2 GB RAM)
- **process_medium**: Reference download, Downstream analysis (4 CPU, 8 GB RAM)
- **process_high**: Cell Ranger aggr (8 CPU, 32 GB RAM)
- **process_long**: Cell Ranger count (16 CPU, 64 GB RAM)

Adjust these in `conf/modules.config` for your compute environment.

## Running on Different Executors

### Local Execution (Default)

```bash
nextflow run main.nf
```

### SLURM Cluster

Create a `nextflow.config` or add to existing config:

```nextflow
process {
    executor = 'slurm'
    queue = 'normal'
}
```

### Cloud Execution

The pipeline can be run on cloud platforms (AWS, GCP, Azure) with appropriate executor configuration.

## Troubleshooting

### Reference Download Fails

- Check internet connection
- Verify the reference URL is accessible
- Ensure sufficient disk space in `--reference_dir`
- Try `--download_reference` to force re-download

### STARsolo Errors

- Ensure STAR is properly installed (included in conda environment)
- Check that FASTQ files are in the correct format
- Verify reference genome and STAR index are complete
- Check available memory (STARsolo requires significant RAM, similar to Cell Ranger)
- Ensure STAR index was generated successfully

### R/Seurat Errors

- Ensure R is installed with required packages:
  ```r
  install.packages(c("Seurat", "dplyr", "ggplot2"))
  ```
- Check R version compatibility (R >= 4.0 recommended)

## Citation

If you use this pipeline, please cite:

- Nextflow: https://www.nextflow.io/
- STAR/STARsolo: https://github.com/alexdobin/STAR
- Seurat: https://satijalab.org/seurat/

## License

[Specify your license here]

## Support

For issues and questions, please [create an issue](link-to-issues) or contact [your contact information].

