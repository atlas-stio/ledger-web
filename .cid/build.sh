#!/bin/bash
set -euo pipefail
workspace=$(cd "$(dirname "$0")/.." && pwd)
cd "$workspace"
SRC_DIR=${workspace}

app=ledger
version="b0.0.0"
release="1"

NODE_IMG=node:24-alpine
RPMBUILD_IMG=outsrkem/rpmbuild:4.14.3-rocky8
SPEC_FILE="${workspace}/.cid/${app}.spec"

# ---------- Argument parsing ----------
release_given=0
while [[ $# -gt 0 ]]; do
  case "$1" in
    -v|--version)
      [[ -z "${2:-}" || "$2" == -* ]] && { echo "Error: -v/--version needs a value"; exit 1; }
      version="$2"; shift 2 ;;
    -r|--release)
      [[ -z "${2:-}" || "$2" == -* ]] && { echo "Error: -r/--release needs a value"; exit 1; }
      release="$2"; release_given=1; shift 2 ;;
    *)
      echo "Unknown argument: $1"
      echo "Usage: $0 [-v|--version VERSION] [-r|--release RELEASE]"
      exit 1 ;;
  esac
done

# Check whether spec file exists
if [ ! -f "${SPEC_FILE}" ];then
  echo "ERROR: spec file not found: ${SPEC_FILE}"
  exit 1
fi

full_version="${version}-${release}"
rpm_src_name="${app}-${version}"
if [ "${release_given}" = "1" ]; then
  deliver_name="${app}-${full_version}"
else
  deliver_name="${app}-${version}"
fi

echo "Workspace    : $workspace"
echo "App name     : $app"
echo "Version      : $version"
echo "Release      : $release"
echo "Full ver     : $full_version"
echo "RPM src name : ${rpm_src_name}.tar.gz"
echo "Deliver name : ${deliver_name}.tar.gz"
echo "Node img     : $NODE_IMG"

# ---------- Clean previous output ----------
if [ -n "${workspace}" ] && [ "${workspace}" != "/" ] && [ -d "${workspace}/output" ]; then
  rm -rf "${workspace}/output"
fi

# Create output directory
mkdir -p "${workspace}/output/rpms" "${workspace}/output/archive"

# ---------- npm build ----------
# -e APP_VERSION inject version into vite.config.js, do NOT remove
rm -rf "${SRC_DIR}/dist"
docker run --rm \
  -e HOME=/tmp \
  -e APP_VERSION="${full_version}" \
  -v "${SRC_DIR}:/app" \
  -v /app/node_modules \
  -v npm_cache_${app}:/tmp/.npm \
  -w /app \
  "${NODE_IMG}" \
  sh -c 'npm config set registry https://mirrors.huaweicloud.com/repository/npm/ && \
         npm install --no-audit --no-fund && \
         npm run build'

# Fix file ownership, files generated inside container belong to root
if [ "$(id -u)" != "0" ];then
  sudo chown -R "$(id -u):$(id -g)" "${SRC_DIR}/dist" || true
fi

if [ ! -d "${SRC_DIR}/dist" ]; then
  echo "ERROR: npm run build failed, dist directory not found!"
  exit 1
fi

# ---------- tar packages ----------
tar zcvf "${workspace}/output/archive/${deliver_name}.tar.gz" --transform "s/^dist/${deliver_name}/" dist
tar zcvf "${workspace}/output/${rpm_src_name}.tar.gz" --transform "s/^dist/${rpm_src_name}/" dist

# ---------- rpmbuild ----------
RPMBUILD_ARGS=(
  -bb
  --define "_version ${version}"
  --define "_release ${release}"
  --define "dist .el8"
  SPECS/rpm.spec
)

docker run --rm \
  -v "${SPEC_FILE}:/root/rpmbuild/SPECS/rpm.spec:ro" \
  -v "$(pwd)/output/${rpm_src_name}.tar.gz:/root/rpmbuild/SOURCES/${rpm_src_name}.tar.gz:ro" \
  -v "$(pwd)/output/rpms:/root/rpmbuild/RPMS" \
  -w /root/rpmbuild \
  "${RPMBUILD_IMG}" \
  bash -c 'rpmbuild "$@"' _ "${RPMBUILD_ARGS[@]}"

# Fix ownership for rpm output directory
if [ "$(id -u)" != "0" ];then
  sudo chown -R "$(id -u):$(id -g)" output/rpms/ || true
fi

# ---------- Clean up intermediate package ----------
rm -f "${workspace}/output/${rpm_src_name}.tar.gz"
echo "Removed intermediate source package: ${workspace}/output/${rpm_src_name}.tar.gz"

# ---------- List artifacts ----------
echo -e '\033[32mBuild finished successfully!\033[0m'
find ./output '(' -name "${deliver_name}*.gz" -o -name "${rpm_src_name}*.rpm" ')'
