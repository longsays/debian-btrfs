#!/bin/bash

MOUNT_DIR="${1:?Error: MOUNT_DIR not provided}"
[[ $EUID -ne 0 ]] && echo "Error: must run as root" >&2 && exit 1
mkdir -p "$MOUNT_DIR/etc/cloud/cloud.cfg.d"

# 生成并写入 cloud-init 配置
tee "$MOUNT_DIR/etc/cloud/cloud.cfg.d/99-custom.cfg" > /dev/null <<'EOF'
#cloud-config
manage_etc_hosts: true
manage_resolv_conf: false
disable_root: false
ssh_pwauth: false
preserve_hostname: false
package_update: true
package_upgrade: false
timezone: Asia/Shanghai
users: []

packages:
  - btrfs-compsize
  - unattended-upgrades
  - net-tools
  - nano
  - htop
  - curl
  - dialog
  - perl
  - rsync
  - lsof
  - tree
  - vim
  - screen
  - tmux

write_files:
  - path: /etc/ssh/sshd_config.d/99-custom.conf
    owner: root:root
    permissions: '0600'
    content: |
      PermitRootLogin prohibit-password
      PasswordAuthentication no
      PubkeyAuthentication yes
  - path: /etc/resolv.conf
    owner: root:root
    permissions: '0444'
    content: |
      options timeout:1 attempts:1
      nameserver 1.1.1.1
      nameserver 2606:4700:4700::1111
      nameserver 100.100.2.136
      nameserver 8.8.8.8
      nameserver 119.29.29.29
      nameserver 223.5.5.5
      nameserver 2001:4860:4860::8888

runcmd:
  - [ systemctl, daemon-reload ]
  - [ systemctl, restart, ssh ]
  - [ chattr, +i, /etc/resolv.conf ]

EOF

