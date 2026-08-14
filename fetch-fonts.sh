#!/usr/bin/env bash
# Downloads the webfonts this page uses and writes fonts/fonts.css pointing at
# local copies, so the published page makes no request to Google.
#
# Run once, before the first deploy, then commit the fonts/ directory.
#   ./fetch-fonts.sh

set -euo pipefail

cd "$(dirname "$0")"
mkdir -p fonts

API="https://fonts.googleapis.com/css2?family=Archivo:wdth,wght@62..125,400..800&family=IBM+Plex+Mono:wght@400;500;600&family=IBM+Plex+Sans:wght@400;500;600&display=swap"

# A modern browser UA is required, otherwise Google serves ttf instead of woff2.
UA="Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0 Safari/537.36"

echo "fetching @font-face css"
curl -fsSL -A "$UA" "$API" -o fonts/fonts.css

echo "downloading woff2 files"
grep -oE 'https://fonts\.gstatic\.com/[^)]+\.woff2' fonts/fonts.css | sort -u | while read -r url; do
  name="$(basename "$url")"
  if [ ! -f "fonts/$name" ]; then
    curl -fsSL "$url" -o "fonts/$name"
    echo "  $name"
  fi
done

echo "rewriting urls to local paths"
sed -i -E 's#https://fonts\.gstatic\.com/[^)]*/([^/)]+\.woff2)#\1#g' fonts/fonts.css

count=$(find fonts -name '*.woff2' | wc -l)
echo "done — $count font files in fonts/, css rewritten"
echo "commit the fonts/ directory so the deploy includes them."
