#!/bin/bash
set -euo pipefail

KERNEL_VERSION="6.18.8"
KERNEL_TARBALL="linux-${KERNEL_VERSION}.tar.xz"
KERNEL_URL="https://cdn.kernel.org/pub/linux/kernel/v6.x/${KERNEL_TARBALL}"
KERNEL_SRC="/usr/src/linux-${KERNEL_VERSION}"

mkdir -p /usr/src

if [ ! -d "${KERNEL_SRC}" ]; then
    echo "📦 Downloading Linux ${KERNEL_VERSION} from ${KERNEL_URL}"
    curl -fsSL "${KERNEL_URL}" -o "/usr/src/${KERNEL_TARBALL}"
    tar -xJf "/usr/src/${KERNEL_TARBALL}" -C /usr/src
fi

if [ ! -f "${KERNEL_SRC}/.config" ]; then
    echo "⚙️  Preparing kernel config for KVM modules"
    if [ -f "/boot/config-$(uname -r)" ]; then
        cp "/boot/config-$(uname -r)" "${KERNEL_SRC}/.config"
    else
        (cd "${KERNEL_SRC}" && make defconfig)
    fi
    (cd "${KERNEL_SRC}" && yes "" | make olddefconfig)
fi

if ! grep -q "CONFIG_KVM=y" "${KERNEL_SRC}/.config" && ! grep -q "CONFIG_KVM=m" "${KERNEL_SRC}/.config"; then
    echo "CONFIG_KVM=m" >> "${KERNEL_SRC}/.config"
fi
if ! grep -q "CONFIG_KVM_AMD=y" "${KERNEL_SRC}/.config" && ! grep -q "CONFIG_KVM_AMD=m" "${KERNEL_SRC}/.config"; then
    echo "CONFIG_KVM_AMD=m" >> "${KERNEL_SRC}/.config"
fi

if [ ! -f "${KERNEL_SRC}/arch/x86/kvm/kvm.ko" ]; then
    echo "🧩 Building KVM modules for ${KERNEL_VERSION}"
    (cd "${KERNEL_SRC}" && make modules_prepare)
    (cd "${KERNEL_SRC}" && make M=arch/x86/kvm modules)
fi

/usr/local/bin/kvm-extract.sh "${KERNEL_VERSION}" "${KERNEL_SRC}"

if command -v kexec >/dev/null 2>&1; then
    KERNEL_IMAGE="${KERNEL_SRC}/arch/x86/boot/bzImage"
    if [ -f "${KERNEL_IMAGE}" ]; then
        echo "🚀 Attempting kexec switch to ${KERNEL_VERSION}"
        kexec -l "${KERNEL_IMAGE}" --reuse-cmdline || true
        kexec -e || true
    else
        echo "⚠️  Kernel image not found; skipping kexec"
    fi
fi
