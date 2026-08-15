#!/usr/bin/env bash
set -euo pipefail

if [[ -n "${BASE_URL+x}" ]]; then
  printf 'BASE_URL is no longer supported; use SMOKE_BASE_URL.\n' >&2
  exit 2
fi

base_url="${SMOKE_BASE_URL:-http://127.0.0.1:8080}"
require_headers="${REQUIRE_SECURITY_HEADERS:-0}"
require_health="${REQUIRE_HEALTHZ:-0}"
expected_robots_header="${EXPECTED_ROBOTS_HEADER:-noindex, nofollow}"
resolve_ip="${SMOKE_RESOLVE_IP:-}"
allow_public_dns="${ALLOW_PUBLIC_DNS:-0}"
tmp_dir="$(mktemp -d)"
trap 'rm -rf "${tmp_dir}"' EXIT

base_url="${base_url%/}"
if [[ ! "${base_url}" =~ ^(https?)://([A-Za-z0-9.-]+)(:([1-9][0-9]*))?$ ]]; then
  printf 'SMOKE_BASE_URL must be one HTTP(S) origin without a path: %s\n' \
    "${base_url}" >&2
  exit 2
fi

scheme="${BASH_REMATCH[1]}"
raw_smoke_host="${BASH_REMATCH[2]}"
explicit_port="${BASH_REMATCH[4]:-}"
if [[ "${raw_smoke_host}" == *. ]]; then
  printf 'SMOKE_BASE_URL hostname must not use a trailing dot.\n' >&2
  exit 2
fi
smoke_host="${raw_smoke_host,,}"
base_url="${scheme}://${smoke_host}"
if [[ -n "${explicit_port}" ]]; then
  base_url+=":${explicit_port}"
fi
if [[ "${allow_public_dns}" != "0" && "${allow_public_dns}" != "1" ]]; then
  printf 'ALLOW_PUBLIC_DNS must be 0 or 1.\n' >&2
  exit 2
fi
if [[ ( "${smoke_host}" == "xvirobotics.com" || \
        "${smoke_host}" == "www.xvirobotics.com" ) && \
      -z "${resolve_ip}" && "${allow_public_dns}" != "1" ]]; then
  printf 'Production hostname smoke requires SMOKE_RESOLVE_IP before DNS cutover.\n' >&2
  exit 2
fi
smoke_port="${explicit_port}"
if [[ -z "${smoke_port}" ]]; then
  if [[ "${scheme}" == "https" ]]; then
    smoke_port=443
  else
    smoke_port=80
  fi
fi

curl_common=(--fail --silent --show-error --location --max-time 20)
if [[ -n "${resolve_ip}" ]]; then
  if [[ ! "${resolve_ip}" =~ ^([0-9]{1,3}\.){3}[0-9]{1,3}$ ]]; then
    printf 'SMOKE_RESOLVE_IP must be an IPv4 address: %s\n' "${resolve_ip}" >&2
    exit 2
  fi
  IFS=. read -r octet1 octet2 octet3 octet4 <<<"${resolve_ip}"
  for octet in "${octet1}" "${octet2}" "${octet3}" "${octet4}"; do
    if (( 10#${octet} > 255 )); then
      printf 'SMOKE_RESOLVE_IP has an invalid IPv4 octet: %s\n' "${resolve_ip}" >&2
      exit 2
    fi
  done
  curl_common+=(--resolve "${smoke_host}:${smoke_port}:${resolve_ip}")
fi

curl "${curl_common[@]}" --dump-header "${tmp_dir}/headers" --output "${tmp_dir}/index.html" "${base_url}/"
tr -d '\r' <"${tmp_dir}/headers" >"${tmp_dir}/headers.clean"
grep -Fq '<title>XVI Robotics | Humanoid Foundation Model</title>' "${tmp_dir}/index.html"
grep -Fq 'href="careers.html"' "${tmp_dir}/index.html"
curl "${curl_common[@]}" --output "${tmp_dir}/careers.html" "${base_url}/careers.html"
grep -Fq '<title>Careers | XVI Robotics</title>' "${tmp_dir}/careers.html"
grep -Fq 'RSI 研究员' "${tmp_dir}/careers.html"

declare -A expected_titles=(
  [careers/rsi-researcher.html]='RSI Researcher | Careers | XVI Robotics'
  [careers/agent-infra.html]='Agent Infra Full-Stack Engineer (MetaBot) | Careers | XVI Robotics'
  [careers/vla-researcher.html]='VLA Full-Stack Researcher | Careers | XVI Robotics'
  [careers/ai-infra.html]='AI Infra Full-Stack Engineer (Training &amp; Inference) | Careers | XVI Robotics'
  [careers/robot-control.html]='Humanoid Control Engineer/Researcher | Careers | XVI Robotics'
  [careers/dream-architect.html]='Humanoid Dream Architect (Simulation &amp; Synthetic Data) | Careers | XVI Robotics'
)
for path in careers/rsi-researcher.html careers/agent-infra.html careers/vla-researcher.html careers/ai-infra.html careers/robot-control.html careers/dream-architect.html; do
  curl "${curl_common[@]}" --output "${tmp_dir}/$(basename "${path}")" "${base_url}/${path}"
  grep -Fq "<title>${expected_titles[${path}]}</title>" "${tmp_dir}/$(basename "${path}")"
  grep -Fq "<link rel=\"canonical\" href=\"https://xvirobotics.com/${path}\">" "${tmp_dir}/$(basename "${path}")"
  grep -Fq 'hr@xvirobotics.com' "${tmp_dir}/$(basename "${path}")"
done

for path in \
  assets/logo-white.png \
  vendor/three.module.min.js \
  vendor/h2.glb \
  moonbase-scene.js \
  robots.txt \
  sitemap.xml \
  version.json; do
  curl "${curl_common[@]}" --output /dev/null "${base_url}/${path}"
done

curl "${curl_common[@]}" --output "${tmp_dir}/version.json" "${base_url}/version.json"
grep -Eq '"commit":"[0-9a-f]{40}"' "${tmp_dir}/version.json"
grep -Eq '"dirty":(true|false)' "${tmp_dir}/version.json"

if [[ "${require_health}" == "1" ]]; then
  curl "${curl_common[@]}" --dump-header "${tmp_dir}/health.headers" \
    --output "${tmp_dir}/health.body" "${base_url}/healthz"
  test "$(cat "${tmp_dir}/health.body")" = "ok"
  tr -d '\r' <"${tmp_dir}/health.headers" >"${tmp_dir}/health.headers.clean"
fi

if [[ "${require_headers}" == "1" ]]; then
  grep -Eiq '^x-content-type-options: nosniff$' "${tmp_dir}/headers.clean"
  grep -Eiq '^x-frame-options: DENY$' "${tmp_dir}/headers.clean"
  grep -Eiq '^referrer-policy: strict-origin-when-cross-origin$' "${tmp_dir}/headers.clean"
  grep -Eiq '^content-security-policy:' "${tmp_dir}/headers.clean"
  grep -Eiq '^cache-control: public, max-age=0, must-revalidate$' "${tmp_dir}/headers.clean"
  grep -Fixq "X-Robots-Tag: ${expected_robots_header}" "${tmp_dir}/headers.clean"

  curl "${curl_common[@]}" --range 0-0 --dump-header "${tmp_dir}/glb.headers" \
    --output /dev/null "${base_url}/vendor/h2.glb"
  tr -d '\r' <"${tmp_dir}/glb.headers" >"${tmp_dir}/glb.headers.clean"
  grep -Eiq '^HTTP/[0-9.]+ 206([[:space:]]|$)' "${tmp_dir}/glb.headers.clean"
  grep -Eiq '^content-type: model/gltf-binary$' "${tmp_dir}/glb.headers.clean"
  grep -Eiq '^accept-ranges: bytes$' "${tmp_dir}/glb.headers.clean"
  grep -Eiq '^cache-control: public, max-age=0, must-revalidate$' "${tmp_dir}/glb.headers.clean"

  if [[ "${require_health}" == "1" ]]; then
    grep -Eiq '^cache-control: no-store$' "${tmp_dir}/health.headers.clean"
  fi
fi

printf 'smoke=PASS\n'
printf 'base_url=%s\n' "${base_url}"
if [[ -n "${resolve_ip}" ]]; then
  printf 'pinned_resolve=%s:%s:%s\n' "${smoke_host}" "${smoke_port}" "${resolve_ip}"
else
  printf 'pinned_resolve=none\n'
fi
