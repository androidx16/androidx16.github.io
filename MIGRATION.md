# GitHub Pages to Volcengine Beijing ECS migration

Status: **candidate HTTP/network GO; ICP verified; reviewed footer release and production TLS/DNS cutover pending**
Owner: `website-owner`
Baseline date: 2026-07-17 (Asia/Shanghai)
Current gate date: 2026-07-28 (Asia/Shanghai)
Source repository: `https://github.com/xvirobotics/xvirobotics.github.io`
Baseline commit: `880719298c4a6f7f198aa02911135b32c8ab4abf`

This runbook preserves GitHub Pages as the live rollback path while a separate
Beijing ECS candidate is provisioned, deployed, and accepted. Nothing in this
repository buys cloud resources, changes DNS, issues a certificate, stops
GitHub Pages, or contains a credential.

## Decision and hard gates

Local audit, build, CI validation, deployment templates, and smoke checks may
proceed. Production remains NO-GO until all of the following are explicitly
approved and evidenced:

1. `ops-engineer` completed candidate deployment and HTTP/network acceptance
   under infra tasks `#20`, `#29`, and `#31`: exact release `7a72bcd3d4417de58440ad8ee09158577cbc7811`
   is active on ECS `i-yeqsu6835scva4gwonv3` / EIP `115.190.204.37`, with
   10 Mbps traffic billing, persistent BBR+fq, exact IP/apex/www Host routing,
   three full smokes, and Beijing/Shanghai/Guangzhou probes passing.
2. The exact quote, resource IDs, billing mode, bandwidth, owner, and expected
   recurring cost are frozen in the inventory below. Snapshots, a CLB, or any
   spend outside task `#20` require separate approval.
3. The ICP gate is verified: MIIT records `京ICP备2026046063号-1` for
   `xvirobotics.com`, entity `北京十六号机器人科技有限公司`, with audit/update time
   `2026-07-28 15:26:26`; the user confirmed Volcengine access filing approval.
   The reviewed release must display the filing number and link to
   `https://beian.miit.gov.cn/` before production cutover.
4. `code-reviewer` approves repository changes; `ops-engineer` approves or
   performs ECS, VPC, security group, EIP, DNS, TLS, Caddy, and systemd changes.
5. A candidate hostname/IP passes functional, security, performance, log,
   restart, certificate-loading/renewal, and rollback tests. The reviewed
   production environment contract sets `ROBOTS_HEADER="index, follow"`; the
   optional reviewed TLS snippet supports a DNS-01 pre-issued fullchain/key
   without invoking automatic ACME. Direct-IP production access is health-only,
   advertises `noindex, nofollow`, and does not serve site payloads.
6. Lead explicitly approves the production DNS cutover.

## Verified current state

### Repository and build architecture

The remote and local baseline both resolve to:

```text
880719298c4a6f7f198aa02911135b32c8ab4abf
```

The initial clone was verified clean before creating
`feat/beijing-ecs-migration`. The site is framework-free static content:

- `index.html` contains all page CSS and small inline behavior.
- `moonbase-scene.js` and `h2-robot.js` render the WebGL scene.
- Three.js, the GLB model, kinematics JSON, and logos are repository assets.
- There is no package manager, application server, database, or server-side
  state.
- `CNAME` maps GitHub Pages to `xvirobotics.com`.

The page currently depends on Google Fonts. This is not a correctness blocker
because system fallbacks are declared, but it is a mainland-China latency and
availability risk. Self-hosting reviewed font files is a follow-up performance
change, separate from the hosting cutover.

### Public HTTP, DNS, and TLS

Read-only checks on 2026-07-17 returned:

```text
https://xvirobotics.com/       HTTP/2 200, server GitHub.com, length 16875
http://xvirobotics.com/        HTTP/1.1 301 -> https://xvirobotics.com/
https://xvirobotics.github.io/ HTTP/2 301 -> https://xvirobotics.com/
```

The apex has four enabled A records with TTL 600:

| Record ID | Host/type | Current value |
| --- | --- | --- |
| `46874378` | `@ A` | `185.199.108.153` |
| `46874410` | `@ A` | `185.199.109.153` |
| `46874411` | `@ A` | `185.199.110.153` |
| `46874412` | `@ A` | `185.199.111.153` |
| `46874421` | `www CNAME` | `xvirobotics.github.io` |

