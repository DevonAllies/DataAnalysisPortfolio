#!/usr/bin/env bash
# Align one sample with three short-read aligners (BWA-MEM, Bowtie2, minimap2)
# and record the time and memory each step takes.
# Run from the project folder (the one holding trimmed/ and reference/), in the
# environment that has the aligners (in this series: micromamba activate align):
#   bash scripts/compare-aligners.sh             (aligns ERR8025410)
#   bash scripts/compare-aligners.sh ERR8025474  (aligns another sample)
set -euo pipefail

SAMPLE=${1:-ERR8025410}   # the sample named after the command, or ERR8025410 if none is given
REF=reference/H37Rv.fasta
THREADS=8
R1=trimmed/${SAMPLE}_1.fastq.gz
R2=trimmed/${SAMPLE}_2.fastq.gz

# Stop with a clear message if a tool isn't available (usually: the environment that has it isn't active)
for tool in bwa bowtie2 bowtie2-build minimap2 samtools; do
  if ! command -v "$tool" > /dev/null; then
    echo "$tool not found. Activate the environment that has it first (in this series: micromamba activate align)" >&2
    exit 1
  fi
done

# Stop if the sample's trimmed reads aren't there (usually a typo in the sample name)
if [ ! -f "$R1" ] || [ ! -f "$R2" ]; then
  echo "No trimmed reads for $SAMPLE: expected $R1 and $R2" >&2
  exit 1
fi

# The timings need GNU time: the program /usr/bin/time, not the shell's built-in time
if ! /usr/bin/time -v true > /dev/null 2>&1; then
  echo "/usr/bin/time -v doesn't work here. On Ubuntu or WSL, install it with: sudo apt install time" >&2
  exit 1
fi

mkdir -p compare/index compare/bam compare/logs

# timed NAME COMMAND...: run COMMAND, saving its time and memory to compare/logs/NAME.time
timed() { /usr/bin/time -v -o "compare/logs/$1.time" "${@:2}"; }
# fail NAME: say which step failed and where its messages are, then stop
fail() { echo "$1 failed. See compare/logs/$1.log" >&2; exit 1; }

# 1. Build one index per aligner (each aligner has its own format)
timed bwa_index      bwa index -p compare/index/H37Rv_bwa "$REF" 2> compare/logs/bwa_index.log || fail bwa_index
timed bowtie2_index  bowtie2-build --threads "$THREADS" "$REF" compare/index/H37Rv_bt2 > compare/logs/bowtie2_index.log 2>&1 || fail bowtie2_index
timed minimap2_index minimap2 -x sr -d compare/index/H37Rv_sr.mmi "$REF" 2> compare/logs/minimap2_index.log || fail minimap2_index

# 2. Align. Each aligner writes SAM to a file, so the timing is the aligner alone
timed bwa_align bash -c "bwa mem -t $THREADS compare/index/H37Rv_bwa $R1 $R2 \
  > compare/bam/$SAMPLE.bwa.sam 2> compare/logs/bwa_align.log" || fail bwa_align
timed bowtie2_align bash -c "bowtie2 -p $THREADS -X 1000 -x compare/index/H37Rv_bt2 -1 $R1 -2 $R2 \
  > compare/bam/$SAMPLE.bowtie2.sam 2> compare/logs/bowtie2_align.log" || fail bowtie2_align
timed minimap2_align bash -c "minimap2 -ax sr -t $THREADS compare/index/H37Rv_sr.mmi $R1 $R2 \
  > compare/bam/$SAMPLE.minimap2.sam 2> compare/logs/minimap2_align.log" || fail minimap2_align

# 3. Sort, index and summarise each result, then remove the large SAM files
for aligner in bwa bowtie2 minimap2; do
  samtools sort -@ 4 -o "compare/bam/$SAMPLE.$aligner.bam" "compare/bam/$SAMPLE.$aligner.sam"
  samtools index "compare/bam/$SAMPLE.$aligner.bam"
  samtools flagstat "compare/bam/$SAMPLE.$aligner.bam" > "compare/bam/$SAMPLE.$aligner.flagstat.txt"
  rm "compare/bam/$SAMPLE.$aligner.sam"
done

# 4. Print time and peak memory for every step
for f in compare/logs/*.time; do
  step=$(basename "$f" .time)
  wall=$(grep "Elapsed (wall clock)" "$f" | awk '{print $NF}')
  mem=$(grep "Maximum resident set size" "$f" | awk '{printf "%.0f MB", $NF/1024}')
  printf "%-15s %8s %8s\n" "$step" "$wall" "$mem"
done
