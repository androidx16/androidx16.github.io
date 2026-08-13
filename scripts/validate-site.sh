#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "${repo_root}"

required=(
  index.html
  careers.html
  h2-robot.js
  moonbase-scene.js
  robots.txt
  sitemap.xml
  careers/rsi-researcher.html
  careers/agent-infra.html
  careers/vla-researcher.html
  careers/ai-infra.html
  careers/robot-control.html
  careers/job.css
  deploy/Caddyfile
  deploy/site.env.example
  deploy/site.env.production.example
  deploy/tls/preissued.caddy.example
  deploy/caddy.service.d/override.conf
  assets/logo-white.png
  assets/logo-color.png
  vendor/h2.glb
  vendor/h2-kinematics.json
  vendor/three.module.min.js
)
for path in "${required[@]}"; do
  test -s "${path}" || { printf 'missing_or_empty=%s\n' "${path}" >&2; exit 1; }
done

if find . -path ./.git -prune -o -type l -print -quit | grep -q .; then
  printf 'Symlinks are not allowed in the site source.\n' >&2
  exit 1
fi

grep -Fq '<link rel="canonical" href="https://xvirobotics.com/">' index.html
grep -Fq '<meta name="description"' index.html
grep -Fq 'https://xvirobotics.com/sitemap.xml' robots.txt
grep -Fq '<loc>https://xvirobotics.com/</loc>' sitemap.xml
grep -Fq '<link rel="canonical" href="https://xvirobotics.com/careers.html">' careers.html
grep -Fq 'hr@xvirobotics.com' careers.html
grep -Fq 'careers.html' index.html
grep -Fq '<loc>https://xvirobotics.com/careers.html</loc>' sitemap.xml
python3 scripts/check-recruiting-content.py
python3 - <<'PY'
import importlib.util
import tempfile
from pathlib import Path

checker_path = Path("scripts/check-recruiting-content.py")
spec = importlib.util.spec_from_file_location("check_recruiting_content", checker_path)
assert spec and spec.loader
checker = importlib.util.module_from_spec(spec)
spec.loader.exec_module(checker)
intro, jobs, global_sections = checker.parse_sections(checker.SOURCE.read_text().splitlines())


def assert_mutation_fails(original: Path, needle: str, replacement: str, expected, label: str) -> None:
    mutated = original.read_text().replace(needle, replacement, 1)
    with tempfile.NamedTemporaryFile("w", encoding="utf-8") as handle:
        handle.write(mutated)
        handle.flush()
        try:
            checker.assert_page_elements(Path(handle.name), expected, label)
        except AssertionError:
            return
    raise AssertionError(f"checker accepted {label} mutation")


assert_mutation_fails(
    Path("careers.html"),
    "<h2>岗位协作关系</h2>",
    "<h2>岗位协作关系（篡改）</h2>",
    checker.expected_overview_elements(intro, global_sections),
    "overview h2",
)
first_job = jobs[0]
sections = first_job["sections"]
assert isinstance(sections, dict)
assert_mutation_fails(
    Path(f"careers/{checker.JOB_SLUGS[str(first_job['title'])]}.html"),
    "<h3>岗位使命</h3>",
    "<h3>岗位使命（篡改）</h3>",
    checker.expected_job_elements(str(first_job["title"]), sections),
    "detail h3",
)
print("recruiting_heading_negative_mutations=PASS")
PY
for path in careers/rsi-researcher.html careers/agent-infra.html careers/vla-researcher.html careers/ai-infra.html careers/robot-control.html; do
  grep -Fq "href=\"${path}\"" careers.html
  grep -Fq 'hr@xvirobotics.com' "${path}"
  grep -Fq '岗位使命' "${path}"
  grep -Eq '岗位职责|工作职责|你将负责' "${path}"
  grep -Eq '任职要求|我们希望你' "${path}"
  grep -Fq '<a class="icp-link" href="https://beian.miit.gov.cn/" target="_blank" rel="noopener noreferrer">京ICP备2026046063号-1</a>' "${path}"
  grep -Fq '<span data-zh>联系我们' "${path}"
  grep -Fq "<loc>https://xvirobotics.com/${path}</loc>" sitemap.xml
done
grep -Fq '<span data-zh>发送申请邮件 →' careers.html
grep -Fq 'EnvironmentFile=/etc/xvirobotics/site.env' deploy/caddy.service.d/override.conf
grep -Fq '@revalidate path / /index.html /*.js /*.jpg /assets/* /vendor/* /careers.html /careers/* /robots.txt /sitemap.xml /version.json' deploy/Caddyfile
grep -Fq 'SMOKE_RESOLVE_IP=115.190.204.37 SMOKE_BASE_URL="${smoke_base_url}"' deploy/README.md
grep -Fq 'install -d -o root -g caddy -m 0750 \' deploy/README.md
grep -Fq '/etc/xvirobotics/tls /etc/caddy/xvirobotics-sites' deploy/README.md
grep -Fq 'runuser -u caddy -- test -x /etc/caddy/xvirobotics-sites' deploy/README.md
grep -Fq 'runuser -u caddy -- test -r /etc/caddy/xvirobotics-sites/preissued.caddy' deploy/README.md

