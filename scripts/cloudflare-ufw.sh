#!/usr/bin/env bash
# Allows SSH from anywhere and HTTP only from Cloudflare. Rerun it whenever Cloudflare changes its ranges.
set -euo pipefail

ranges="$(curl -fsS https://www.cloudflare.com/ips-v4; echo; curl -fsS https://www.cloudflare.com/ips-v6)"
if [ "$(grep -c / <<<"$ranges")" -lt 10 ]; then
  echo "cloudflare-ufw: could not fetch Cloudflare's ranges" >&2
  exit 1
fi

ufw --force reset >/dev/null
ufw default deny incoming
ufw default allow outgoing
ufw allow 22/tcp
while read -r range; do
  [ -n "$range" ] && ufw allow proto tcp from "$range" to any port 80 comment cloudflare
done <<<"$ranges"
ufw --force enable
ufw status | tail -n +1 | head -5
echo "cloudflare-ufw: $(grep -c / <<<"$ranges") Cloudflare ranges allowed on 80"
