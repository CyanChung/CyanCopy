#!/bin/zsh
set -euo pipefail

SCRIPT_DIR="${0:A:h}"
ROOT_DIR="${SCRIPT_DIR:h}"
DIST_DIR="${ROOT_DIR}/dist"
VERSION="$(sed -n 's/.*ExtensionBundleVersion="\([^"]*\)".*/\1/p' "${ROOT_DIR}/CSXS/manifest.xml" | head -n 1)"
STAGING_DIR="$(mktemp -d)"
PACKAGE_ROOT="${STAGING_DIR}/com.cyan.copy"

trap 'rm -rf "${STAGING_DIR}"' EXIT
"${SCRIPT_DIR}/verify.sh"
mkdir -p "${DIST_DIR}" "${PACKAGE_ROOT}"
zsh "${SCRIPT_DIR}/stage-runtime.sh" "${PACKAGE_ROOT}"
ditto -c -k --norsrc --noextattr --noacl --keepParent "${PACKAGE_ROOT}" "${DIST_DIR}/Cyan-Copy-CEP-${VERSION}.zip"
print "Created: ${DIST_DIR}/Cyan-Copy-CEP-${VERSION}.zip"
