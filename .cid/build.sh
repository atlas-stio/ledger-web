#!/bin/bash
set -euo pipefail
workspace=$(cd "$(dirname "$0")/.." && pwd)
cd "$workspace"
SRC_DIR=${workspace}

app=ledger
version="b0.0.0"
release="b1"

NODE_IMG=node:24-alpine
RPMBUILD_IMG=outsrkem/rpmbuild:4.14.3-rocky8

# ---------- Argument parsing ----------
while [[ $# -gt 0 ]]; do
  case "$1" in
    -v|--version)
      [[ -z "${2:-}" || "$2" == -* ]] && { echo "Error: -v/--version needs a value"; exit 1; }
      version="$2"; shift 2 ;;
    -r|--release)
      [[ -z "${2:-}" || "$2" == -* ]] && { echo "Error: -r/--release needs a value"; exit 1; }
      release="$2"; shift 2 ;;
    *)
      echo "Unknown argument: $1"
      echo "Usage: $0 [-v|--version VERSION] [-r|--release RELEASE]"
      exit 1 ;;
  esac
done

# Full version = version + release, used for frontend injection and the deliverable tar name.
full_version="${version}-${release}"
# rpmbuild source name: version only, must match Source0 in the spec.
rpm_src_name="${app}-${version}"
# Deliverable tar name: includes the full version for easy identification.
deliver_name="${app}-${full_version}"

echo "Workspace    : $workspace"
echo "App name     : $app"
echo "Version      : $version"
echo "Release      : $release"
echo "Full ver     : $full_version"
echo "RPM src name : ${rpm_src_name}.tar.gz"
echo "Deliver name : ${deliver_name}.tar.gz"
echo "Node img     : $NODE_IMG"

# ---------- npm build ----------
# NOTE: -e APP_VERSION="${full_version}" is the version injection, used by vite.config.js; do not remove.
docker run --rm --net=host \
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

if [ ! -d "${SRC_DIR}/dist" ]; then
  echo "ERROR: npm run build failed, dist directory not found!"
  exit 1
fi

# ---------- tar packages ----------
# 1) Deliverable package: top-level dir ledger-1.1.1-rc.1/
tar zcvf "${deliver_name}.tar.gz" --transform "s/^dist/${deliver_name}/" dist
# 2) rpmbuild intermediate package: top-level dir ledger-1.1.1/, matching the spec
tar zcvf "${rpm_src_name}.tar.gz" --transform "s/^dist/${rpm_src_name}/" dist

# ---------- rpmbuild ----------
# RPM semantics: _version must not contain '-', release is passed separately.
# Final rpm name: name-version-release.dist.rpm
RPMBUILD_ARGS=(
  -bb
  --define "_version ${version}"
  --define "_release ${release}"
  --define "dist .el6"
  SPECS/rpm.spec
)

docker run -i --rm \
  -v "$(pwd)/.cid/ledger.spec:/root/rpmbuild/SPECS/rpm.spec:ro" \
  -v "$(pwd)/${rpm_src_name}.tar.gz:/root/rpmbuild/SOURCES/${rpm_src_name}.tar.gz:ro" \
  -v "$(pwd)/rpms:/root/rpmbuild/RPMS" \
  -w /root/rpmbuild \
  "${RPMBUILD_IMG}" \
  bash -c 'rpmbuild "$@"' _ "${RPMBUILD_ARGS[@]}"

# ---------- Clean up intermediate package ----------
rm -f "${rpm_src_name}.tar.gz"
echo "Removed intermediate source package: ${rpm_src_name}.tar.gz"

# ---------- List artifacts ----------
find . '(' -name "${deliver_name}*.gz" -o -name "${rpm_src_name}*.rpm" ')'
