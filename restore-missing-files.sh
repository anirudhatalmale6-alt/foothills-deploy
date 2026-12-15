#!/bin/bash
# Restores the 12 public files of foothillslivestock.ca that were on VM133 on 17 Nov 2026 (Hal's capture) and now
# answer 404: the FCC Producer Consent PDF, the 10 SEO landing pages (in the sitemap, linked from Home and About)
# and the Google Search Console verification file. Byte-identical copies of the captured files.
# Run on VM133:  curl -fsSL https://raw.githubusercontent.com/anirudhatalmale6-alt/foothills-deploy/main/restore-missing-files.sh | sudo bash
# Safe: only adds files that are MISSING; a file that exists with different content is left alone and reported.
set -euo pipefail
ROOT="${ROOT:-/var/www/foothills/site}"
RAW="${RAW:-https://raw.githubusercontent.com/anirudhatalmale6-alt/foothills-deploy/main/restore-2026-12}"
SITE="${SITE:-https://foothillslivestock.ca}"
[ -d "$ROOT/assets" ] || { echo "STOP: $ROOT/assets not found on this server (is this VM133?)"; exit 1; }
OWNER="$(stat -c '%U:%G' "$ROOT/forms.html" 2>/dev/null || stat -c '%U:%G' "$ROOT")"
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
curl -fsSL "$RAW/MANIFEST.sha256" -o "$TMP/MANIFEST"
added=0; same=0; kept=0; bad=0
while read -r sha f; do
  [ -n "$f" ] || continue
  dest="$ROOT/$f"
  if [ -e "$dest" ]; then
    if echo "$sha  $dest" | sha256sum -c --quiet - 2>/dev/null; then same=$((same+1)); else echo "LEFT ALONE (exists, different content): $f"; kept=$((kept+1)); fi
    continue
  fi
  mkdir -p "$TMP/dl/$(dirname "$f")"
  curl -fsSL "$RAW/site/$f" -o "$TMP/dl/$f"
  if ! echo "$sha  $TMP/dl/$f" | sha256sum -c --quiet - 2>/dev/null; then echo "STOP: $f did not match its fingerprint, not installed"; bad=$((bad+1)); continue; fi
  install -m 644 "$TMP/dl/$f" "$dest"; chown "$OWNER" "$dest"; echo "restored: $f"; added=$((added+1))
done < "$TMP/MANIFEST"
echo "Restored $added, already correct $same, left alone $kept, refused $bad."
echo "Live check:"
fail=0
while read -r sha f; do
  [ -n "$f" ] || continue
  code="$(curl -s -o /dev/null -w '%{http_code}' "$SITE/$f")"
  [ "$code" = "200" ] || { echo "  HTTP $code  $f"; fail=$((fail+1)); }
done < "$TMP/MANIFEST"
[ "$fail" = 0 ] && echo "  OK: all 12 files answer HTTP 200 on $SITE" || echo "  $fail file(s) still not served; paste this output to Ani."
