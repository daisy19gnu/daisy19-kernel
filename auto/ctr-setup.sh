#!/bin/bash
set -e
source /k/opts.sh
O=(); for ((i=1;i<${#OPTS[@]};i+=1)); do case ${OPTS[i]} in --with) O+=(--with "${OPTS[++i]}");; --without) O+=(--without "${OPTS[++i]}");; esac; done
dnf -y -q install rpm-build dnf5-plugins gcc-riscv64-linux-gnu binutils-riscv64-linux-gnu ccache dtc hostname sysroot-riscv64-fc45-glibc || dnf -y -q install rpm-build dnf5-plugins gcc-riscv64-linux-gnu binutils-riscv64-linux-gnu ccache dtc hostname
rpmspec -P "${OPTS[@]}" /k/rpm/SPECS/kernel.spec --define '_topdir /k/rpm' | grep -iE '^BuildRequires' | sort -u > /k/buildreq.txt
rpmspec -q --buildrequires "${OPTS[@]}" /k/rpm/SPECS/kernel.spec --define '_topdir /k/rpm' | sort -u > /k/br.txt
xargs -d '\n' dnf -y install --setopt=install_weak_deps=False < /k/br.txt
