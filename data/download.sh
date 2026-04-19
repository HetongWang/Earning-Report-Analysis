#!/usr/bin/env bash
# Downloads audio from bilibili videos via the Bilibili Helper extension
# Usage: ./download.sh <collection_key>  (dcb | pxpf)
set -u
KEY="${1:?usage: download.sh <dcb|pxpf>}"
BASE="/Users/chloeliu/program/fin-skill"
URL_FILE="$BASE/data/urls_${KEY}.txt"
OUT_DIR="$BASE/audio/$KEY"
LOG="$BASE/data/download_${KEY}.log"
mkdir -p "$OUT_DIR"
: > "$LOG"

sanitize() {
  # remove / : ? * " < > | and leading/trailing spaces, collapse spaces
  printf '%s' "$1" | sed -e 's#[/\\:?*"<>|]#_#g' -e 's/^[[:space:]]*//;s/[[:space:]]*$//' -e 's/[[:space:]]\{1,\}/ /g'
}

extract_audio_url() {
  agent-browser eval "(() => {
    const host = document.getElementById('bilibili-helper-host');
    if (!host?.shadowRoot) return '';
    const links = host.shadowRoot.querySelectorAll('a');
    for (const a of links) {
      const t = (a.textContent || '').trim();
      if (t.startsWith('音频') && a.href && a.href.includes('bilivideo')) return a.href;
    }
    return '';
  })()" 2>/dev/null | sed 's/^\"//;s/\"$//' | sed 's/\\\"/\"/g'
}

i=0
total=$(wc -l < "$URL_FILE")
while IFS='|' read -r url_part title_part; do
  i=$((i+1))
  url=$(printf '%s' "$url_part" | sed 's/[[:space:]]*$//')
  title=$(printf '%s' "$title_part" | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')
  bvid=$(printf '%s' "$url" | sed -E 's#.*/video/([^/?]+).*#\1#')
  idx=$(printf '%02d' "$i")
  safe_title=$(sanitize "$title")
  out="$OUT_DIR/${idx}_${safe_title}.m4a"

  if [[ -s "$out" ]]; then
    printf '[%d/%d] SKIP (exists): %s\n' "$i" "$total" "$(basename "$out")" | tee -a "$LOG"
    continue
  fi

  printf '[%d/%d] %s -- %s\n' "$i" "$total" "$bvid" "$title" | tee -a "$LOG"

  # open page, give extension time to parse
  agent-browser open "$url" >/dev/null 2>&1
  sleep 4
  audio_url=$(extract_audio_url)
  # retry once if empty
  if [[ -z "$audio_url" || ${#audio_url} -lt 100 ]]; then
    sleep 3
    audio_url=$(extract_audio_url)
  fi

  if [[ -z "$audio_url" || ${#audio_url} -lt 100 ]]; then
    printf '  FAIL: no audio URL (likely paid-only or parse error)\n' | tee -a "$LOG"
    continue
  fi

  http=$(curl -sL -w '%{http_code}' -A "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36" \
    -e "$url" -o "$out" "$audio_url")
  if [[ "$http" != "200" ]] || [[ ! -s "$out" ]]; then
    printf '  FAIL: http=%s\n' "$http" | tee -a "$LOG"
    rm -f "$out"
    continue
  fi
  size=$(stat -f%z "$out" 2>/dev/null || stat -c%s "$out")
  printf '  OK (%d bytes)\n' "$size" | tee -a "$LOG"
done < "$URL_FILE"

printf 'Done. Downloaded to %s\n' "$OUT_DIR" | tee -a "$LOG"
