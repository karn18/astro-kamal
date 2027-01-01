# Astro Kamal

This project is an Astro server application deployed to a Linux host with
[Kamal](https://kamal-deploy.org/) and `kamal-proxy`.

## Stack

- Astro 7
- Astro Node adapter in standalone mode
- Tailwind CSS 4
- pnpm
- Node.js 24
- Kamal 2
- Docker

## Prerequisites

Install the following locally:

- Docker
- Ruby and Kamal 2.12 or newer
- pnpm
- SSH access to a Linux server

Install Kamal when it is not already available:

```bash
gem install kamal
```

The deployment server must allow SSH, HTTP on port 80, and HTTPS on port 443.

## Configure the deployment

Update [config/deploy.yml](config/deploy.yml) for your infrastructure:

- `service`: a unique name for the application
- `image`: the registry and image name
- `servers.web`: the deployment server IP address or hostname
- `registry.username`: the registry username
- `builder.arch`: the server CPU architecture

The registry password is stored in [Doppler](https://docs.doppler.com/) and is
not committed to the repository. For the current GitHub Container Registry setup, store
`KAMAL_REGISTRY_PASSWORD` in a Doppler project/config as a GitHub personal
access token with `write:packages` permission.

Fetch `KAMAL_REGISTRY_PASSWORD` directly from the Doppler
`astro-kamal/prd` project/config using Kamal's secrets adapter:

```bash
SECRETS=$(kamal secrets fetch --adapter doppler --from astro-kamal/prd KAMAL_REGISTRY_PASSWORD)
KAMAL_REGISTRY_PASSWORD=$(kamal secrets extract KAMAL_REGISTRY_PASSWORD "$SECRETS")
```

Kamal reads the extracted environment variable during deployment and does not
require a committed secrets file.

See the [Kamal secrets documentation](https://kamal-deploy.org/docs/commands/secrets/)
for supported secret adapters and commands.

For a domain and automatic HTTPS, add it to `config/deploy.yml`:

```yaml
proxy:
  host: app.example.com
  ssl: true
  app_port: 3000
  healthcheck:
    interval: 3
    path: /health
    timeout: 3
```

The DNS A record for `app.example.com` must point to the deployment server.
If you do not have a domain yet, Kamal can still route to the server IP.

For a different registry, set `registry.server` and configure the matching
secret name:

```yaml
registry:
  server: ghcr.io
  username: your-github-username
  password:
    - KAMAL_REGISTRY_PASSWORD
```

## Local development

```bash
pnpm install
pnpm dev
```

Astro starts a local development server. Build and run the production server
with:

```bash
pnpm build
HOST=0.0.0.0 PORT=3000 node dist/server/entry.mjs
```

The health endpoint is available at `http://localhost:3000/health`.

## Deploy

Initialize the server with Kamal before the first application deployment:

```bash
kamal setup
```

Deploy application updates with:

```bash
kamal deploy
```

If a deployment reuses an old Dockerfile or fails in a cached dependency
stage, rebuild without Docker's cache:

```bash
kamal deploy --no-cache
```

Common operations:

```bash
kamal app logs
kamal app details
kamal proxy reboot
kamal app restart
```

Run `kamal help` for the complete command reference.

## Verify the deployment

Check the application containers and Kamal proxy:

```bash
kamal app details
kamal app logs
kamal proxy details
```

Verify the health endpoint through the server:

```bash
curl --fail --show-error http://203.172.89.245/health
```

When DNS and HTTPS are configured, also verify the public hostname:

```bash
curl --fail --show-error https://demo.karn.work/health
```

Both requests should return the page containing `Status: OK`.

To test the container directly on the deployment server:

```bash
kamal app exec --reuse 'curl --fail --silent http://localhost:3000/health'
```

Useful live-log commands are:

```bash
kamal app logs --follow
kamal proxy logs --follow
```

If a check fails:

```bash
kamal config
ssh dev@203.172.89.245
```

- Confirm `kamal config` shows the correct server and `user: dev`.
- Confirm port 22 SSH access works with `dev@203.172.89.245`.
- Confirm DNS points `demo.karn.work` to `203.172.89.245`.
- If HTTP returns 404, inspect `kamal proxy logs` and `kamal app logs`.
- If HTTPS fails, add the `host` and `ssl: true` settings in `config/deploy.yml`,
  then run `kamal deploy`.
