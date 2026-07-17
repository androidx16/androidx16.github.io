#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "${repo_root}"

required=(
  index.html
  h2-robot.js
  moonbase-scene.js
  robots.txt
  sitemap.xml
  deploy/Caddyfile
  deploy/site.env.example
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
grep -Fq 'EnvironmentFile=/etc/xvirobotics/site.env' deploy/caddy.service.d/override.conf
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
