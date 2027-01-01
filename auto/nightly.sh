#!/bin/bash
# nightly.sh <作業場所> [--check-only]  Fedora 45 の新しいカーネルが出ていたら取得・準備・ビルド・検査する。
# 公開・RV2 への導入はしない。結果は <作業場所>/auto/STATUS に書く。
set -u; A=$(dirname "$(readlink -f "$0")"); R=$(dirname "$A"); K=$(readlink -f "$1"); mkdir -p "$K/auto"; cd "$K/auto" || exit 3
exec 9>lock; flock -n 9 || { echo "実行中"; exit 0; }
say(){ echo "$(date '+%F %T') $*" | tee -a STATUS; }
done_=$(cat LAST 2>/dev/null) || { echo "LAST (最後に作った元の版) がない"; exit 3; }
url=$(timeout 300 dnf -q --refresh --releasever=45 --repo=updates --repo=updates-source download --srpm kernel-core --url </dev/null 2>/dev/null | grep -oE 'https?://\S+/kernel-[0-9.]+-[0-9]+\.fc45\.src\.rpm' | tail -1)
[ -n "$url" ] || { say "要確認: 最新の版を調べられない"; exit 1; }
f=${url##*/}; v=${f#kernel-}; v=${v%.src.rpm}; [ "$v" = "$done_" ] && { echo "$(date '+%F %T') 更新なし ($v)" > CHECKED; exit 0; }
[ "$(rpmsort <<<"$(printf 'kernel-%s\n' "$v" "$done_")" | tail -1)" = "kernel-$v" ] || { say "要確認: $v は $done_ より古い"; exit 1; }
[ "${2:-}" = --check-only ] && { echo "新しい版: $v"; exit 0; }
grep -qx "$v" FAILED 2>/dev/null && { echo "$v は失敗済み。直したら FAILED から消す"; exit 0; }
[ "$(df --output=avail -BG . | tail -1 | tr -dc 0-9)" -ge 40 ] || { say "延期 $v: 空きが 40GB 未満"; exit 0; }
n=1; while [ -e "$v-d$n" ]; do n=$((n+1)); done; T="$v-d$n"; mkdir -p dl omni; say "開始 $v"
[ -s "dl/$f" ] || { timeout 1800 curl -sSfL --retry 3 -o "dl/$f.part" "$url" && mv "dl/$f.part" "dl/$f"; } || { say "延期 $v: 取得できない"; exit 1; }
tar --zstd -xf "$R"/omni-configs-*.tar.zst -C omni
if ! "$A/prepare.py" "dl/$f" omni "$T" "$n" > "prepare-$T.log" 2>&1; then echo "$v" >> FAILED; say "要対応 $v: 準備で停止 (prepare-$T.log)"; exit 1; fi
"$A/build.sh" "$K" "$T"; rc=$?
[ $rc = 4 ] && { say "延期 $v: 空き不足"; exit 0; }
[ $rc = 0 ] || { echo "$v" >> FAILED; say "要対応 $v: ビルド rc=$rc ($T/build.log、build.time)"; exit 1; }
if "$A/check.sh" "$T/RPMS/riscv64" "$R/config-rv2.3" > "$T/check.log" 2>&1; then
  echo "$v" > LAST; rm -rf "${T:?}/BUILD"; (cd "$T/RPMS/riscv64" && sha256sum *.rpm > SHA256SUMS); say "完成 $v: 検査合格、RV2 への導入は未実施 ($T)"
else echo "$v" >> FAILED; say "要対応 $v: 検査で不合格 ($T/check.log)"; exit 1; fi
