#!/usr/bin/env bash
# Issues the status page's first Let's Encrypt certificate, for STATUS_HOST in .env. Run it once, with nothing
# listening on port 80, since it answers the challenge there itself. The certbot service renews it from then on.
# It registers without an email address and accepts Let's Encrypt's terms.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

host="$(sed -n 's/^STATUS_HOST=//p' .env)"
: "${host:?set STATUS_HOST in .env}"

docker volume create uptime-monitor-letsencrypt >/dev/null
docker run --rm --network host -v uptime-monitor-letsencrypt:/etc/letsencrypt certbot/certbot:v5.11.0 \
  certonly --standalone --non-interactive --agree-tos --register-unsafely-without-email \
  --cert-name status -d "$host"
