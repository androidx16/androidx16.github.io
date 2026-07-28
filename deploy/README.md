# Candidate host deployment

These files are inert repository templates. Applying them to an ECS host,
opening network ports, issuing certificates, or changing DNS requires the
`ops-engineer` review/implementation gate.

The intended release layout is:

```text
/srv/xvirobotics/releases/<git-sha>/
/srv/xvirobotics/current -> releases/<git-sha>/
/etc/xvirobotics/site.env
/etc/caddy/Caddyfile
/etc/systemd/system/caddy.service.d/xvirobotics.conf
```

Install `site.env` as `root:root` mode `0640` and the reviewed drop-in from
`deploy/caddy.service.d/override.conf` as `root:root` mode `0644` at the path
shown above. Then run `systemctl daemon-reload` and verify the binding with
`systemctl show caddy -p EnvironmentFiles`. Do not rely on variables exported
only in an interactive shell.

The staging contract is `deploy/site.env.example`. The production contract is
`deploy/site.env.production.example`; together with the reviewed pre-issued
site snippet, it deliberately keeps direct-IP health checks on HTTP, enables
HTTPS for apex/www, and sets
`ROBOTS_HEADER="index, follow"`. Do not enable the production contract until the
reviewed release, certificate/network, and DNS gates are approved.

For a DNS-01 pre-issued certificate, place the full chain at
`/etc/xvirobotics/tls/fullchain.pem` (`root:root`, mode `0644`) and its private
key at `/etc/xvirobotics/tls/privkey.pem` (`root:caddy`, mode `0640`) inside a
`root:caddy` mode `0750` directory. Install the exact reviewed content of
`deploy/tls/preissued.caddy.example` as
`/etc/caddy/xvirobotics-sites/preissued.caddy` (`root:root`, mode `0644`). The
`SITE_CONFIG_GLOB` import creates a separate apex/www TLS site using those files
and prevents automatic ACME. Its direct-IP block exposes only `/healthz`, sets
`X-Robots-Tag: noindex, nofollow`, and returns 404 for site payload paths; only
apex/www use `ROBOTS_HEADER="index, follow"` and the file server. Never store
certificate private keys in Git or the release directory.

Create and verify the protected paths explicitly before Caddy validation:

```bash
install -d -o root -g caddy -m 0750 \
  /etc/xvirobotics/tls /etc/caddy/xvirobotics-sites
install -o root -g root -m 0644 /secure/path/fullchain.pem \
  /etc/xvirobotics/tls/fullchain.pem
install -o root -g caddy -m 0640 /secure/path/privkey.pem \
  /etc/xvirobotics/tls/privkey.pem
install -o root -g root -m 0644 deploy/tls/preissued.caddy.example \
  /etc/caddy/xvirobotics-sites/preissued.caddy
runuser -u caddy -- test -x /etc/xvirobotics/tls
runuser -u caddy -- test -x /etc/caddy/xvirobotics-sites
runuser -u caddy -- test -r /etc/xvirobotics/tls/fullchain.pem
runuser -u caddy -- test -r /etc/xvirobotics/tls/privkey.pem
runuser -u caddy -- test -r /etc/caddy/xvirobotics-sites/preissued.caddy
```

Build a release from a clean reviewed commit with `scripts/build-site.sh`.
Verify `dist/SHA256SUMS`, copy
the directory into a SHA-named release directory, and atomically repoint the
`current` symlink. Keep at least the previous two releases. Validate and reload
Caddy only after the artifact is present:

```bash
set -a
. /etc/xvirobotics/site.env
set +a
caddy validate --config /etc/caddy/Caddyfile --adapter caddyfile
caddy adapt --config /etc/caddy/Caddyfile --adapter caddyfile --pretty
systemctl daemon-reload
systemctl show caddy -p EnvironmentFiles
systemctl restart caddy
systemctl is-active caddy
systemctl reload caddy

for smoke_base_url in https://xvirobotics.com https://www.xvirobotics.com; do
  REQUIRE_HEALTHZ=1 REQUIRE_SECURITY_HEADERS=1 \
    EXPECTED_ROBOTS_HEADER="index, follow" \
    SMOKE_RESOLVE_IP=115.190.204.37 SMOKE_BASE_URL="${smoke_base_url}" \
    /opt/xvirobotics/bin/smoke-site.sh
done
test "$(curl --fail --silent --show-error \
  http://115.190.204.37/healthz)" = "ok"
test "$(curl --silent --output /dev/null --write-out '%{http_code}' \
  http://115.190.204.37/)" = "404"
```

The production artifact does not include repository scripts. Install the
reviewed smoke script under `/opt/xvirobotics/bin` as an ops-owned executable.
Rollback is an atomic symlink change to a previously verified release followed
by a Caddy reload and the same smoke test. Do not remove GitHub Pages or its
`CNAME` during candidate validation.

Before production DNS mutation, verify the adapted config has apex/www HTTPS,
direct-IP health-only HTTP, the intended certificate mode, apex/www
`X-Robots-Tag: index, follow`, and direct-IP `noindex, nofollow`. The
`SMOKE_RESOLVE_IP` smoke above pins each `SMOKE_BASE_URL` hostname to the
candidate EIP; it must not resolve through current public DNS. After an approved
DNS cutover, set `ALLOW_PUBLIC_DNS=1` only when intentionally testing public DNS.
If validation, certificate
loading, or smoke fails, restore the prior `site.env`, TLS snippet directory,
release symlink, and Caddy config snapshot; reload and confirm the prior HTTP
candidate and GitHub Pages rollback path.