Authoritative nameservers are `vip1.volcengine-dns.com` and
`vip2.volcengine-dns.com`. DNS zone ID is `215293`. Existing MX/TXT records are
unrelated to website routing and must be preserved exactly during cutover.

The current GitHub Pages certificate covers `xvirobotics.com` and
`www.xvirobotics.com`, negotiates TLS 1.3, and was observed valid from
2026-07-11 22:40:55 UTC through 2026-10-09 22:40:54 UTC. That certificate is
not exportable for the ECS candidate; the candidate needs its own certificate.

### Live Volcengine `cn-beijing` inventory

The initial inventory came from read-only Volcengine API calls. Infra task
`#20` then created the explicitly authorized candidate resources and verified
them by API readback and SSH. Credentials were read from the process
environment and were neither printed nor written.

| Kind | Resource ID | Name/status | Migration decision |
| --- | --- | --- | --- |
| ECS | `i-yeqsu6835scva4gwonv3` | `xvi-website-beijing-candidate`, `RUNNING`, zone a, `ecs.e-c1m1.large`, Ubuntu 22.04 image `image-yc0efhx6jv4qwlql1jmt`, PostPaid, deletion protection on | Dedicated candidate; approved only for dual-run validation |
| Volume | `vol-3x82trwrjr5j5qjgy6hq` | 40 GiB system disk, attached | Candidate system volume |
| Security group | `sg-iix5vsxjerr474o8ctrnpj4e` | public TCP 80/443; SSH only `101.47.14.142/32` | Dedicated candidate boundary |
| EIP | `eip-1eo2riovs6igw3pht2nc11spe` / `115.190.204.37` | `Attached`, `Normal`, 1 Mbps, traffic billing | Candidate-only public address; not a production DNS target without cutover approval |
| ECS | `i-yeq9xlanswwh2ypubg1e` | `feilian-vcpe-bj-01`, `RUNNING`, zone b | Reserved-purpose; do not use without owner approval |
| ECS | `i-yep493f8jk4c5qvqqm17` | `trna`, `RUNNING`, zone c | Reserved-purpose; do not use without owner approval |
| VPC | `vpc-1c18affsbkge85e8j70mfdxa1` | `VPC-c9UK`, `Available` | Reused for the candidate after ops review; workload isolation remains in the dedicated SG |
| Subnet | `subnet-w0bm9b809w5c865ykahh9ah8` | zone a, `Available` | Reused by the candidate after ops review |
| Subnet | `subnet-iiehkz0g883k74o8ctg91qte` | zone b, `Available` | Reuse only after ops review |
| Subnet | `subnet-2f899rd28msqo4f4pzzrfdbt4` | zone c, `Available` | Reuse only after ops review |
| EIP | `eip-1434ww1ychuyo4t2d6xlryrot` | `trna-eip`, `Attached` | Not available for the website |

The pre-existing security groups include `trna-ssh-public`
(`sg-w0foo81frfnk865yka60etbn`) and `feilian-vcpe-bj-private`
(`sg-2f8qcejlme8744f4pzzxrfvoe`). Their names indicate different workloads;
none was reused as the website security group. Task `#20` independently
verified root-key SSH, active SSH, completed cloud-init, network reachability,
and the 40 GiB root disk. The only degraded systemd unit was the non-critical
`console-setup.service`; Caddy and site files had not yet been deployed at that
checkpoint.

Verified quote components were CNY 0.0875/hour for ECS, CNY 0.084/hour for the
40 GiB disk, CNY 0.02/hour for the IP, and CNY 0.80/GB traffic. The conservative
fixed baseline is CNY 139.80/month plus traffic, remaining below the authorized
CNY 300 monthly-equivalent ceiling through roughly 200 GB/month.

### Local candidate verification

The resumed dirty working tree was tested on 2026-07-17 without committing or
publishing it. Release builds now fail closed on a dirty tree or a
`GITHUB_SHA`/HEAD mismatch. The evidence below used
`ALLOW_DIRTY_BUILD=1` only for candidate verification, and `version.json`
records `"dirty":true`; it cannot be mistaken for a release from baseline
commit `880719298c4a6f7f198aa02911135b32c8ab4abf`. A separate temporary clean
Git fixture proved the release path emits `"dirty":false`.

