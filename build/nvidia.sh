#!/usr/bin/env bash
set -euxo pipefail

# nvidia-smi comes from xorg-x11-drv-nvidia-cuda. Installing it in the same
# transaction as the built kmod holds it at the driver's exact version.
dnf --setopt=localpkg_gpgcheck=0 install \
    /tmp/nvidia-kmod/*.rpm \
    xorg-x11-drv-nvidia-cuda

# NVIDIA Container Toolkit for CDI / GPU passthrough in Podman and RamaLama.
# Installed from NVIDIA's repository for automatic CDI generation via
# nvidia-cdi-refresh.{service,path}.
tee /etc/yum.repos.d/nvidia-container-toolkit.repo <<'EOF'
[nvidia-container-toolkit]
name=NVIDIA Container Toolkit
baseurl=https://nvidia.github.io/libnvidia-container/stable/rpm/$basearch
enabled=1
repo_gpgcheck=1
gpgcheck=1
gpgkey=https://nvidia.github.io/libnvidia-container/gpgkey
EOF
dnf install nvidia-container-toolkit

# Rootless Podman cannot manage cgroup device rules; disabling cgroups keeps
# --runtime /usr/bin/nvidia-container-runtime working without root privileges.
nvidia-ctk config --in-place --set nvidia-container-cli.no-cgroups=true

systemctl enable nvidia-cdi-refresh.service nvidia-cdi-refresh.path

cat > /usr/lib/bootc/kargs.d/kmod-nvidia-blacklist.toml <<EOF
kargs = [
    "rd.driver.blacklist=nouveau,nova_core",
    "modprobe.blacklist=nouveau,nova_core",
]
EOF
