#!/usr/bin/env bash
# Trim adapters and poly-A tails from every paired FASTQ file in raw/ with fastp.
# Run from the project folder:  micromamba run -n qc bash scripts/trim.sh
set -euo pipefail
shopt -s nullglob

THREADS=8
mkdir -p trimmed qc/fastp

# Stop with a clear message if fastp isn't available (usually: the environment that has it isn't active)
if ! command -v fastp > /dev/null; then
  echo "fastp not found. Activate the environment that has it first (in this series: micromamba activate qc)" >&2
  exit 1
fi

for r1 in raw/*_1.fastq.gz; do
  sample=$(basename "$r1" _1.fastq.gz)
  r2=raw/${sample}_2.fastq.gz

  if [ -f "qc/fastp/$sample.fastp.json" ]; then
    echo "$sample already trimmed, skipping"
    continue
  fi

  echo "Trimming $sample"
  fastp \
    -i "$r1" -I "$r2" \
    -o "trimmed/${sample}_1.fastq.gz" -O "trimmed/${sample}_2.fastq.gz" \
    --detect_adapter_for_pe \
    --trim_poly_x \
    --cut_tail --cut_tail_mean_quality 20 \
    --length_required 50 \
    --thread "$THREADS" \
    --html "qc/fastp/$sample.fastp.html" --json "qc/fastp/$sample.fastp.json" \
    2> "qc/fastp/$sample.fastp.log" \
    || { echo "fastp failed for $sample. See qc/fastp/$sample.fastp.log" >&2; exit 1; }
done