expect_smoke_rc2() {
  local label="$1"
  shift
  set +e
  env "$@" scripts/smoke-site.sh >/dev/null 2>&1
  local rc=$?
  set -e
  if [[ "${rc}" -ne 2 ]]; then
    printf 'Smoke negative did not fail locally with rc=2: %s rc=%s\n' \
      "${label}" "${rc}" >&2
    exit 1
  fi
}

expect_smoke_rc2 scheme_doubling \
  SMOKE_BASE_URL=https://http://115.190.204.37
expect_smoke_rc2 unpinned_canonical \
  SMOKE_BASE_URL=https://xvirobotics.com
expect_smoke_rc2 unpinned_uppercase \
  SMOKE_BASE_URL=https://XVIROBOTICS.COM
expect_smoke_rc2 trailing_dot \
  SMOKE_BASE_URL=https://xvirobotics.com.
expect_smoke_rc2 legacy_base_url \
  BASE_URL=http://127.0.0.1:8080
printf 'smoke_scheme_doubling_negative=PASS\n'
printf 'smoke_unpinned_production_negative=PASS\n'
printf 'smoke_dns_equivalent_negative=PASS\n'
printf 'smoke_legacy_base_url_negative=PASS\n'

python3 - <<'PY'
from pathlib import Path


def active_lines(source):
    """Return stripped, non-empty, non-comment lines."""
    return [
        line.strip()
        for line in source.splitlines()
        if line.strip() and not line.lstrip().startswith("#")
    ]


def exact_env_contract(source, expected_lines):
    """Require each expected env key once, with its exact reviewed value."""
    lines = active_lines(source)
    for expected in expected_lines:
        key = expected.split("=", 1)[0]
        definitions = [line for line in lines if line.split("=", 1)[0] == key]
        if definitions != [expected]:
            return False
    return True


def exact_caddy_contract(source, expected_lines):
    """Require each reviewed directive as exactly one active line."""
    lines = active_lines(source)
    return all(lines.count(expected) == 1 for expected in expected_lines)


def remove_exact_line(source, target):
    return "\n".join(line for line in source.splitlines() if line.strip() != target)


def comment_exact_line(source, target):
    return source.replace(target, f"# {target}", 1)


staging_path = Path("deploy/site.env.example")
production_path = Path("deploy/site.env.production.example")
caddy_path = Path("deploy/Caddyfile")
preissued_path = Path("deploy/tls/preissued.caddy.example")

staging_source = staging_path.read_text()
production_source = production_path.read_text()
caddy_source = caddy_path.read_text()
preissued_source = preissued_path.read_text()

staging_expected = (
    "SITE_ADDRESS=staging.xvirobotics.com",
    "SITE_ROOT=/srv/xvirobotics/current",
    "CADDY_ADMIN=127.0.0.1:2019",
    'ROBOTS_HEADER="noindex, nofollow"',
    "SITE_CONFIG_GLOB=/etc/caddy/xvirobotics-sites/*.caddy",
)
production_expected = (
    "SITE_ADDRESS=http://127.0.0.1:8080",
    "SITE_ROOT=/srv/xvirobotics/current",
    "CADDY_ADMIN=127.0.0.1:2019",
    'ROBOTS_HEADER="index, follow"',
    "SITE_CONFIG_GLOB=/etc/caddy/xvirobotics-sites/*.caddy",
    "HEALTH_SITE_ADDRESS=http://115.190.204.37",
    'TLS_SITE_ADDRESS="xvirobotics.com, www.xvirobotics.com"',
    "TLS_CERT_FILE=/etc/xvirobotics/tls/fullchain.pem",
    "TLS_KEY_FILE=/etc/xvirobotics/tls/privkey.pem",
)
caddy_expected = (
    "import {$SITE_CONFIG_GLOB:/etc/caddy/xvirobotics-sites/*.caddy}",
)
preissued_expected = (
    '{$HEALTH_SITE_ADDRESS:http://115.190.204.37} {',
    'X-Robots-Tag "noindex, nofollow"',
    'respond "not found" 404',
    '{$TLS_SITE_ADDRESS:xvirobotics.com, www.xvirobotics.com} {',
    "import xvirobotics_site",
    "tls {$TLS_CERT_FILE:/etc/xvirobotics/tls/fullchain.pem} "
    "{$TLS_KEY_FILE:/etc/xvirobotics/tls/privkey.pem}",
)

