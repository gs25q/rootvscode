#!/bin/bash
set -euo pipefail

TARGET_VERSION="${1:-}"
KERNEL_SRC="${2:-}"
OUTPUT_BASE="/opt/kvm-modules"

mkdir -p "${OUTPUT_BASE}"

extract_from_running() {
    local running_version
    running_version="$(uname -r)"
    local dest="${OUTPUT_BASE}/${running_version}"
    mkdir -p "${dest}"
    if [ -f "/lib/modules/${running_version}/kernel/arch/x86/kvm/kvm.ko" ]; then
        cp "/lib/modules/${running_version}/kernel/arch/x86/kvm/kvm.ko" "${dest}/kvm.ko"
    fi
    if [ -f "/lib/modules/${running_version}/kernel/arch/x86/kvm/kvm-amd.ko" ]; then
        cp "/lib/modules/${running_version}/kernel/arch/x86/kvm/kvm-amd.ko" "${dest}/kvm_amd.ko"
    fi
}

extract_from_source() {
    local version="$1"
    local src="$2"
    local dest="${OUTPUT_BASE}/${version}"
    mkdir -p "${dest}"
    if [ -f "${src}/arch/x86/kvm/kvm.ko" ]; then
        cp "${src}/arch/x86/kvm/kvm.ko" "${dest}/kvm.ko"
    fi
    if [ -f "${src}/arch/x86/kvm/kvm-amd.ko" ]; then
        cp "${src}/arch/x86/kvm/kvm-amd.ko" "${dest}/kvm_amd.ko"
    fi
}

extract_from_running

if [ -n "${TARGET_VERSION}" ] && [ -n "${KERNEL_SRC}" ]; then
    extract_from_source "${TARGET_VERSION}" "${KERNEL_SRC}"
fi
