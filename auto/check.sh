#!/bin/bash
# check.sh <RPM の dir> <比べる設定ファイル>  できた RPM の検査。導入はしない。exit 0=合格
set -u; D=$(readlink -f "$1") REF=$(readlink -f "$2") bad=0; W=$(mktemp -d); trap 'rm -rf "${W:?}"' EXIT
t(){ if eval "$2" >/dev/null 2>&1; then echo "OK   $1"; else echo "NG   $1"; bad=1; fi; }
one(){ local f=("$D"/$1); [ ${#f[@]} = 1 ] && [ -f "${f[0]}" ] && echo "${f[0]}"; }
core=$(one 'kernel-core-[0-9]*.rpm') && mc=$(one 'kernel-modules-core-[0-9]*.rpm') && mo=$(one 'kernel-modules-[0-9]*.rpm') || { echo "NG   RPM が足りない"; exit 1; }
for f in "$D"/*.rpm; do t "ダイジェスト $(basename "$f")" "rpmkeys -K --nosignature '$f'" & done; wait
for f in "$D"/*.rpm; do rpmkeys -K --nosignature "$f" >/dev/null || bad=1; done
(cd "$W" && rpm2cpio "$core" | cpio -idm --quiet '*/config' '*k1-orangepi-rv2.dtb'; rpm2cpio "$mo" | cpio -idm --quiet '*brcmfmac.ko*'; rpm2cpio "$mc" | cpio -idm --quiet '*spi-spacemit-k1.ko*' '*powervr.ko*' '*brcmfmac.ko*' ) 2>/dev/null
c=$(find "$W" -name config); d=$(find "$W" -name k1-orangepi-rv2.dtb | head -1)
t "設定ファイルがある" "[ -s '$c' ]"; t "RV2 のデバイスツリーがある" "[ -s '$d' ]"
for k in CONFIG_RISCV_ISA_V_UCOPY_THRESHOLD=-1 CONFIG_DEBUG_INFO_BTF=y CONFIG_SPACEMIT_PM_DOMAINS=y CONFIG_CMA_SIZE_MBYTES=128; do t "$k" "grep -qx -- '$k' '$c'"; done
g(){ fdtget "$d" "$@" 2>/dev/null; }
Z=/thermal-zones
for i in 0 1; do t "減速の設定 cluster$i" "[ \"\$(g $Z/cluster$i-thermal/trips/cluster$i-alert temperature)\" = 80000 ] && [ \"\$(g $Z/cluster$i-thermal polling-delay)\" = 1000 ] && g $Z/cluster$i-thermal/cooling-maps/map0 trip"; done
dts=$(dtc -q -I dtb -O dts "$d" 2>/dev/null); t "CPU の電源 1.05V 固定" "grep -A12 'buck1 {' <<<\"\$dts\" | grep -q 'regulator-min-microvolt = <0x100590>'"
t "Wi-Fi の端子が有効" "[ \"\$(fdtget '$d' \$(fdtget '$d' /__symbols__ sdhci1 2>/dev/null || echo /soc/storage-bus/mmc@d4280800) status)\" = okay ] || grep -A30 'mmc@d4280800 {' <<<\"\$dts\" | grep -q 'status = \"okay\"'"
t "GPU が無効" "grep -A12 'gpu@cac00000 {' <<<\"\$dts\" | grep -q 'status = \"disabled\"'"
n=0; for m in $(find "$W" -name '*.ko*'); do case $m in *.xz) xz -dq "$m"; m=${m%.xz};; *.zst) zstd -dq --rm "$m"; m=${m%.zst};; esac; n=$((n+1))
  h=$(readelf -SW "$m"); t "$(basename "$m") に BTF があり DWARF がない" "grep -q ' \.BTF ' <<<\"\$h\" && ! grep -q '\.debug_info' <<<\"\$h\""; done; t "確かめたモジュール $n 個" "[ $n -ge 3 ]"
echo "--- 設定の違い (左: 基準、右: 今回)"; diff <(grep -E '^(# )?CONFIG_' "$REF" | sort) <(grep -E '^(# )?CONFIG_' "$c" | sort) | grep '^[<>]' | head -80
echo "--- 無くなった =y/=m"; comm -23 <(grep -oE '^CONFIG_\w+=[ym]' "$REF" | cut -d= -f1 | sort) <(grep -oE '^CONFIG_\w+=[ym]' "$c" | cut -d= -f1 | sort)
[ $bad = 0 ] && echo "検査: 合格" || echo "検査: 不合格"; exit $bad