```text
validation=PASS
source_commit=880719298c4a6f7f198aa02911135b32c8ab4abf
git diff --check: PASS
bash -n scripts/*.sh: PASS
seo_metadata_parse=PASS
caddy validate: Valid configuration
SHA256SUMS: 16/16 payload files OK
smoke=PASS (health, security headers, noindex, no-cache, GLB MIME/range)
caddy_runtime_reload_smoke=PASS
candidate_reproducibility=PASS
dirty_refusal=PASS
sha_mismatch_refusal=PASS
source_subtree_refusal=PASS
existing_output_refusal=PASS
symlink_output_refusal=PASS
clean_release_build=PASS (build_dirty=false)
build_files=17
build_payload_files=16
build_payload_bytes=1953090
build_manifest_sha256=ca115e65ae37bc29a26fcca95b35dd53c6181b93120c726a56f061da95b731c2
```

The reproducible artifact digest is defined as
`sha256sum dist/SHA256SUMS`; `SHA256SUMS` contains the sorted path and SHA-256
for every payload file except the manifest itself. `build_payload_bytes` is
the sum of `stat -c %s` for those same 16 payload files, avoiding
filesystem-dependent directory accounting from `du`.

The evidence block above is the historical 2026-07-17 repository snapshot.
`shellcheck`, `actionlint`, and `tidy` were unavailable then, while the listed
fallback syntax and runtime checks passed. Tasks `#28`, `#29`, and `#31` later
closed desktop/mobile WebGL and accessibility checks, reboot persistence,
external performance, three-Host HTTP routing, and rollback for exact release
`7a72bcd3d4417de58440ad8ee09158577cbc7811`. Remaining gates are the reviewed
ICP/config release, production certificate loading/renewal, pinned-origin and
public HTTPS browser smoke, lead-approved DNS mutation, and 24-72 hour
post-cutover observation.

## Current and target architecture

```text
Current
Browser -> Volcengine DNS -> GitHub Pages/Fastly -> static repository content

Candidate dual-run
Browser -> staging hostname or reviewer hosts entry -> dedicated EIP
        -> dedicated website security group -> Caddy on Beijing ECS
        -> /srv/xvirobotics/current -> immutable SHA release

Production after approval
Browser -> Volcengine DNS -> dedicated EIP (or approved CLB) -> Caddy -> SHA release
                       rollback: restore GitHub Pages A/CNAME records (TTL 600)
```

The minimum-cost design is one dedicated ECS with one EIP. A CLB is optional,
not part of the initial request: it adds managed health checks and an easier
multi-instance path but also recurring cost and more configuration. Static
source remains in GitHub; the ECS stores only built artifacts and logs.

## Approved and selected candidate resources

Infra task `#20` authorized and provisioned the bounded candidate described
below. It does not authorize production DNS changes, GitHub Pages shutdown,
ICP assumptions, a CLB, or any resource whose monthly-equivalent quote would
exceed CNY 300. Ops reused the reviewed VPC and zone-a subnet, but did not reuse
either pre-existing ECS, the TRNA EIP, or workload security groups.

Selected resources and limits:

1. ECS `i-yeqsu6835scva4gwonv3`: zone a, `ecs.e-c1m1.large` (2 vCPU,
   2 GiB RAM), Ubuntu 22.04 image `image-yc0efhx6jv4qwlql1jmt`, PostPaid,
   deletion protection enabled.
2. System volume `vol-3x82trwrjr5j5qjgy6hq`: 40 GiB, attached to the
   candidate ECS.
3. Reused VPC `vpc-1c18affsbkge85e8j70mfdxa1` and zone-a subnet
   `subnet-w0bm9b809w5c865ykahh9ah8`.
4. Dedicated security group `sg-iix5vsxjerr474o8ctrnpj4e`: public TCP 80/443;
   SSH 22 restricted to `101.47.14.142/32`; no `0.0.0.0/0` SSH rule.
5. Dedicated EIP `eip-1eo2riovs6igw3pht2nc11spe` (`115.190.204.37`):
   attached, normal, 1 Mbps, traffic billing. It is not a production DNS target
   without the separate lead cutover approval.
6. Monitoring for HTTPS availability, certificate expiry, Caddy/systemd state,
   CPU, memory, disk, and bandwidth. Any snapshot remains a separately approved
   cost item.
7. Existing DNS zone `215293`; no new zone is required. A staging record and
   later changes to the five website routing records require separate approval.

