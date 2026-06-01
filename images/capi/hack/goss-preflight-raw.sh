#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
GOSS_BIN="${GOSS_BIN:-${TMPDIR:-/tmp}/goss-0.3.23-linux-amd64}"
OUT_FILE="${OUT_FILE:-${TMPDIR:-/tmp}/goss-preflight-raw.yaml}"

ARCH="${ARCH:-amd64}"
OS_NAME="${OS_NAME:-ubuntu}"
OS_VERSION="${OS_VERSION:-24.04}"
PROVIDER="${PROVIDER:-raw}"

CONTAINERD_GVISOR_RUNTIME="${CONTAINERD_GVISOR_RUNTIME:-false}"
CONTAINERD_GVISOR_VERSION="${CONTAINERD_GVISOR_VERSION:-latest}"
CONTAINERD_VERSION="${CONTAINERD_VERSION:-2.2.2}"

KUBERNETES_CNI_DEB_VERSION="${KUBERNETES_CNI_DEB_VERSION:-}"
KUBERNETES_CNI_RPM_VERSION="${KUBERNETES_CNI_RPM_VERSION:-}"
KUBERNETES_CNI_SOURCE_TYPE="${KUBERNETES_CNI_SOURCE_TYPE:-pkg}"
KUBERNETES_CNI_VERSION="${KUBERNETES_CNI_VERSION:-1.2.0}"
KUBERNETES_DEB_VERSION="${KUBERNETES_DEB_VERSION:-1.33.11-1.1}"
KUBERNETES_RPM_VERSION="${KUBERNETES_RPM_VERSION:-1.33.11}"
KUBERNETES_SOURCE_TYPE="${KUBERNETES_SOURCE_TYPE:-pkg}"
KUBERNETES_VERSION="${KUBERNETES_VERSION:-1.33.11}"
KUBERNETES_PREPULL_IMAGES="${KUBERNETES_PREPULL_IMAGES:-false}"
EXTRA_KERNEL_BOOT_PARAMS="${EXTRA_KERNEL_BOOT_PARAMS:-}"

if [[ ! -x "$GOSS_BIN" ]]; then
  echo "Downloading goss v0.3.23 to $GOSS_BIN"
  mkdir -p "$(dirname "$GOSS_BIN")"
  curl -fsSL -o "$GOSS_BIN" "https://github.com/goss-org/goss/releases/download/v0.3.23/goss-linux-amd64"
  chmod +x "$GOSS_BIN"
fi

VARS_INLINE=$(cat <<EOF
{"ARCH":"$ARCH","OS":"$OS_NAME","OS_VERSION":"$OS_VERSION","PROVIDER":"$PROVIDER","containerd_gvisor_runtime":"$CONTAINERD_GVISOR_RUNTIME","containerd_gvisor_version":"$CONTAINERD_GVISOR_VERSION","containerd_version":"$CONTAINERD_VERSION","extra_kernel_boot_params":"$EXTRA_KERNEL_BOOT_PARAMS","kubernetes_cni_deb_version":"$KUBERNETES_CNI_DEB_VERSION","kubernetes_cni_rpm_version":"$KUBERNETES_CNI_RPM_VERSION","kubernetes_cni_source_type":"$KUBERNETES_CNI_SOURCE_TYPE","kubernetes_cni_version":"$KUBERNETES_CNI_VERSION","kubernetes_deb_version":"$KUBERNETES_DEB_VERSION","kubernetes_rpm_version":"$KUBERNETES_RPM_VERSION","kubernetes_source_type":"$KUBERNETES_SOURCE_TYPE","kubernetes_version":"$KUBERNETES_VERSION","kubernetes_prepull_images":"$KUBERNETES_PREPULL_IMAGES"}
EOF
)

cd "$ROOT_DIR"
"$GOSS_BIN" --gossfile packer/goss/goss.yaml --vars packer/goss/goss-vars.yaml --vars-inline "$VARS_INLINE" render > "$OUT_FILE"

echo "Goss render preflight succeeded: $OUT_FILE"

grep -q "crictl images | grep -v 'IMAGE ID'" "$OUT_FILE" && PREPULL_ASSERT_PRESENT=true || PREPULL_ASSERT_PRESENT=false

if [[ "$KUBERNETES_PREPULL_IMAGES" == "false" && "$PREPULL_ASSERT_PRESENT" == "true" ]]; then
  echo "ERROR: prepull image assertion is still present while KUBERNETES_PREPULL_IMAGES=false"
  exit 2
fi

if [[ "$KUBERNETES_PREPULL_IMAGES" != "false" && "$PREPULL_ASSERT_PRESENT" != "true" ]]; then
  echo "ERROR: prepull image assertion is missing while KUBERNETES_PREPULL_IMAGES is not false"
  exit 3
fi

echo "Prepull gating check passed (KUBERNETES_PREPULL_IMAGES=$KUBERNETES_PREPULL_IMAGES)."