process STARSOLO {
    tag "${sample_id}"
    label 'process_long'
    
    publishDir "${params.outdir}/starsolo/${sample_id}",
        mode: 'copy',
        pattern: 'Solo.out/**'
    
    input:
    tuple val(sample_id), path(fastq_dir)
    path genome_fasta
    path gtf_file
    path star_index
    
    output:
    path "Solo.out", emit: output
    path "versions.yml", emit: versions
    
    script:
    def sample_name = sample_id
    
    """
    #!/bin/bash
    set -euo pipefail
    
    # Find FASTQ files
    R1=\$(find "${fastq_dir}" -name "*_R1_*.fastq.gz" | sort | tr '\\n' ',' | sed 's/,\$//')
    R2=\$(find "${fastq_dir}" -name "*_R2_*.fastq.gz" | sort | tr '\\n' ',' | sed 's/,\$//')
    I1=\$(find "${fastq_dir}" -name "*_I1_*.fastq.gz" | sort | tr '\\n' ',' | sed 's/,\$//' || echo "")
    I2=\$(find "${fastq_dir}" -name "*_I2_*.fastq.gz" | sort | tr '\\n' ',' | sed 's/,\$//' || echo "")
    
    if [ -z "\$R1" ] || [ -z "\$R2" ]; then
        echo "ERROR: R1 and R2 FASTQ files not found"
        exit 1
    fi
    
    # Run STARsolo
    STAR \\
        --runMode alignReads \\
        --genomeDir "${star_index}" \\
        --readFilesIn "\$R2" "\$R1" \\
        --readFilesCommand zcat \\
        --soloType CB_UMI_Simple \\
        --soloCBwhitelist None \\
        --soloUMIlen 12 \\
        --soloCBstart 1 \\
        --soloCBlen 16 \\
        --soloStrand Forward \\
        --soloFeatures Gene \\
        --soloUMIdedup 1MM_All \\
        --soloCellFilter EmptyDrops_CR \\
        --outSAMtype BAM SortedByCoordinate \\
        --outSAMattributes NH HI AS nM CR CY UR UY \\
        --runThreadN \${task.cpus} \\
        --limitOutSJcollapsed 2000000 \\
        --outFileNamePrefix "${sample_name}."
    
    # Move Solo.out to expected location
    if [ -d "${sample_name}.Solo.out" ]; then
        mv "${sample_name}.Solo.out" Solo.out
    fi
    
    # Create versions file
    cat > versions.yml << EOF
    'STARSOLO':
        star: '\$(STAR --version | grep "STAR_" | sed "s/STAR_//")'
    EOF
    """
}

