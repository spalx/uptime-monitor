#!/usr/bin/env bash
# Allows only SSH, HTTP and HTTPS in.
set -euo pipefail

ufw --force reset >/dev/null
ufw default deny incoming
ufw default allow outgoing
for port in 22 80 443; do
  ufw allow "$port/tcp"
done
ufw --force enable
ufw status