Cost-sensitive items are the ECS charging mode, disk type/size, EIP billing
mode and peak, outbound traffic, snapshots, log retention, monitoring, and an
optional CLB. DNS already exists, Caddy is open source, and Let's Encrypt
certificates are free, but certificate automation still requires controlled
DNS/API or HTTP challenge access. The 2026-07-17 verified quote is CNY
0.0875/hour for ECS, CNY 0.084/hour for the volume, CNY 0.02/hour for the EIP,
and CNY 0.80/GB traffic: CNY 139.80/month fixed equivalent plus traffic, below
the CNY 300 ceiling through roughly 200 GB/month.

## Reproducible build and release contract

Run from a clean checkout of the approved commit:

```bash
scripts/validate-site.sh
SOURCE_DATE_EPOCH="$(git show -s --format=%ct HEAD)" scripts/build-site.sh
```

`dist/` is a whitelist-built static artifact. It includes `version.json` with
the source SHA and `SHA256SUMS` for every released file. It intentionally omits
the GitHub Pages `CNAME`, repository metadata, migration documents, scripts,
and deployment templates.

Releases on the host use immutable directories:

```text
/srv/xvirobotics/releases/<40-character-git-sha>/
/srv/xvirobotics/current -> releases/<40-character-git-sha>/
```

Deployment verifies checksums before an atomic symlink switch. Retain the
current and at least two previous releases. Never edit the active release in
place.

## CI/CD

`.github/workflows/validate.yml` performs static validation, a reproducible
build, and an HTTP smoke test for pull requests and `main`. It has read-only
repository permission and performs no deployment.

After a candidate host is approved, deployment automation should be a separate
protected GitHub Environment with a required human approver. Use a dedicated,
non-root deploy principal, a pinned SSH host key, an encrypted private key or
short-lived identity, and no cloud API credentials in the repository. The job
must upload one SHA-addressed artifact, verify `SHA256SUMS`, switch the symlink,
reload Caddy, run `scripts/smoke-site.sh`, and automatically restore the prior
symlink if smoke fails.

Do not couple validation success to production cutover. DNS remains an explicit
lead/ops action after candidate acceptance.

## Caddy, TLS, and systemd

`deploy/Caddyfile` defaults to `http://127.0.0.1:8080` so it is safe to validate
locally. On the candidate host, `/etc/xvirobotics/site.env` supplies the
approved hostname, release root, loopback admin address, and staging robots
policy. The reviewed systemd drop-in at
`deploy/caddy.service.d/override.conf` loads that file for the packaged Caddy
unit; an interactive shell export is not the daemon contract. The
configuration enables gzip/zstd, structured access logs, mandatory
revalidation for non-fingerprinted assets, a `/healthz` endpoint, staging
`noindex`, TLS-only HSTS, and baseline browser security headers.

Use the distribution Caddy systemd unit. `ops-engineer` owns package install,
file ownership, environment loading, systemd hardening, firewall rules,
certificate storage, log rotation, and restart policy. Required checks:

```bash
caddy validate --config /etc/caddy/Caddyfile --adapter caddyfile
systemctl show caddy -p EnvironmentFiles
systemctl is-enabled caddy
systemctl is-active caddy
journalctl -u caddy --since '-10 min' --no-pager
```

For TLS, first prove the candidate on a non-production hostname. Before apex
cutover, pre-issue the apex/www certificate through an ops-controlled DNS-01
flow with least-privilege Volcengine DNS credentials, or document and rehearse
the approved alternative. Validate automated renewal and alert at 21 days
remaining. Do not copy GitHub's certificate or store ACME credentials in Git.

## Security and compliance controls

- Preserve all unrelated DNS MX/TXT records.
- Use a dedicated ECS/security group/EIP; do not co-host on Feilian vCPE or
  TRNA merely because those instances are running.
- Disable password and root SSH login; allow only the reviewed access path.
- Run Caddy as its package-managed unprivileged service user.
- Keep secrets only in root-readable host files or the protected CI secret
  store. Never put them in `site.env.example`, Git, logs, or `version.json`.
- Apply unattended security updates under an ops-defined maintenance window
  and monitor reboot requirements.
- Preserve the verified ICP number and MIIT link in every production release;
  separately confirm whether public-security registration becomes applicable
  after production launch.
- Retain Caddy access/error logs for an approved period with size limits and no
  request-body logging.
