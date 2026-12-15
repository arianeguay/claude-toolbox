#!/usr/bin/env bash
# Usage: http-checks.sh https://example.com
# Prints raw HTTP evidence (status, Location, headers) for the audit. No verdicts.
set -uo pipefail
ORIGIN="${1%/}"
HOST="${ORIGIN#https://}"; HOST="${HOST#http://}"; HOST="${HOST%%/*}"
APEX="${HOST#www.}"
UA="Mozilla/5.0 (site-audit)"

hop() { curl -sS -o /dev/null -A "$UA" -w "%{http_code} -> %{redirect_url}" "$1"; }
section() { printf '\n== %s\n' "$1"; }

section "redirects (want one 301 hop to a single canonical host)"
for u in "http://$APEX/" "http://www.$APEX/" "https://www.$APEX/" "https://$APEX/"; do
  printf '%-32s %s\n' "$u" "$(hop "$u")"
done

section "real 404 (want 404, not 200 or a redirect to /)"
printf '%s\n' "$(hop "$ORIGIN/site-audit-missing-$RANDOM")"

section "HTML headers ($ORIGIN/)"
HDRS=$(curl -sS -D - -o /dev/null -A "$UA" -H 'Accept-Encoding: br, gzip' "$ORIGIN/")
echo "$HDRS" | grep -iE '^(HTTP/.*|(content-type|content-encoding|cache-control|age|x-cache|cf-cache-status|vary|strict-transport-security|content-security-policy|x-content-type-options|x-frame-options|referrer-policy|permissions-policy|cross-origin-opener-policy):)'
for h in strict-transport-security content-security-policy x-content-type-options referrer-policy permissions-policy; do
  echo "$HDRS" | grep -qi "^$h:" || echo "MISSING: $h"
done
echo "$HDRS" | grep -qiE '^x-frame-options:|^content-security-policy:.*frame-ancestors' || echo "MISSING: x-frame-options and CSP frame-ancestors"
echo "$HDRS" | grep -iE "^content-security-policy:.*unsafe-eval" >/dev/null && echo "CSP allows 'unsafe-eval'"

section "static assets (first script, stylesheet and image in the HTML)"
HTML=$(curl -sS -A "$UA" --compressed "$ORIGIN/")
for pat in '<script[^>]+src=[^ >]+' '<link[^>]+href=[^ >]+\.css[^ >]*' '<img[^>]+src=[^ >]+'; do
  ref=$(echo "$HTML" | grep -oE "$pat" | head -1 | grep -oE '(src|href)=[^ >]+$' | sed -E 's/^(src|href)=//; s/^["'"'"']//; s/["'"'"']$//')
  [ -z "$ref" ] && continue
  case "$ref" in http*) url="$ref";; //*) url="https:$ref";; /*) url="$ORIGIN$ref";; *) url="$ORIGIN/$ref";; esac
  echo "-- $url"
  curl -sS -D - -o /dev/null -A "$UA" -H 'Accept-Encoding: br, gzip' "$url" | grep -iE '^(HTTP/.*|(content-type|content-encoding|cache-control|content-length):)'
done

section "robots.txt"
ROBOTS=$(curl -sS -A "$UA" -w '\n%{http_code} %{content_type}' "$ORIGIN/robots.txt")
echo "status, type: $(echo "$ROBOTS" | tail -1)"
case "$(echo "$ROBOTS" | tail -1)" in 200\ text/plain*) echo "$ROBOTS" | sed '$d' | head -30;; *) echo "(body not shown: want 200 text/plain)";; esac

section "sitemap"
SITEMAP=$(echo "$ROBOTS" | grep -i '^sitemap:' | head -1 | awk '{print $2}' | tr -d '\r')
SITEMAP="${SITEMAP:-$ORIGIN/sitemap.xml}"
XML=$(curl -sSL -A "$UA" --compressed -w '\n[status %{http_code}]' "$SITEMAP")
echo "$SITEMAP $(echo "$XML" | tail -1)"
echo "urls: $(echo "$XML" | grep -oE '<loc>[^<]+' | wc -l)"
echo "first url: $(echo "$XML" | grep -oE '<loc>[^<]+' | head -1 | sed 's/<loc>//')"
echo "distinct lastmod values: $(echo "$XML" | grep -oE '<lastmod>[^<]+' | sort -u | wc -l)"
echo "$XML" | grep -oE '<lastmod>[^<]+' | sed 's/<lastmod>//' | sort | uniq -c | sort -rn | head -3
