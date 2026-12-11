#!/bin/bash
# r457: RK3576 TSPI 3M, published protocol (r431/charsiu_baseline.sh):
# long.txt first N bytes (newlines->spaces), -t 4 -n 64 -c 1024 --temp 0
# --ignore-eos -q --repeat R, env CHARSIU_NPU=1 CHARSIU_NPU_QUANT=1
# CHARSIU_NPU_W4V=1 CHARSIU_CPUS=4-7. Arms interleaved; each arm names its
# governor and its env. usage: r457-arms.sh TAG ROUNDS "PROMPTS" ARM...
#   ARM = gov|kit|ENV=V,ENV=V   (kit = stable or dev; env list may be empty "-")
set -u
TAG=$1; ROUNDS=$2; PROMPTS=$3; shift 3
D=$HOME/r457-3576; OUT=$D/$TAG; mkdir -p "$OUT" "$D/prompts"
M=$HOME/r454-models/Qwen3-0.6B-Q4_0.gguf
R=${R:-5}; EXTRA=${EXTRA:---spec 0}
BASE="CHARSIU_NPU=1 CHARSIU_NPU_QUANT=1 CHARSIU_NPU_W4V=1 CHARSIU_CPUS=4-7"
for c in $PROMPTS; do
	[ -f $D/prompts/p$c.txt ] || head -c $c $D/long.txt | tr '\n' ' ' > $D/prompts/p$c.txt
done
# ondemandA = ondemand with the tunables armbian-hardware-optimization writes at
# boot (io_is_busy 1, up_threshold 25, sampling_down_factor 10, sampling_rate
# 200000); plain "ondemand" after a switch gets the kernel defaults instead.
setgov() {
	g=$1; [ $g = ondemandA ] && g=ondemand
	echo gahingwoo | sudo -S -p '' sh -c "for p in /sys/devices/system/cpu/cpufreq/policy*; do echo $g > \$p/scaling_governor; done"
	if [ $1 = ondemandA ]; then
		echo gahingwoo | sudo -S -p '' sh -c "d=/sys/devices/system/cpu/cpufreq/ondemand; echo 1 > \$d/io_is_busy; echo 25 > \$d/up_threshold; echo 10 > \$d/sampling_down_factor; echo 200000 > \$d/sampling_rate"
	fi
	echo "gov $1: $(cat /sys/devices/system/cpu/cpufreq/policy4/scaling_governor) $(cat /sys/devices/system/cpu/cpufreq/ondemand/io_is_busy /sys/devices/system/cpu/cpufreq/ondemand/up_threshold /sys/devices/system/cpu/cpufreq/ondemand/sampling_down_factor /sys/devices/system/cpu/cpufreq/ondemand/sampling_rate 2>/dev/null | tr '\n' ' ')" >> $OUT/govlog.txt
}
{
echo "r457 $TAG $(date -Is) boot $(cat /proc/sys/kernel/random/boot_id) $(uname -r) as $(id -un)"
echo "dma_latency: $(ls -l /dev/cpu_dma_latency)"
echo "rail $(cat /sys/class/regulator/regulator.9/name) $(cat /sys/class/regulator/regulator.9/microvolts)"
echo "base env: $BASE ; extra: $EXTRA ; R=$R ; model md5 $(md5sum < $M | cut -c1-12)"
for k in stable dev; do echo "kit $k md5 $(md5sum < $HOME/kit-3576-$k/charsiu_run | cut -c1-12)"; done
echo "arms: $*"
} | tee $OUT/header.txt
for r in $(seq 1 $ROUNDS); do
 for c in $PROMPTS; do
  i=0
  for arm in "$@"; do
	i=$((i+1))
	IFS='|' read -r gov kit envs <<<"$arm"
	[ "$envs" = "-" ] && envs=""
	pgrep -f 'charsiu_run|charsiu_ppl' >/dev/null && { echo "OTHER JOB"; exit 1; }
	setgov $gov
	sleep 2
	# COOL=T: wait (up to 120 s) for the big cores to come back to T millidegrees
	if [ -n "${COOL:-}" ]; then w=0; while [ $(cat /sys/class/thermal/thermal_zone1/temp) -gt $COOL ] && [ $w -lt 120 ]; do sleep 2; w=$((w+2)); done; fi
	t0=$(cat /sys/class/thermal/thermal_zone1/temp)
	F=$OUT/a$i.p$c.r$r
	( while :; do echo "$(cat /sys/class/thermal/thermal_zone1/temp) $(cat /sys/devices/system/cpu/cpufreq/policy4/scaling_cur_freq) $(cat /sys/class/thermal/cooling_device1/cur_state)"; sleep 0.5; done ) > $F.therm &
	SP=$!
	env $BASE ${envs//,/ } $HOME/kit-3576-$kit/charsiu_run "$M" -t 4 -f $D/prompts/p$c.txt -n 64 -c 1024 --temp 0 --ignore-eos -q --repeat $R $EXTRA >$F.out 2>$F.err
	rc=$?
	kill $SP 2>/dev/null; wait $SP 2>/dev/null
	th=$(awk -v t0=$t0 'BEGIN{mx=0;thr=0;n=0} {n++; if($1>mx)mx=$1; if($3>0)thr++} END{printf "t0=%.0f tmax=%.0f throttled=%d/%d", t0/1000, mx/1000, thr, n}' $F.therm)
	h=$(grep -v '^\[' $F.out | md5sum | cut -c1-12)
	gens=$(grep '^\[load' $F.out | sed 's/.*gen 64 tok in [0-9]* ms, \([0-9.]*\) tok\/s.*/\1/' | tr '\n' ' ')
	pr=$(grep '^\[load' $F.out | sed 's/.*prompt [0-9]* tok in \([0-9]*\) ms.*/\1/' | tr '\n' ' ')
	sl=$(grep -c 'is SLOW' $F.err); sn=$(grep -o '[0-9]* of [0-9]* submits came in under' $F.err | cut -d' ' -f1)
	q=$(grep -c 'holding the CPUs out of idle' $F.err)
	echo "a$i [$gov $kit ${envs:-none}] p$c r$r rc=$rc text $h qos=$q slow=$sl/${sn:-0} gen $gens| prompt_ms $pr| $th"
  done
 done
done | tee -a $OUT/summary.txt