- Treat the public `version.json` source SHA as intentional operational
  metadata; remove it only if security review requires opaque release IDs.

The current page contains inline script/style, so the initial CSP includes
`'unsafe-inline'`. Removing that requires extracting inline code or adding
reviewed hashes/nonces and should be tracked as a separate hardening change.

## Monitoring and acceptance

Minimum monitors after candidate deployment:

| Monitor | Initial threshold |
| --- | --- |
| HTTPS root | 200 and expected page title every 60 seconds |
| `/healthz` | 200 body `ok` every 60 seconds |
| Certificate | alert with fewer than 21 days remaining |
| Caddy service | alert when inactive/restarting |
| Disk | warn at 70%, critical at 85% |
| CPU/memory | sustained saturation for 10 minutes |
| External latency | alert on 5-minute p95 regression from accepted baseline |
| HTTP errors | alert on sustained 5xx or a sudden 404 increase |

Candidate acceptance requires:

1. `scripts/smoke-site.sh` passes with `REQUIRE_HEALTHZ=1` and
   `REQUIRE_SECURITY_HEADERS=1`.
2. Desktop/mobile checks cover English/Chinese switching, WebGL success,
   reduced-motion behavior, keyboard focus, mail links, and static fallback
   with WebGL disabled.
3. Asset MIME types, compression, caching, and range requests for `h2.glb` are
   correct.
4. Caddy survives reboot and reload; renewal dry-run succeeds; logs and alerts
   are visible.
5. The candidate is observed for at least 24 hours without unexplained 5xx,
   restart loops, disk growth, or certificate errors.
6. Rollback to the previous SHA release is timed and passes smoke.

## Phased cutover and rollback

### Phase 0: baseline and local preparation

Complete repository audit, build, CI, Caddy validation, and local smoke. No
cloud mutation.

### Phase 1: candidate infrastructure

Under the bounded authorization in infra task `#20`, `ops-engineer` has
provisioned and verified the dedicated ECS, SG, and EIP on the reviewed reused
VPC/subnet path. Deploy by direct IP/hosts entry for restricted
HTTP checks, then add a staging DNS/TLS name only after its explicit approval.
GitHub Pages remains production.

### Phase 2: candidate acceptance

HTTP Host routing, reboot persistence, rollback, performance checks, three full
smokes, and multi-region probes have passed for the exact candidate. Production
TLS issuance/renewal and final apex/www browser acceptance remain Phase 3 gates;
pre-DNS smokes must pin both hostnames to `115.190.204.37` rather than follow
current public DNS to GitHub Pages.

### Phase 3: production DNS cutover

With lead approval, atomically replace only the four apex A records and the
`www` CNAME with the approved production target. Preserve record IDs/values in
the change ticket. TTL is already 600, so no unapproved pre-change is needed.
Continue probing both the new origin and GitHub Pages during propagation.

### Phase 4: rollback if any gate fails

Restore the exact previous records:

```text
@ A 185.199.108.153
@ A 185.199.109.153
@ A 185.199.110.153
@ A 185.199.111.153
www CNAME xvirobotics.github.io
TTL 600
```

Confirm public resolvers and HTTPS from multiple networks. Do not stop the ECS
during incident diagnosis, because it contains logs. Do not disable GitHub
Pages or remove `CNAME` until a later, separately approved decommission review.

## Open blockers and owners

| Blocker | Owner | Evidence needed |
| --- | --- | --- |
| ICP footer change not yet reviewed/released | website owner + reviewer | Code-reviewer GO, clean commit, reproducible manifest |
| Production TLS loading/renewal and final browser acceptance incomplete | ops + website owner | Pre-issued fullchain/key or approved automatic ACME path, HTTPS smoke, renewal check, visual/WebGL/accessibility results |
| Post-cutover 24-72 hour observation incomplete | ops + website owner | HTTPS/health/error/performance monitoring and rollback readiness |
| Production DNS cutover not approved | lead | Explicit change-window approval |
| Google Fonts mainland dependency | website owner + reviewer | Self-hosted licensed fonts or accepted fallback risk |

Until the footer release passes independent review and the lead accepts the
production checklist, the correct verdict remains **HOLD for mutation**. The
candidate and compliance gates are otherwise **GO**; actual TLS/DNS changes
remain `ops-engineer`-owned.
