#!/usr/bin/env Rscript
# Downstream analysis script for single-cell RNA-seq data
# Usage: Rscript downstream_analysis.R <count_matrix_path> <output_dir>

args <- commandArgs(trailingOnly = TRUE)
if (length(args) < 2) {
    stop("Usage: Rscript downstream_analysis.R <count_matrix_path> <output_dir>")
}

count_matrix_path <- args[1]
output_dir <- args[2]

# Load required libraries
suppressPackageStartupMessages({
    library(Seurat)
    library(dplyr)
    library(ggplot2)
    library(Matrix)
})

cat("Loading count matrix from:", count_matrix_path, "\n")

# Load count matrix
# Cell Ranger outputs are in matrix.mtx, genes.tsv, barcodes.tsv format
if (file.exists(file.path(count_matrix_path, "matrix.mtx.gz"))) {
    counts <- Read10X(count_matrix_path)
} else if (file.exists(file.path(count_matrix_path, "matrix.mtx"))) {
    counts <- Read10X(count_matrix_path)
} else {
    stop("Count matrix not found in expected format")
}

cat("Creating Seurat object...\n")
# Create Seurat object
seurat_obj <- CreateSeuratObject(
    counts = counts,
    project = "scRNA_seq",
    min.cells = 3,
    min.features = 200
)

# Calculate mitochondrial gene percentage
seurat_obj[["percent.mt"]] <- PercentageFeatureSet(seurat_obj, pattern = "^MT-")

cat("Performing quality filtering...\n")
# Quality filtering
# Filter cells with >20% mitochondrial reads, <200 genes, or >5000 genes
seurat_obj <- subset(
    seurat_obj,
    subset = nFeature_RNA > 200 & 
             nFeature_RNA < 5000 & 
             percent.mt < 20
)

cat("Normalizing data...\n")
# Normalization
seurat_obj <- NormalizeData(seurat_obj, verbose = FALSE)

cat("Finding variable features...\n")
# Find variable features
seurat_obj <- FindVariableFeatures(seurat_obj, selection.method = "vst", nfeatures = 2000, verbose = FALSE)

cat("Scaling data...\n")
# Scale data
seurat_obj <- ScaleData(seurat_obj, verbose = FALSE)

cat("Performing PCA...\n")
# PCA
seurat_obj <- RunPCA(seurat_obj, features = VariableFeatures(object = seurat_obj), verbose = FALSE)

cat("Finding neighbors and clusters...\n")
# Find neighbors and clusters
seurat_obj <- FindNeighbors(seurat_obj, dims = 1:30, verbose = FALSE)
seurat_obj <- FindClusters(seurat_obj, resolution = 0.5, verbose = FALSE)

cat("Running UMAP...\n")
# UMAP
seurat_obj <- RunUMAP(seurat_obj, dims = 1:30, verbose = FALSE)

# Save Seurat object
output_file <- file.path(output_dir, "seurat_object.rds")
saveRDS(seurat_obj, file = output_file)
cat("Saved Seurat object to:", output_file, "\n")

# Generate plots
cat("Generating plots...\n")

# QC plots
png(file.path(output_dir, "qc_violin.png"), width = 1200, height = 400)
VlnPlot(seurat_obj, features = c("nFeature_RNA", "nCount_RNA", "percent.mt"), ncol = 3)
dev.off()

# Feature scatter plots
png(file.path(output_dir, "qc_scatter.png"), width = 1200, height = 400)
plot1 <- FeatureScatter(seurat_obj, feature1 = "nCount_RNA", feature2 = "percent.mt")
plot2 <- FeatureScatter(seurat_obj, feature1 = "nCount_RNA", feature2 = "nFeature_RNA")
CombinePlots(plots = list(plot1, plot2))
dev.off()

# PCA plot
png(file.path(output_dir, "pca.png"), width = 800, height = 600)
DimPlot(seurat_obj, reduction = "pca")
dev.off()

# UMAP plots
png(file.path(output_dir, "umap_clusters.png"), width = 800, height = 600)
DimPlot(seurat_obj, reduction = "umap", label = TRUE)
dev.off()

# Feature plots for top variable genes
top_genes <- head(VariableFeatures(seurat_obj), 6)
png(file.path(output_dir, "umap_features.png"), width = 1200, height = 800)
FeaturePlot(seurat_obj, features = top_genes, ncol = 3)
dev.off()

# Cluster statistics
cluster_stats <- seurat_obj@meta.data %>%
    group_by(seurat_clusters) %>%
    summarise(
        n_cells = n(),
        mean_genes = mean(nFeature_RNA),
        mean_umis = mean(nCount_RNA),
        mean_mt = mean(percent.mt)
    )

write.csv(cluster_stats, file.path(output_dir, "cluster_statistics.csv"), row.names = FALSE)

# Find markers for each cluster
cat("Finding cluster markers...\n")
all_markers <- FindAllMarkers(seurat_obj, only.pos = TRUE, min.pct = 0.25, logfc.threshold = 0.25, verbose = FALSE)
write.csv(all_markers, file.path(output_dir, "differential_expression_markers.csv"), row.names = FALSE)

# Top markers per cluster
top_markers <- all_markers %>%
    group_by(cluster) %>%
    top_n(n = 10, wt = avg_log2FC)

write.csv(top_markers, file.path(output_dir, "top_markers_per_cluster.csv"), row.names = FALSE)

cat("Downstream analysis complete!\n")
cat("Output files saved to:", output_dir, "\n")

