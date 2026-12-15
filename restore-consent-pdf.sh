#!/bin/bash
# Puts the FCC Producer Consent PDF back on foothillslivestock.ca (forms.html, breeders and feeders pages link it).
# The file was on VM133 on 17 Nov 2026 (capture) and is now missing (the site answers 404 for it).
# Run on VM133:  curl -fsSL https://raw.githubusercontent.com/anirudhatalmale6-alt/foothills-deploy/main/restore-consent-pdf.sh | sudo bash
set -euo pipefail
ASSETS="${ASSETS:-/var/www/foothills/site/assets}"
DEST="$ASSETS/fcc-producer-consent.pdf"
URL="${PDF_URL:-https://raw.githubusercontent.com/anirudhatalmale6-alt/foothills-deploy/main/fcc-producer-consent.pdf}"
SHA=ced82fb2276e3e8e8d12c64770375f7df633817cd80459f3a4adf078397202b9
SITE="${SITE:-https://foothillslivestock.ca}"

[ -d "$ASSETS" ] || { echo "STOP: $ASSETS not found on this server (is this VM133?)"; exit 1; }
if [ -e "$DEST" ]; then
  echo "Note: the file is already there ($(stat -c %s "$DEST") bytes). It will be checked and replaced only if different."
fi
TMP="$(mktemp)"; trap 'rm -f "$TMP"' EXIT
curl -fsSL "$URL" -o "$TMP"
echo "$SHA  $TMP" | sha256sum -c --quiet - || { echo "STOP: downloaded file is not the expected PDF"; exit 1; }
OWNER="$(stat -c '%U:%G' "$ASSETS/foothills-loan-individual.html" 2>/dev/null || stat -c '%U:%G' "$ASSETS")"
if [ -e "$DEST" ] && echo "$SHA  $DEST" | sha256sum -c --quiet - 2>/dev/null; then
  echo "The correct PDF was already in place."
else
  cp "$TMP" "$DEST"; chown "$OWNER" "$DEST"; chmod 644 "$DEST"
  echo "Restored $DEST ($(stat -c %s "$DEST") bytes, owner $OWNER)."
fi
CODE="$(curl -s -o /dev/null -w '%{http_code}' "$SITE/assets/fcc-producer-consent.pdf?v=2")"
if [ "$CODE" = "200" ]; then
  echo "OK: $SITE/assets/fcc-producer-consent.pdf now downloads (HTTP 200)."
else
  echo "File is on disk but the site still answers HTTP $CODE. nginx lines mentioning pdf or assets:"
  nginx -T 2>/dev/null | grep -n -i -E "pdf|location .*assets|root " | head -20
fi
