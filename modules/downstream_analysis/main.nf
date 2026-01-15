process DOWNSTREAM_ANALYSIS {
    tag "downstream"
    label 'process_medium'
    
    publishDir "${params.outdir}/downstream",
        mode: 'copy'
    
    input:
    path count_matrix
    path script
    
    output:
    path "*.rds", emit: seurat_object
    path "*.csv", emit: results
    path "*.png", emit: plots
    path "*.pdf", emit: plots_pdf
    path "versions.yml", emit: versions
    
    script:
    """
    #!/bin/bash
    set -euo pipefail
    
    Rscript "${script}" "${count_matrix}" .
    
    cat > versions.yml << EOF
    'DOWNSTREAM_ANALYSIS':
        r: '\$(R --version | head -n1 | sed -e "s/R version //")'
    EOF
    """
}

