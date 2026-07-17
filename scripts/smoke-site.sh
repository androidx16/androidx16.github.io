#!/usr/bin/env bash
set -euo pipefail

base_url="${BASE_URL:-http://127.0.0.1:8080}"
require_headers="${REQUIRE_SECURITY_HEADERS:-0}"
require_health="${REQUIRE_HEALTHZ:-0}"
expected_robots_header="${EXPECTED_ROBOTS_HEADER:-noindex, nofollow}"
tmp_dir="$(mktemp -d)"
trap 'rm -rf "${tmp_dir}"' EXIT

curl_common=(--fail --silent --show-error --location --max-time 20)
curl "${curl_common[@]}" --dump-header "${tmp_dir}/headers" --output "${tmp_dir}/index.html" "${base_url}/"
tr -d '\r' <"${tmp_dir}/headers" >"${tmp_dir}/headers.clean"
grep -Fq '<title>XVI Robotics | Humanoid Foundation Model</title>' "${tmp_dir}/index.html"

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
