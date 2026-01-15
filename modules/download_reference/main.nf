process DOWNLOAD_REFERENCE {
    tag "GRCh38"
    label 'process_medium'
    
    publishDir "${params.reference_dir}",
        mode: 'copy',
        saveAs: { filename -> filename.equals('versions.yml') ? null : filename }
    
    output:
    path "genome.fa", emit: genome_fasta
    path "genes.gtf", emit: gtf_file
    path "star_index", emit: star_index
    path "versions.yml", emit: versions
    
    script:
    def ref_dir = "${params.reference_dir}/GRCh38"
    def force_download = params.download_reference ? 'true' : 'false'
    def num_cpus = task.cpus
    
    """
    #!/bin/bash
    set -euo pipefail
    
    # Get absolute paths - resolve relative paths to absolute
    REF_DIR="\$(cd "${params.reference_dir}" 2>/dev/null && pwd || echo "\$(pwd)/${params.reference_dir}")/GRCh38"
    REF_DIR="\$(echo "\$REF_DIR" | sed 's|//|/|g')"
    WORK_DIR=\$(pwd)
    
    echo "Reference directory: \$REF_DIR"
    echo "Work directory: \$WORK_DIR"
    
    # Function to handle cleanup on exit
    cleanup() {
        echo "Cleaning up temporary files..."
        rm -rf "\${WORK_DIR}/_STARtmp" "\${WORK_DIR}/star_index.tmp" 2>/dev/null || true
    }
    trap cleanup EXIT INT TERM
    
    # Check if reference already exists and is complete
    REF_EXISTS=false
    if [ -d "\$REF_DIR" ]; then
        if [ -f "\$REF_DIR/genome.fa" ] && [ -f "\$REF_DIR/genes.gtf" ] && [ -d "\$REF_DIR/star_index" ]; then
            # Verify STAR index is complete (should have Log.out file)
            if [ -f "\$REF_DIR/star_index/Log.out" ]; then
                REF_EXISTS=true
            fi
        fi
    fi
    
    if [ "\$REF_EXISTS" = "false" ] || [ "${force_download}" = "true" ]; then
        echo "Downloading reference genome..."
        
        # Create reference directory if it doesn't exist
        mkdir -p "\$REF_DIR"
        
        # Download genome FASTA
        if [ ! -f "\$REF_DIR/genome.fa" ] || [ "${force_download}" = "true" ]; then
            echo "Downloading genome FASTA..."
            if command -v wget &> /dev/null; then
                wget -q --show-progress -O "\$REF_DIR/genome.fa.gz" "https://ftp.ensembl.org/pub/release-110/fasta/homo_sapiens/dna/Homo_sapiens.GRCh38.dna.primary_assembly.fa.gz" || \\
                    curl -L -o "\$REF_DIR/genome.fa.gz" "https://ftp.ensembl.org/pub/release-110/fasta/homo_sapiens/dna/Homo_sapiens.GRCh38.dna.primary_assembly.fa.gz"
            else
                curl -L -o "\$REF_DIR/genome.fa.gz" "https://ftp.ensembl.org/pub/release-110/fasta/homo_sapiens/dna/Homo_sapiens.GRCh38.dna.primary_assembly.fa.gz"
            fi
            echo "Extracting genome FASTA..."
            gunzip -f "\$REF_DIR/genome.fa.gz"
            echo "Genome FASTA download complete"
        else
            echo "Genome FASTA already exists, skipping download"
        fi
        
        # Download GTF annotation
        if [ ! -f "\$REF_DIR/genes.gtf" ] || [ "${force_download}" = "true" ]; then
            echo "Downloading GTF annotation..."
            if command -v wget &> /dev/null; then
                wget -q --show-progress -O "\$REF_DIR/genes.gtf.gz" "https://ftp.ensembl.org/pub/release-110/gtf/homo_sapiens/Homo_sapiens.GRCh38.110.gtf.gz" || \\
                    curl -L -o "\$REF_DIR/genes.gtf.gz" "https://ftp.ensembl.org/pub/release-110/gtf/homo_sapiens/Homo_sapiens.GRCh38.110.gtf.gz"
            else
                curl -L -o "\$REF_DIR/genes.gtf.gz" "https://ftp.ensembl.org/pub/release-110/gtf/homo_sapiens/Homo_sapiens.GRCh38.110.gtf.gz"
            fi
            echo "Extracting GTF annotation..."
            gunzip -f "\$REF_DIR/genes.gtf.gz"
            echo "GTF annotation download complete"
        else
            echo "GTF annotation already exists, skipping download"
        fi
        
        echo "Reference download complete"
    else
        echo "Reference already exists at \$REF_DIR, skipping download"
    fi
    
    # Generate STAR index if it doesn't exist or is incomplete
    if [ ! -d "\$REF_DIR/star_index" ] || [ ! -f "\$REF_DIR/star_index/Log.out" ] || [ "${force_download}" = "true" ]; then
        echo "Generating STAR index..."
        echo "This may take 30-60 minutes and requires ~30GB disk space..."
        
        # Create index directory
        mkdir -p "\$REF_DIR/star_index"
        
        # Run STAR index generation directly in the target directory
        # Use absolute paths to avoid any directory issues
        STAR \\
            --runMode genomeGenerate \\
            --genomeDir "\$REF_DIR/star_index" \\
            --genomeFastaFiles "\$REF_DIR/genome.fa" \\
            --sjdbGTFfile "\$REF_DIR/genes.gtf" \\
            --sjdbOverhang 99 \\
            --runThreadN ${num_cpus} \\
            --genomeSAindexNbases 14
        
        # Verify index was created successfully
        if [ ! -f "\$REF_DIR/star_index/Log.out" ]; then
            echo "ERROR: STAR index generation failed - Log.out not found"
            exit 1
        fi
        
        echo "STAR index generation complete"
    else
        echo "STAR index already exists, skipping generation"
    fi
    
    # Create symlinks in work directory for Nextflow outputs
    # Use absolute paths for symlinks to avoid issues
    if [ ! -e "genome.fa" ]; then
        ln -sf "\$REF_DIR/genome.fa" genome.fa
    fi
    if [ ! -e "genes.gtf" ]; then
        ln -sf "\$REF_DIR/genes.gtf" genes.gtf
    fi
    if [ ! -e "star_index" ]; then
        ln -sf "\$REF_DIR/star_index" star_index
    fi
    
    # Validate reference completeness
    if [ ! -f "genome.fa" ] || [ ! -L "genome.fa" ]; then
        echo "ERROR: genome.fa not found or symlink failed"
        exit 1
    fi
    
    if [ ! -f "genes.gtf" ] || [ ! -L "genes.gtf" ]; then
        echo "ERROR: genes.gtf not found or symlink failed"
        exit 1
    fi
    
    if [ ! -d "star_index" ] || [ ! -L "star_index" ]; then
        echo "ERROR: star_index directory not found or symlink failed"
        exit 1
    fi
    
    # Verify the actual files exist (follow symlinks)
    if [ ! -f "\$REF_DIR/genome.fa" ]; then
        echo "ERROR: Actual genome.fa file not found at \$REF_DIR/genome.fa"
        exit 1
    fi
    
    if [ ! -f "\$REF_DIR/genes.gtf" ]; then
        echo "ERROR: Actual genes.gtf file not found at \$REF_DIR/genes.gtf"
        exit 1
    fi
    
    if [ ! -d "\$REF_DIR/star_index" ] || [ ! -f "\$REF_DIR/star_index/Log.out" ]; then
        echo "ERROR: STAR index not found or incomplete at \$REF_DIR/star_index"
        exit 1
    fi
    
    echo "Reference validation complete"
    echo "Reference files are available at: \$REF_DIR"
    
    # Create versions file
    cat > versions.yml << EOF
    'DOWNLOAD_REFERENCE':
        reference: 'GRCh38-Ensembl-110'
        download_date: '\$(date -I)'
        reference_path: '\$REF_DIR'
    EOF
    """
}
