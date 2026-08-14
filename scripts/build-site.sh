#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
requested_output="${1:-${repo_root}/dist}"

if [[ -L "${requested_output}" ]]; then
  printf 'Refusing symlink output directory: %s\n' "${requested_output}" >&2
  exit 2
fi

output_dir="$(realpath -m -- "${requested_output}")"
default_output="$(realpath -m -- "${repo_root}/dist")"

head_commit="$(git -C "${repo_root}" rev-parse HEAD)"
commit="${GITHUB_SHA:-${head_commit}}"
if [[ ! "${commit}" =~ ^[0-9a-f]{40}$ ]]; then
  printf 'Invalid commit SHA: %s\n' "${commit}" >&2
  exit 2
fi
if [[ "${commit}" != "${head_commit}" ]]; then
  printf 'Refusing source/commit mismatch: HEAD=%s requested=%s\n' \
    "${head_commit}" "${commit}" >&2
  exit 2
fi

dirty=false
if [[ -n "$(git -C "${repo_root}" status --porcelain=v1 --untracked-files=all)" ]]; then
  dirty=true
fi
if [[ "${dirty}" == "true" && "${ALLOW_DIRTY_BUILD:-0}" != "1" ]]; then
  printf 'Refusing dirty source tree; commit reviewed changes before release builds.\n' >&2
  printf 'For local candidate-only verification, set ALLOW_DIRTY_BUILD=1.\n' >&2
  exit 2
fi

source_epoch="${SOURCE_DATE_EPOCH:-$(git -C "${repo_root}" show -s --format=%ct "${commit}")}"
built_at="$(date -u -d "@${source_epoch}" +'%Y-%m-%dT%H:%M:%SZ')"

if [[ "${output_dir}" == "${default_output}" ]]; then
  if [[ -e "${output_dir}" && ! -d "${output_dir}" ]]; then
    printf 'Refusing non-directory build output: %s\n' "${output_dir}" >&2
    exit 2
  fi
  rm -rf -- "${output_dir}"
elif [[ "${output_dir}" == "/" || "${output_dir}" == "${repo_root}" || \
        "${output_dir}" == "${repo_root}/"* ]]; then
  printf 'Refusing explicit output inside the source tree: %s\n' "${output_dir}" >&2
  exit 2
elif [[ -e "${output_dir}" ]]; then
  printf 'Refusing to replace explicit output path: %s\n' "${output_dir}" >&2
  exit 2
fi

install -d -m 0755 "${output_dir}" "${output_dir}/assets" "${output_dir}/vendor" "${output_dir}/careers"
install -m 0644 \
  "${repo_root}/index.html" \
  "${repo_root}/careers.html" \
  "${repo_root}/h2-robot.js" \
  "${repo_root}/moonbase-scene.js" \
  "${repo_root}/logo-new-mark.jpg" \
  "${repo_root}/favicon.ico" \
  "${repo_root}/favicon-16.png" \
  "${repo_root}/favicon-32.png" \
  "${repo_root}/apple-touch-icon.png" \
  "${repo_root}/icon-192.png" \
  "${repo_root}/icon-512.png" \
  "${repo_root}/site.webmanifest" \
  "${repo_root}/robots.txt" \
  "${repo_root}/sitemap.xml" \
  "${output_dir}/"
cp -a "${repo_root}/assets/." "${output_dir}/assets/"
cp -a "${repo_root}/vendor/." "${output_dir}/vendor/"
cp -a "${repo_root}/careers/." "${output_dir}/careers/"
find "${output_dir}" -type d -exec chmod 0755 {} +
find "${output_dir}" -type f -exec chmod 0644 {} +

printf '{"commit":"%s","built_at":"%s","dirty":%s}\n' \
  "${commit}" "${built_at}" "${dirty}" >"${output_dir}/version.json"
(
  cd "${output_dir}"
  find . -type f ! -name SHA256SUMS -print0 | LC_ALL=C sort -z | xargs -0 sha256sum
) >"${output_dir}/SHA256SUMS"

printf 'build_commit=%s\n' "${commit}"
printf 'build_dirty=%s\n' "${dirty}"
printf 'build_output=%s\n' "${output_dir}"
printf 'build_files=%s\n' "$(find "${output_dir}" -type f | wc -l)"
printf 'build_payload_files=%s\n' "$(wc -l <"${output_dir}/SHA256SUMS")"
printf 'build_payload_bytes=%s\n' "$(
  find "${output_dir}" -type f ! -name SHA256SUMS -print0 \
    | xargs -0 stat -c '%s' \
    | awk '{ total += $1 } END { print total + 0 }'
)"
printf 'build_manifest_sha256=%s\n' "$(sha256sum "${output_dir}/SHA256SUMS" | awk '{print $1}')"
