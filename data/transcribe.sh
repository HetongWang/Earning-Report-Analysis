#!/usr/bin/env bash
# Batch transcribe .m4a files using mlx-whisper (Apple Silicon)
# Usage: ./transcribe.sh <collection_key>  (e.g. dcb or pxpf)
set -euo pipefail

export PATH="/Users/chloeliu/Library/Python/3.9/bin:$PATH"

KEY="${1:-}"
if [[ -z "$KEY" ]]; then
  echo "Usage: $0 <key>  (e.g. dcb or pxpf)"
  exit 1
fi

AUDIO_DIR="/Users/chloeliu/program/fin-skill/audio/$KEY"
OUT_DIR="/Users/chloeliu/program/fin-skill/transcripts/$KEY"
LOG="/Users/chloeliu/program/fin-skill/data/transcribe_${KEY}.log"
MODEL="mlx-community/whisper-large-v3-turbo"

mkdir -p "$OUT_DIR"

echo "=== Transcribing $KEY at $(date) ===" | tee -a "$LOG"
echo "Model: $MODEL" | tee -a "$LOG"

total=$(ls "$AUDIO_DIR"/*.m4a 2>/dev/null | wc -l | tr -d ' ')
done_count=0
skip_count=0

for f in "$AUDIO_DIR"/*.m4a; do
  base=$(basename "$f" .m4a)
  txt="$OUT_DIR/${base}.txt"

  if [[ -f "$txt" ]] && [[ -s "$txt" ]]; then
    echo "SKIP: $base" | tee -a "$LOG"
    ((skip_count+=1))
    continue
  fi

  echo "[$((done_count+skip_count+1))/$total] $base" | tee -a "$LOG"
  start_ts=$(date +%s)

  mlx_whisper "$f" \
    --model "$MODEL" \
    --language zh \
    --output-format txt \
    --output-dir "$OUT_DIR" \
    --output-name "$base" \
    2>>"$LOG" && {
    end_ts=$(date +%s)
    echo "  OK ($(( end_ts - start_ts ))s)" | tee -a "$LOG"
    ((done_count+=1))
  } || {
    echo "  FAIL: $base" | tee -a "$LOG"
  }
done

echo "=== Done: $done_count transcribed, $skip_count skipped at $(date) ===" | tee -a "$LOG"