assert exact_env_contract(staging_source, staging_expected)
assert exact_env_contract(production_source, production_expected)
assert exact_caddy_contract(caddy_source, caddy_expected)
assert exact_caddy_contract(preissued_source, preissued_expected)

# Renamed, commented, missing, and duplicate definitions must all fail closed.
for target in (production_expected[0], production_expected[3]):
    renamed = production_source.replace(target, f"NOT_{target}", 1)
    commented = comment_exact_line(production_source, target)
    missing = remove_exact_line(production_source, target)
    duplicated = production_source + f"\n{target}\n"
    assert not exact_env_contract(renamed, production_expected)
    assert not exact_env_contract(commented, production_expected)
    assert not exact_env_contract(missing, production_expected)
    assert not exact_env_contract(duplicated, production_expected)

for source, expected_lines in (
    (caddy_source, caddy_expected),
    (preissued_source, preissued_expected),
):
    for target in expected_lines:
        renamed = source.replace(target, f"NOT_{target}", 1)
        commented = comment_exact_line(source, target)
        missing = remove_exact_line(source, target)
        duplicated = source + f"\n{target}\n"
        assert not exact_caddy_contract(renamed, expected_lines)
        assert not exact_caddy_contract(commented, expected_lines)
        assert not exact_caddy_contract(missing, expected_lines)
        assert not exact_caddy_contract(duplicated, expected_lines)

print("env_contract_exact_unique=PASS")
print("env_negative_mutations=PASS")
print("caddy_contract_exact_unique=PASS")
print("caddy_negative_mutations=PASS")
PY

python3 - <<'PY'
from html.parser import HTMLParser
from pathlib import Path

FILING_TEXT = "京ICP备2026046063号-1"
FILING_URL = "https://beian.miit.gov.cn/"


class FilingParser(HTMLParser):
    def __init__(self):
        super().__init__()
        self.footer_depth = 0
        self.current_link = None
        self.links = []

    def handle_starttag(self, tag, attrs):
        attributes = dict(attrs)
        if tag == "footer":
            self.footer_depth += 1
        if tag == "a" and self.footer_depth:
            self.current_link = {**attributes, "text": ""}

    def handle_data(self, data):
        if self.current_link is not None:
            self.current_link["text"] += data

    def handle_endtag(self, tag):
        if tag == "a" and self.current_link is not None:
            self.links.append(self.current_link)
            self.current_link = None
        if tag == "footer" and self.footer_depth:
            self.footer_depth -= 1


def filing_contract_passes(markup):
    parser = FilingParser()
    parser.feed(markup)
    matches = [link for link in parser.links if link["text"].strip() == FILING_TEXT]
    if len(matches) != 1:
        return False
    link = matches[0]
    return (
        "icp-link" in link.get("class", "").split()
        and link.get("href") == FILING_URL
        and link.get("target") == "_blank"
        and set(link.get("rel", "").split()) == {"noopener", "noreferrer"}
    )


html_pages = [Path("index.html"), Path("careers.html")]
anchor = (
    '<a class="icp-link" href="https://beian.miit.gov.cn/" target="_blank" '
    'rel="noopener noreferrer">京ICP备2026046063号-1</a>'
)
for page in html_pages:
    source = page.read_text()
    assert anchor in source, page
    assert filing_contract_passes(source), page
    # Negative mutations must not satisfy the contract.
    assert not filing_contract_passes(source.replace(' target="_blank"', "", 1)), page
    assert not filing_contract_passes(source.replace(' rel="noopener noreferrer"', "", 1)), page
    assert not filing_contract_passes(source.replace(anchor, f"<!-- {anchor} -->", 1)), page
    assert not filing_contract_passes(source.replace(anchor, "", 1) + anchor), page
print("icp_footer_contract_pages=PASS")
print("icp_footer_negative_mutations_pages=PASS")
PY

python3 -m json.tool vendor/h2-kinematics.json >/dev/null
node --check h2-robot.js
node --check moonbase-scene.js

if rg -ni --hidden -g '!.git/**' -g '!scripts/validate-site.sh' \
  -- '-----BEGIN (RSA |EC |OPENSSH )?PRIVATE KEY-----|(VOLC_SECRET_KEY|AWS_SECRET_ACCESS_KEY|LARK_APP_SECRET|FEISHU_APP_SECRET|CLIENT_SECRET|API_KEY)[[:space:]]*[:=][[:space:]]*"?[[:alnum:]_./+=-]{12,}|gh[pousr]_[A-Za-z0-9]{36,}|github_pat_[A-Za-z0-9_]{50,}|AKLT[A-Za-z0-9]{16,}' .; then
  printf 'Potential secret material found.\n' >&2
  exit 1
fi

printf 'validation=PASS\n'
printf 'source_commit=%s\n' "$(git rev-parse HEAD)"
