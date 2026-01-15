process MULTIQC {
    tag "multiqc"
    label 'process_low'
    
    publishDir "${params.outdir}/multiqc",
        mode: 'copy'
    
    input:
    path fastqc_reports
    path starsolo_reports
    
    output:
    path "multiqc_report.html", emit: report
    path "multiqc_data", emit: data
    path "versions.yml", emit: versions
    
    script:
    """
    #!/bin/bash
    set -euo pipefail
    
    # Create symlinks to reports for MultiQC
    mkdir -p fastqc_reports cellranger_reports
    
    # Link FastQC reports
    if [ -n "\$(ls -A fastqc_reports 2>/dev/null)" ] || [ -d "${fastqc_reports}" ]; then
        find "${fastqc_reports}" -name "*.html" -o -name "*.zip" | while read f; do
            ln -sf "\$f" fastqc_reports/ 2>/dev/null || true
        done
    fi
    
    # Link STARsolo reports
    if [ -d "${starsolo_reports}" ]; then
        find "${starsolo_reports}" -name "*.csv" -o -name "*.json" -o -name "*.txt" | while read f; do
            ln -sf "\$f" starsolo_reports/ 2>/dev/null || true
        done
    fi
    
    # Run MultiQC
    multiqc \\
        . \\
        -f \\
        --title "Single-Cell RNA-Seq Analysis" \\
        -o .
    
    cat > versions.yml << EOF
    'MULTIQC':
        multiqc: '\$(multiqc --version | sed -e "s/multiqc, version //")'
    EOF
    """
}

