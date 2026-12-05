#!/usr/bin/env bash
set -euxo pipefail

# nvidia-smi comes from xorg-x11-drv-nvidia-cuda. Installing it in the same
# transaction as the built kmod holds it at the driver's exact version.
dnf --setopt=localpkg_gpgcheck=0 install \
    /tmp/nvidia-kmod/*.rpm \
    xorg-x11-drv-nvidia-cuda

cat > /usr/lib/bootc/kargs.d/kmod-nvidia-blacklist.toml <<EOF
kargs = [
    "rd.driver.blacklist=nouveau,nova_core",
    "modprobe.blacklist=nouveau,nova_core",
]
EOF
