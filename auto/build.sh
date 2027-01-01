#!/bin/bash
# build.sh <作業場所> <版の dir 名>  prepare.py の出力 (<作業場所>/auto/<版>) を RPM にする。
# siso/ninja の動作中は一時停止。空き 15GB 未満か、ディスクの異常を見つけたら止める。
set -u; A=$(dirname "$(readlink -f "$0")"); K=$(readlink -f "$1") V=$2; T=$K/auto/$V; cd "$T" || exit 3
P="podman --root $K/ctr"; C=daisy19kernel; S0=$(date '+%F %T'); st=run why= low= n=0 min=999
free(){ df --output=avail -BG . | tail -1 | tr -dc 0-9; }
errs(){ cat /sys/fs/btrfs/*/devinfo/*/error_stats 2>/dev/null | md5sum; }
bad(){ journalctl -k --since "$S0" --no-pager 2>/dev/null | grep -iE 'nvme.*(timeout|reset|abort|error)|I/O error, dev nvme|BTRFS.*(error|critical|corrupt|forced readonly)' | head -3; }
E0=$(errs); [ "$(free)" -ge 30 ] || { echo "空きが 30GB 未満なので始めない"; exit 4; }
# <作業場所>/ccache (ディレクトリかリンク) があり、書き込めるときだけ ccache を使う。使えなければ普通にコンパイルする。
CO=() CE=; CD=$(readlink -f "$K/ccache" 2>/dev/null)
if [ -d "$CD" ] && [ -w "$CD" ]; then
  CO=(-v "$CD:/ccache:z" -e CCACHE_DIR=/ccache -e CCACHE_MAXSIZE=10G -e CCACHE_COMPILERCHECK=content -e CCACHE_NOHASHDIR=1 -e "CCACHE_BASEDIR=/k/auto/$V" -e CCACHE_STATSLOG=/k/auto/$V/ccache.stats)
  CE='mkdir -p /tmp/ccbin; ln -sf /usr/bin/ccache /tmp/ccbin/riscv64-linux-gnu-gcc; export PATH=/tmp/ccbin:$PATH;'
fi
cp "$A/opts.sh" .; echo "開始 $S0 空き $(free)GB" | tee build.time
nice -n 15 ionice -c3 $P run --rm --name $C --network none --cpus 6 -v "$K:/k:z" "${CO[@]}" rv2kb bash -c "$CE source /k/auto/$V/opts.sh; rpm -q gcc-riscv64-linux-gnu dwarves; rpmbuild -bb \"\${OPTS[@]}\" --define '_topdir /k/auto/$V' --define 'packager Minori Ikeda <ikeda@stradi-inc.com>' --define '_smp_mflags -j6' --define '_smp_build_ncpus 6' /k/auto/$V/SPECS/kernel.spec" > build.log 2>&1 & B=$!
trap '$P unpause $C >/dev/null 2>&1; $P stop -t 10 $C >/dev/null 2>&1' TERM INT
while kill -0 $B 2>/dev/null; do
  sleep 15 & wait -n $B $! 2>/dev/null; kill -0 $B 2>/dev/null || break
  f=$(free); [ "$f" -lt $min ] && min=$f
  [ "$f" -lt 25 ] && [ -z "$low" ] && { low=1; echo "注意 空き ${f}GB $(date '+%F %T')" >> build.time; }
  [ "$f" -lt 15 ] && why="空き ${f}GB"
  if [ $((n++ % 4)) = 0 ]; then d=$(bad); [ -n "$d" ] && why="ディスクの異常: $d"; [ "$(errs)" = "$E0" ] || why="btrfs のエラー数が増えた"; fi
  if [ -n "$why" ]; then echo "中止 $(date '+%F %T') $why" | tee -a build.time; $P unpause $C >/dev/null 2>&1; $P stop -t 10 $C >/dev/null; wait $B; exit 5; fi
  want=run; { pgrep -x siso || pgrep -x ninja; } >/dev/null && want=pause
  if [ $want != $st ]; then { [ $want = pause ] && $P pause $C || $P unpause $C; } >/dev/null && st=$want && echo "$st $(date '+%F %T')" >> build.time; fi
done
wait $B; rc=$?; [ -s ccache.stats ] && CCACHE_STATSLOG=$T/ccache.stats ccache --show-log-stats -v 2>/dev/null > ccache.txt < /dev/null
echo "終了 rc=$rc $(date '+%F %T') 最小の空き ${min}GB" | tee -a build.time; exit $rc
