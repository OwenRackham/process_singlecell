process MERGE_COUNTS {
    tag "merge"
    label 'process_medium'
    
    publishDir "${params.outdir}/aggregated",
        mode: 'copy',
        pattern: 'filtered_feature_bc_matrix/**'
    
    input:
    path count_matrices
    
    output:
    path "filtered_feature_bc_matrix", emit: output
    path "versions.yml", emit: versions
    
    script:
    """
    #!/bin/bash
    set -euo pipefail
    
    # Create output directory
    mkdir -p filtered_feature_bc_matrix
    
    # Use R to merge count matrices
    # The count_matrices input contains paths to Solo.out directories
    Rscript << 'RSCRIPT'
    library(Matrix)
    library(data.table)
    
    # Get all input directories from the channel
    # Nextflow passes directories as separate arguments or we can find them
    args <- commandArgs(trailingOnly = TRUE)
    
    # Find all Solo.out directories in current working directory
    # (Nextflow will stage them here)
    matrix_dirs <- list.dirs(recursive = TRUE, full.names = TRUE)
    matrix_dirs <- matrix_dirs[grepl("Solo.out/Gene", matrix_dirs)]
    
    # Get unique parent directories (one per sample)
    solo_out_dirs <- unique(dirname(dirname(matrix_dirs)))
    
    if (length(solo_out_dirs) == 0) {
        stop("No count matrix directories found")
    }
    
    cat("Found", length(solo_out_dirs), "samples to merge\\n")
    
    # Read first matrix to get gene structure
    first_filtered <- file.path(solo_out_dirs[1], "Gene", "filtered")
    first_raw <- file.path(solo_out_dirs[1], "Gene", "raw")
    
    if (dir.exists(first_filtered)) {
        first_dir <- first_filtered
    } else if (dir.exists(first_raw)) {
        first_dir <- first_raw
    } else {
        stop("Cannot find matrix files in first sample")
    }
    
    # Read features (genes)
    features_file <- file.path(first_dir, "features.tsv")
    if (!file.exists(features_file)) {
        # Try alternative location
        features_file <- list.files(first_dir, pattern = "features", full.names = TRUE)[1]
    }
    
    genes <- read.table(features_file, 
                       sep = "\\t", header = FALSE, stringsAsFactors = FALSE)
    if (ncol(genes) == 2) {
        genes <- cbind(genes, genes[,1])  # Add feature_type column if missing
    }
    colnames(genes) <- c("gene_id", "gene_name", "feature_type")[1:ncol(genes)]
    
    # Initialize merged matrix
    all_matrices <- list()
    all_barcodes <- c()
    
    # Read each matrix
    for (i in seq_along(solo_out_dirs)) {
        solo_out <- solo_out_dirs[i]
        sample_name <- basename(dirname(solo_out))
        cat("Processing sample:", sample_name, "\\n")
        
        # Find filtered or raw directory
        filtered_dir <- file.path(solo_out, "Gene", "filtered")
        raw_dir <- file.path(solo_out, "Gene", "raw")
        
        if (dir.exists(filtered_dir)) {
            matrix_dir <- filtered_dir
        } else if (dir.exists(raw_dir)) {
            matrix_dir <- raw_dir
        } else {
            cat("Warning: No matrix found for sample", sample_name, "\\n")
            next
        }
        
        # Find matrix files
        matrix_file <- list.files(matrix_dir, pattern = "matrix.mtx", full.names = TRUE)[1]
        barcodes_file <- list.files(matrix_dir, pattern = "barcodes", full.names = TRUE)[1]
        
        if (is.na(matrix_file) || !file.exists(matrix_file)) {
            cat("Warning: Matrix file not found for sample", sample_name, "\\n")
            next
        }
        
        # Read matrix (handle gzipped files)
        if (endsWith(matrix_file, ".gz")) {
            mat <- readMM(gzfile(matrix_file))
        } else {
            mat <- readMM(matrix_file)
        }
        
        barcodes <- readLines(barcodes_file)
        
        # Add sample prefix to barcodes
        barcodes <- paste0(sample_name, "_", barcodes)
        
        # Ensure matrix has correct dimensions
        if (nrow(mat) != nrow(genes)) {
            cat("Warning: Gene count mismatch for sample", sample_name, "\\n")
            next
        }
        
        rownames(mat) <- genes\$gene_id
        colnames(mat) <- barcodes
        
        all_matrices[[length(all_matrices) + 1]] <- mat
        all_barcodes <- c(all_barcodes, barcodes)
    }
    
    if (length(all_matrices) == 0) {
        stop("No valid matrices found to merge")
    }
    
    # Merge matrices
    cat("Merging", length(all_matrices), "matrices...\\n")
    merged_matrix <- do.call(cbind, all_matrices)
    
    # Write output in 10x format
    output_dir <- "filtered_feature_bc_matrix"
    dir.create(output_dir, showWarnings = FALSE)
    
    # Write matrix (uncompressed, will be gzipped by bash)
    writeMM(merged_matrix, file.path(output_dir, "matrix.mtx"))
    
    # Write barcodes
    writeLines(all_barcodes, file.path(output_dir, "barcodes.tsv"))
    
    # Write features (genes)
    write.table(genes, file.path(output_dir, "features.tsv"),
               sep = "\\t", row.names = FALSE, col.names = FALSE, quote = FALSE)
    
    cat("Merged matrix written to", output_dir, "\\n")
    cat("Total cells:", ncol(merged_matrix), "\\n")
    cat("Total genes:", nrow(merged_matrix), "\\n")
RSCRIPT
    
    # Compress matrix file
    if [ -f filtered_feature_bc_matrix/matrix.mtx ]; then
        gzip -f filtered_feature_bc_matrix/matrix.mtx
    fi
    
    cat > versions.yml << EOF
    'MERGE_COUNTS':
        r: '\$(R --version | head -n1 | sed -e "s/R version //")'
    EOF
    """
}

