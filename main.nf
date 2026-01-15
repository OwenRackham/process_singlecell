/*
 * Single-Cell RNA-Seq Analysis Pipeline
 * 
 * This pipeline processes single-cell RNA sequencing data from raw FASTQ files
 * through quality control, alignment, counting, and downstream analysis.
 */

nextflow.enable.dsl = 2

// Include modules
include { DOWNLOAD_REFERENCE } from './modules/download_reference/main.nf'
include { FASTQC } from './modules/fastqc/main.nf'
include { STARSOLO } from './modules/starsolo/main.nf'
include { MERGE_COUNTS } from './modules/merge_counts/main.nf'
include { MULTIQC } from './modules/multiqc/main.nf'
include { DOWNSTREAM_ANALYSIS } from './modules/downstream_analysis/main.nf'

// Workflow definition
workflow {
    
    // Print pipeline information
    log.info """
    =========================================
         Single-Cell RNA-Seq Pipeline
    =========================================
    Input directory: ${params.input}
    Output directory: ${params.outdir}
    Reference directory: ${params.reference_dir}
    Reference: ${params.reference}
    =========================================
    """
    
    // Download/check reference (always run)
    DOWNLOAD_REFERENCE()
    
    // Discover samples and create channel with sample IDs and FASTQ file directories
    Channel.fromPath("${params.input}/*")
        .filter { it.isDirectory() }
        .map { dir -> 
            def sample_id = dir.getName()
            def fastq_dir = dir.toString()
            [sample_id, fastq_dir]
        }
        .set { samples_ch }
    
    // Quality control with FastQC
    if (!params.skip_qc) {
        // Create channel with individual FASTQ files for FastQC
        Channel.fromPath("${params.input}/*/*.fastq.gz")
            .map { file ->
                // Extract sample ID from path
                def path_parts = file.toString().split('/')
                def sample_id = path_parts[path_parts.size() - 2]
                [sample_id, file]
            }
            .set { fastqc_input }
        
        FASTQC(fastqc_input)
    }
    
    // STARsolo alignment and counting
    STARSOLO(samples_ch, DOWNLOAD_REFERENCE.out.genome_fasta, DOWNLOAD_REFERENCE.out.gtf_file, DOWNLOAD_REFERENCE.out.star_index)
    
    // Merge count matrices from all samples
    merged_counts = STARSOLO.out.output.collect()
    MERGE_COUNTS(merged_counts)
    
    // MultiQC
    if (!params.skip_qc) {
        fastqc_reports = FASTQC.out.reports.collect().ifEmpty([])
        starsolo_reports = STARSOLO.out.output.collect()
        MULTIQC(fastqc_reports, starsolo_reports)
    }
    
    // Downstream analysis
    if (!params.skip_downstream) {
        // Use merged count matrix for downstream analysis
        def count_matrix_path = MERGE_COUNTS.out.output
        def analysis_script = file("scripts/downstream_analysis.R")
        DOWNSTREAM_ANALYSIS(count_matrix_path, analysis_script)
    }
    
    // Print completion message
    log.info """
    =========================================
         Pipeline completed successfully!
    =========================================
    Results are available in: ${params.outdir}
    =========================================
    """
}

