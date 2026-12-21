# uptime-monitor

Watches projects from outside their own servers. [Gatus](https://github.com/TwiN/gatus) checks each project's public
sites every minute and expects a heartbeat from its Alertmanager, and emails when either stops. nginx on this server
serves the status page over HTTPS, with a Let's Encrypt certificate that the `certbot` service renews.

## What it watches

Each project is one file in `config/projects/`, kept on the server and never tracked; `example.yaml.example` shows
the shape. Gatus merges every YAML file under `config/` with `00-base.yaml`, which holds storage, the status page
login, and alert emails over SMTP, through one SMTP credential (`SMTP_*` in `.env`).

A site is down after 3 failed checks in a row, and up again after 2 that succeed. A check fails on a status other
than `200`, a response slower than 5 seconds, or a certificate with 14 days or less left. A heartbeat alerts after 5
minutes without one.

Each public front end also has a `dev server` check every 5 minutes. It requests the path where a development server
would serve Vite's client script, and fails, after 2 checks in a row, when the answer is that script or a page that
loads it: a development server lets anyone who reaches it read files and run commands.

## Adding a project

1. **Config file:** copy `config/projects/example.yaml.example` to `config/projects/<project>.yaml` and set its
   `endpoints` and its `external-endpoints` heartbeat, all in its own `group`.
   - Top-level keys merge across files, so define shared values as anchors inside the lists, never as a new
     top-level key.
   - The heartbeat token is `${<PROJECT>_HEARTBEAT_TOKEN}`.
2. **Token:** add `<PROJECT>_HEARTBEAT_TOKEN` with a real value (`openssl rand -hex 32`) to the server's `.env`.
3. **Restart:** `docker compose up -d --force-recreate gatus`.
4. **Heartbeat:** set the project's Alertmanager to send its `Watchdog` heartbeat to
   `https://<STATUS_HOST>/api/v1/endpoints/<group>_prometheus-heartbeat/external?success=true` with the token as a
   bearer token.

## Deploying

The server needs Docker, and nothing listening on ports 80 and 443.

1. **DNS:** create an `A` record for the status page's host name, pointing to this server.
2. **Firewall:** run `sudo scripts/firewall.sh`, which allows SSH, HTTP and HTTPS only. nginx uses the host network, so
   `ufw` applies to it. A published Docker port would skip `ufw`.
3. **Files:** clone the repository to `/opt/uptime-monitor`, create `.env` from `.env.example`, and add each
   project's file to `config/projects/`.
4. **Certificate:** run `scripts/issue-certificate.sh` once, before the first start.
5. **Request logs (optional):** nginx logs one JSON line per request, without query strings. To send them to a log
   collector on this host, copy `compose.override.yml.example` to `compose.override.yml`: nginx then logs through
   Docker's `fluentd` driver to `127.0.0.1:24224`, asynchronously, so a stopped collector never blocks it.
6. **Start:** run `docker compose up -d --build`.
7. **Check:**
   - the status page asks for the login;
   - a push with the right token gets `200`, and a wrong one `401`.

## Rotating a heartbeat token

1. Change it in this server's `.env` and in the project's Alertmanager env.
2. Recreate both: here, `docker compose up -d --force-recreate gatus`.

Expect one missed-heartbeat email if the two restarts are more than 5 minutes apart.

## What isn't covered

- **Nothing watches this server.** Gatus emails on every change of state, so days without a single email are the
  only sign it's down.
