#!/usr/bin/env bash
# Align every trimmed paired FASTQ file in trimmed/ to the H37Rv reference.
# Run from the project folder (the one holding trimmed/ and reference/):
#   bash scripts/align.sh
set -euo pipefail
shopt -s nullglob   # a pattern that matches nothing expands to nothing, not to itself

REF=reference/H37Rv.fasta
THREADS=8

mkdir -p aligned logs

# Stop with a clear message if a tool isn't available (usually: the align environment isn't active)
for tool in bwa samtools; do
  if ! command -v "$tool" > /dev/null; then
    echo "$tool not found. Activate the environment that has it first (in this series: micromamba activate align)" >&2
    exit 1
  fi
done

# Index the reference once (bwa writes H37Rv.fasta.bwt and friends)
if [ ! -f "$REF.bwt" ]; then
  bwa index "$REF" 2> logs/bwa_index.log \
    || { echo "bwa index failed. See logs/bwa_index.log" >&2; exit 1; }
fi

for r1 in trimmed/*_1.fastq.gz; do
  sample=$(basename "$r1" _1.fastq.gz)   # trimmed/ERR8025410_1.fastq.gz -> ERR8025410
  r2=trimmed/${sample}_2.fastq.gz

  if [ ! -f "$r2" ]; then
    echo "No R2 file for $sample, skipping" >&2
    continue
  fi

  if [ -f "aligned/$sample.bam.bai" ]; then
    echo "$sample already aligned, skipping"
    continue
  fi

  echo "Aligning $sample"
  bwa mem -t "$THREADS" -R "@RG\tID:$sample\tSM:$sample\tPL:ILLUMINA" "$REF" "$r1" "$r2" 2> "logs/$sample.bwa.log" \
    | samtools sort -@ 2 -o "aligned/$sample.bam" \
    || { echo "Alignment failed for $sample. See logs/$sample.bwa.log" >&2; exit 1; }
  samtools index "aligned/$sample.bam"
  samtools flagstat "aligned/$sample.bam" > "aligned/$sample.flagstat.txt"
done

bams=(aligned/*.bam)
echo "Done: ${#bams[@]} BAM files in aligned/"
