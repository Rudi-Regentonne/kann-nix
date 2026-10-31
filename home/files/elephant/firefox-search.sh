#!/usr/bin/env bash

INPUT="$*"
INPUT="${INPUT#%VALUE% }"
INPUT="${INPUT#%VALUE%}"

# Strip leading ? or space from input, format as URL
TARGET_URL=$(python3 -c "
import urllib.parse, sys

raw = sys.argv[1]

if raw.startswith('http://') or raw.startswith('https://'):
    parsed = urllib.parse.urlsplit(raw)
    qs = urllib.parse.parse_qs(parsed.query)
    if 'q' in qs and len(qs['q']) > 0:
        qs['q'] = [qs['q'][0].lstrip('? ')]
    clean_url = urllib.parse.urlunsplit((parsed.scheme, parsed.netloc, parsed.path, urllib.parse.urlencode(qs, doseq=True), parsed.fragment))
    print(clean_url)
else:
    clean_query = raw.lstrip('? ')
    print('https://duckduckgo.com/?q=' + urllib.parse.quote_plus(clean_query))
" "$INPUT")

# Open as new tab in current Firefox window
firefox "$TARGET_URL" &

# Focus Firefox window and switch workspace
for _ in {1..20}; do
    hyprctl dispatch 'hl.dsp.focus({ window = "class:firefox" })' >/dev/null 2>&1
    if hyprctl activewindow -j 2>/dev/null | jq -e '.class | test("firefox"; "i")' >/dev/null 2>&1; then
        break
    fi
    sleep 0.05
done
