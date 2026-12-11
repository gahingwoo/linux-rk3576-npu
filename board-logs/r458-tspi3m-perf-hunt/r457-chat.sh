#!/bin/bash
# r457 D: r454's protocol (chat prompt, -n 128 -c 1024 --chat --temp 0 -t 4)
# under r454's condition and under the best one. Interleaved, stable kit.
set -u
OUT=$HOME/r457-3576/D-chat; mkdir -p $OUT
M=$HOME/r454-models/Qwen3-0.6B-Q4_0.gguf
BASE="CHARSIU_NPU=1 CHARSIU_NPU_QUANT=1 CHARSIU_NPU_W4V=1 CHARSIU_CPUS=4-7"
declare -A P
P[code]="In Python, what is the difference between a list and a tuple? Show a short example of when you would use each one."
P[story]="Write a short story about a night-shift baker who finds an unexpected note tucked inside a sack of flour."
ARMS=("ondemand|CHARSIU_NPU_IDLE=1|" "performance|CHARSIU_NPU_DMA_LATENCY_US=100|" "performance|CHARSIU_NPU_DMA_LATENCY_US=100|--spec 0" "ondemand|CHARSIU_NPU_IDLE=1|--spec 0")
setgov() { echo gahingwoo | sudo -S -p '' sh -c "for p in /sys/devices/system/cpu/cpufreq/policy*; do echo $1 > \$p/scaling_governor; done"; }
echo "r457 D $(date -Is) boot $(cat /proc/sys/kernel/random/boot_id) base $BASE" | tee $OUT/header.txt
for r in 0 1 2 3; do for p in code story; do i=0; for arm in "${ARMS[@]}"; do i=$((i+1))
	IFS='|' read -r gov envs extra <<<"$arm"
	pgrep -f 'charsiu_run|charsiu_ppl' >/dev/null && { echo "OTHER JOB"; exit 1; }
	setgov $gov; sleep 2
	F=$OUT/a$i.$p.r$r
	env $BASE $envs $HOME/kit-3576-stable/charsiu_run "$M" -t 4 -p "${P[$p]}" -n 128 -c 1024 --chat --temp 0 $extra >$F.out 2>$F.err
	echo "a$i [$gov $envs ${extra:-spec-default}] $p r$r rc=$? text $(sed '/^\[load/,$d' $F.out | md5sum | cut -c1-12) slow=$(grep -c 'is SLOW' $F.err) $(grep -m1 '^\[load' $F.out | sed 's/.*| prompt/prompt/; s/| peak.*//')"
done; done; done | tee $OUT/summary.txt
