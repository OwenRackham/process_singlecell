process FASTQC {
    tag "${sample_id}"
    label 'process_low'
    
    publishDir "${params.outdir}/fastqc/${sample_id}",
        mode: 'copy',
        pattern: '*.{html,zip}'
    
    input:
    tuple val(sample_id), path(fastq_file)
    
    output:
    path "*.{html,zip}", emit: reports
    path "versions.yml", emit: versions
    
    script:
    """
    fastqc \\
        --quiet \\
        --threads 1 \\
        --outdir . \\
        "${fastq_file}"
    
    cat > versions.yml << EOF
    'FASTQC':
        fastqc: '\$(fastqc --version | sed -e "s/^FastQC v//")'
    EOF
    """
}

