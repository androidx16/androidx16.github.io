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
systemctl daemon-reload
systemctl show caddy -p EnvironmentFiles
systemctl restart caddy
systemctl is-active caddy
systemctl reload caddy
REQUIRE_HEALTHZ=1 REQUIRE_SECURITY_HEADERS=1 \
  BASE_URL="https://${SITE_ADDRESS}" /opt/xvirobotics/bin/smoke-site.sh
```

The production artifact does not include repository scripts. Install the
reviewed smoke script under `/opt/xvirobotics/bin` as an ops-owned executable.
Rollback is an atomic symlink change to a previously verified release followed
by a Caddy reload and the same smoke test. Do not remove GitHub Pages or its
`CNAME` during candidate validation.
