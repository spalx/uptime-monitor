# uptime-monitor

Watches projects from outside their own servers. [Gatus](https://github.com/TwiN/gatus) checks each project's public
sites every minute and expects a heartbeat from its Alertmanager, and emails when either stops. Cloudflare serves it
over HTTPS ("Flexible" mode), and reaches nginx on this server over HTTP.

## What it watches

Each project is one file in `config/projects/`, kept on the server and never tracked; `example.yaml.example` shows
the shape. Gatus merges every YAML file under `config/` with `00-base.yaml`, which holds storage, the status page
login, and alert emails over SMTP, through one SMTP credential (`SMTP_*` in `.env`).

A site is down after 3 failed checks in a row, and up again after 2 that succeed. A check fails on a status other
than `200`, a response slower than 5 seconds, or a certificate with 14 days or less left. A heartbeat alerts after 5
minutes without one.

## Adding a project

1. **Config file:** copy `config/projects/example.yaml.example` to `config/projects/<project>.yaml` and set its
   `endpoints` and its `external-endpoints` heartbeat, all in its own `group`.
   - Top-level keys merge across files, so define shared values as anchors inside the lists, never as a new
     top-level key.
   - The heartbeat token is `${<PROJECT>_HEARTBEAT_TOKEN}`.
2. **Token:** add `<PROJECT>_HEARTBEAT_TOKEN` with a real value (`openssl rand -hex 32`) to the server's `.env`.
3. **Subdomain, if it has its own:** create a proxied DNS record in Cloudflare pointing to this server.
4. **Restart:** `docker compose up -d --force-recreate gatus`.
5. **Heartbeat:** set the project's Alertmanager to send its `Watchdog` heartbeat to
   `https://<subdomain>/api/v1/endpoints/<group>_prometheus-heartbeat/external?success=true` with the token as a
   bearer token.

## Deploying

The server needs Docker, and nothing listening on port 80.

1. **Firewall:** run `sudo scripts/cloudflare-ufw.sh`, which allows SSH, and port 80 from Cloudflare only.
   - nginx uses the host network, so `ufw` applies to it. A published Docker port would skip `ufw`.
   - Rerun the script when Cloudflare changes its ranges.
2. **Files:** clone the repository to `/opt/uptime-monitor`, create `.env` from `.env.example`, and add each
   project's file to `config/projects/`.
3. **Start:** run `docker compose up -d --build`.
4. **Cloudflare:** keep the record proxied. nginx redirects any request that reached Cloudflare over plain HTTP.
5. **Check:**
   - the status page asks for the login;
   - a push with the right token gets `200`, and a wrong one `401`.

If Cloudflare's Bot Fight Mode is on for the zone, add a WAF skip rule for `/api/v1/endpoints/*/external`, so
heartbeats aren't challenged.

## Rotating a heartbeat token

1. Change it in this server's `.env` and in the project's Alertmanager env.
2. Recreate both: here, `docker compose up -d --force-recreate gatus`.

Expect one missed-heartbeat email if the two restarts are more than 5 minutes apart.

## What isn't covered

- **The Cloudflare-to-server leg is plain HTTP**, so heartbeat tokens cross it unencrypted. Setting "Full
  (strict)" for these subdomains only, with a Configuration Rule and an Origin Certificate, would close that gap.
- **Nothing watches this server.** Gatus emails on every change of state, so days without a single email are the
  only sign it's down.
