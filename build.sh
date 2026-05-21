#!/usr/bin/env bash

set -euo pipefail

version="${1:-1.28.0}"
module_dir="$(cd "$(dirname "$0")" && pwd)"
work_root="${WORK_ROOT:-$(cd "${module_dir}/.." && pwd)}"
nginx_dir="${work_root}/nginx-${version}"
tarball="${work_root}/nginx-${version}.tar.gz"

pick_patch() {
  case "$1" in
    1.30.*)
      echo "nginx_healthcheck_for_nginx_1.30+.patch"
      ;;
    1.28.*|1.29.*)
      echo "nginx_healthcheck_for_nginx_1.28+.patch"
      ;;
    1.19.*|1.20.*|1.21.*|1.22.*|1.23.*|1.24.*|1.25.*|1.26.*|1.27.*)
      echo "nginx_healthcheck_for_nginx_1.19+.patch"
      ;;
    1.16.*|1.17.*|1.18.*)
      echo "nginx_healthcheck_for_nginx_1.16+.patch"
      ;;
    1.14.*|1.15.*)
      echo "nginx_healthcheck_for_nginx_1.14+.patch"
      ;;
    1.12.*|1.13.*)
      echo "nginx_healthcheck_for_nginx_1.12+.patch"
      ;;
    *)
      echo "unsupported nginx version: $1" >&2
      return 1
      ;;
  esac
}

patch_file="$(pick_patch "$version")"

echo "==> nginx version: ${version}"
echo "==> patch file: ${patch_file}"
echo "==> module dir: ${module_dir}"

if [ ! -f "${tarball}" ]; then
  echo "==> download nginx source"
  wget -O "${tarball}" "https://nginx.org/download/nginx-${version}.tar.gz"
fi

if [ ! -d "${nginx_dir}" ]; then
  echo "==> extract nginx source"
  mkdir -p "${work_root}"
  tar --no-same-owner -xf "${tarball}" -C "${work_root}"
fi

cd "${nginx_dir}"

if [ ! -d .git ]; then
  git init -q
fi

if git apply --check "${module_dir}/${patch_file}" >/dev/null 2>&1; then
  echo "==> apply patch"
  git apply "${module_dir}/${patch_file}"
else
  echo "==> patch cannot be applied cleanly"
  echo "    source dir: ${nginx_dir}"
  echo "    patch file: ${module_dir}/${patch_file}"
  exit 1
fi

echo "==> configure"
./configure --with-debug --with-stream --add-module="${module_dir}"

echo "==> build"
make

cat <<EOF
build completed
source: ${nginx_dir}
patch:  ${module_dir}/${patch_file}
EOF
