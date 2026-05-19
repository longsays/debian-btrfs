#!/bin/bash
# 文件: .circleci/scripts/system-setup.sh
# chroot 环境内的系统安装与配置脚本

set -euo pipefail
export DEBIAN_FRONTEND=noninteractive APT_LISTCHANGES_FRONTEND=none

printf "deb https://deb.debian.org/debian ${RELEASE} main contrib non-free non-free-firmware\n" > /etc/apt/sources.list
printf "deb https://deb.debian.org/debian ${RELEASE}-updates main contrib non-free non-free-firmware\n" >> /etc/apt/sources.list
printf "deb https://security.debian.org/debian-security ${RELEASE}-security main contrib non-free non-free-firmware\n" > /etc/apt/sources.list.d/security.list
printf "deb https://deb.debian.org/debian ${RELEASE}-backports main contrib non-free non-free-firmware\n" > /etc/apt/sources.list.d/backports.list

apt-get update
apt-get -y -o DPkg::Options::='--force-confdef' -o DPkg::Options::='--force-confold' install \
  cloud-init openssh-server locales tzdata linux-image-cloud-amd64 initramfs-tools dosfstools \
  btrfs-progs e2fsprogs \
  wget iproute2 ifupdown isc-dhcp-client python3-requests ca-certificates \
  ${GRUB_PKGS} ${EXTRA_PKGS}

# 配置 locale
sed -i '/en_US.UTF-8 UTF-8/s/^# //g' /etc/locale.gen
locale-gen en_US.UTF-8
update-locale LANG=en_US.UTF-8 LC_ALL=en_US.UTF-8

passwd -d root
grep -q "^GRUB_TIMEOUT=" /etc/default/grub && sed -i 's/^GRUB_TIMEOUT=.*/GRUB_TIMEOUT=1/' /etc/default/grub || echo 'GRUB_TIMEOUT=1' >> /etc/default/grub
grep -q "^GRUB_TIMEOUT_STYLE=" /etc/default/grub && sed -i 's/^GRUB_TIMEOUT_STYLE=.*/GRUB_TIMEOUT_STYLE=menu/' /etc/default/grub || echo 'GRUB_TIMEOUT_STYLE=menu' >> /etc/default/grub
sed -i '/GRUB_RECORDFAIL_TIMEOUT/d' /etc/default/grub; echo 'GRUB_RECORDFAIL_TIMEOUT=0' >> /etc/default/grub

sed -i "s/^#[[:space:]]*\(umask\|export LS_OPTIONS\|eval\|alias ls\|alias ll\|alias l=\)/\1/" ~/.bashrc && source ~/.bashrc
grep -q "^#*prepend domain-name-servers" /etc/dhcp/dhclient.conf && sed -i 's/^#*prepend domain-name-servers.*/prepend domain-name-servers 8.8.8.8, 1.1.1.1, 119.29.29.29, 223.5.5.5, 2001:4860:4860::8888;/' /etc/dhcp/dhclient.conf || echo "prepend domain-name-servers 8.8.8.8, 1.1.1.1, 119.29.29.29, 223.5.5.5, 2001:4860:4860::8888;" >> /etc/dhcp/dhclient.conf
printf 'APT::Periodic::Update-Package-Lists "1";\nAPT::Periodic::Unattended-Upgrade "1";\nUnattended-Upgrade::Remove-Unused-Dependencies "true";\nUnattended-Upgrade::Remove-Unused-Kernel-Packages "true";\nUnattended-Upgrade::Post-Invoke-Purge "true";\n' > /etc/apt/apt.conf.d/99unattended-upgrades
mkdir -p /etc/systemd/system/apt-daily.timer.d
printf "[Timer]\nOnCalendar=\nOnCalendar=*-*-* 01:50:00\nRandomizedDelaySec=5m\nPersistent=true\n" > /etc/systemd/system/apt-daily.timer.d/override.conf
mkdir -p /etc/systemd/system/apt-daily-upgrade.timer.d
printf "[Timer]\nOnCalendar=\nOnCalendar=*-*-* 02:00:00\nRandomizedDelaySec=5m\nPersistent=true\n" > /etc/systemd/system/apt-daily-upgrade.timer.d/override.conf
mkdir -p /etc/systemd/timesyncd.conf.d
printf "[Time]\nNTP=ntp.aliyun.com ntp.tencent.com time.cloudflare.com pool.ntp.org\nFallbackNTP=ntp.ubuntu.com time.nist.gov\n" > /etc/systemd/timesyncd.conf.d/99-custom.conf

# 清理
apt-get -y autoremove && apt-get -y clean
apt-get -y purge $(dpkg -l | grep '^rc' | awk '{print $2}')
rm -rf /usr/share/doc/* /var/cache/apt/* /var/lib/apt/lists/* /usr/share/man /usr/share/info /usr/share/python-babel-localedata /usr/share/i18n /usr/share/groff /usr/share/X11
find /usr/share/locale/ -mindepth 1 -maxdepth 1 ! -name 'en*' -exec rm -rf {} +
cat /etc/passwd && cat /etc/shadow
rm -f /etc/ssh/ssh_host_* ~/.bash_history ~/.ssh/authorized_keys

