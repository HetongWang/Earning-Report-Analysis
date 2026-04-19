# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Purpose

Scratch workspace for downloading audio tracks from Bilibili video collections (合集) published by financial UPs. Not a code project — everything here is small shell/JS glue plus bulk downloaded `.m4a` files.

## Layout

- `data/` — scripts, URL lists, JSON metadata, and per-run logs.
- `audio/<key>/` — `.m4a` outputs, one dir per collection keyed by short code (e.g. `dcb` = 读财报, `pxpf` = 评星评分). Files named `NN_<title>.m4a`. **Large** (~hundreds of MB per collection); treat as build output, not source.

## Pipeline (how downloads happen)

Two stages, each driven by `agent-browser` attached to a user-launched Chrome on CDP port 9222:

1. **List a UP's collections** → call Bilibili's `seasons_series_list` API from the browser context (so cookies apply) to get each `season_id` and total count.
2. **Expand a collection** → paginate `seasons_archives_list?mid=<uid>&season_id=<sid>&page_num=N&page_size=30` until fewer than 30 rows return. Save bvid/title pairs to `data/urls_<key>.txt`.
3. **Download audio per video** → `data/download.sh <key>` loops the URL list:
   - Opens each video page via `agent-browser open`.
   - Waits ~4 s, then `eval`s JS that reaches into the `bilibili-helper-host` custom element's **shadow root** and pulls the `<a>` whose text starts with `音频`.
   - `curl`s that URL **with `-e <page-url>`** (Bilibili CDN rejects requests without a `bilibili.com` Referer).
   - Skips files that already exist → rerunning is safe.

Extracted audio URLs expire (deadline param, ~1 h), so extract-then-download must happen in one pass per video.

## Preconditions for running

- Chrome 136+ silently drops `--remote-debugging-port` on the default profile. Launch a **separate** profile with the flag set, or CDP won't listen. Verify with `curl -s http://127.0.0.1:9222/json/version`.
- The `哔哩哔哩助手` (Bilibili Helper) extension must be installed **in that profile** — the script reads URLs from its injected UI, not from Bilibili's own APIs.
- `agent-browser connect 9222` once per session before running the download script.
- Paid content (e.g. `包月充电` collections) only works if the profile is logged into a subscribing account. The extension will parse them silently — failures surface as `FAIL: no audio URL` in the log.

## Adding a new collection

1. Find the `season_id` — either inspect the UP's `/lists` page or fetch `seasons_series_list` (see `data/fetch_seasons.js` for the shape).
2. Extend `fetch_seasons.js` with a new `{ name, title, season_id, expected }` entry, rerun it to regenerate `data/urls_<name>.txt`.
3. `data/download.sh <name>` — creates `audio/<name>/` and logs to `data/download_<name>.log`.

## Gotchas

- `agent-browser` drives a single tab; do **not** run two `download.sh` invocations concurrently — they'll clobber each other's navigation.
- Title sanitization in `download.sh` replaces `/ \ : ? * " < > |` with `_`. Chinese characters are preserved.
- The extension's shadow DOM is the contract — if it ever updates its markup, the selector in `download.sh` (anchor text starting with `音频`) is the thing to re-verify.
