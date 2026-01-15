# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Changed
- **BREAKING**: Replaced Cell Ranger with STARsolo (open-source alternative)
  - Updated alignment and counting to use STARsolo
  - Replaced Cell Ranger aggregation with R-based matrix merging
  - Updated reference download to use Ensembl GRCh38 (FASTA + GTF) instead of 10x reference
  - Added automatic STAR index generation

### Added
- Initial pipeline implementation
- FastQC quality control module
- STARsolo module for alignment and counting (open-source)
- Merge counts module for multi-sample aggregation
- Reference download module with automatic caching and STAR index generation
- MultiQC module for report aggregation
- Downstream analysis module using Seurat
- Automatic sample discovery from input directory
- Comprehensive documentation
- Conda environment file with all dependencies

### Features
- Automatic reference genome download and caching
- Support for 10x Genomics single-cell data
- Full downstream analysis pipeline (QC, normalization, clustering, DE)
- Configurable resource allocation
- Support for skipping pipeline steps

