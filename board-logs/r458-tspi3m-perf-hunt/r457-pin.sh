#!/bin/bash
# r457 H: pool affinity on the RK3576 (coordinator's suspect). One binary,
# kit-3576-pf/charsiu_run = dev 520d8b3 + uncommitted CHARSIU_POOL_FAST hunk
# (default off, so unset == dev). Governor ondemand with Armbian's tunables,
# qos held (udev rule installed). Arms differ only in pinning:
#   a1 default: no CHARSIU_CPUS, no taskset
#   a2 CHARSIU_CPUS=4-7
#   a3 taskset -c 4-7, no CHARSIU_CPUS
#   a4 default + CHARSIU_POOL_FAST=1
# Workloads: W=pub (p580 long.txt, -n 64 --ignore-eos --repeat 5 --spec 0)
#            W=chat (chat-code, -n 128 --chat, spec default)
set -u
OUT=$HOME/r457-3576/H-pin; mkdir -p $OUT
M=$HOME/r454-models/Qwen3-0.6B-Q4_0.gguf
B=$HOME/kit-3576-pf/charsiu_run
BASE="CHARSIU_NPU=1 CHARSIU_NPU_QUANT=1 CHARSIU_NPU_W4V=1"
CP="In Python, what is the difference between a list and a tuple? Show a short example of when you would use each one."
echo gahingwoo | sudo -S -p '' sh -c "for p in /sys/devices/system/cpu/cpufreq/policy*; do echo ondemand > \$p/scaling_governor; done; d=/sys/devices/system/cpu/cpufreq/ondemand; echo 1 > \$d/io_is_busy; echo 25 > \$d/up_threshold; echo 10 > \$d/sampling_down_factor; echo 200000 > \$d/sampling_rate"
echo "r457 H $(date -Is) boot $(cat /proc/sys/kernel/random/boot_id) bin md5 $(md5sum < $B | cut -c1-12) gov $(cat /sys/devices/system/cpu/cpufreq/policy4/scaling_governor) $(cat /sys/devices/system/cpu/cpufreq/ondemand/{io_is_busy,up_threshold,sampling_down_factor,sampling_rate} | tr '\n' ' ')" > $OUT/header.txt
ARMS=("a1||" "a2|CHARSIU_CPUS=4-7|" "a3||taskset -c 4-7" "a4|CHARSIU_POOL_FAST=1|")
for r in 1 2 3; do for w in pub chat; do for arm in "${ARMS[@]}"; do
	IFS='|' read -r a envs pre <<<"$arm"
	pgrep -f "kit-3576.*charsiu_ru[n]" >/dev/null && { echo OTHER JOB; exit 1; }
	w8=0; while [ $(cat /sys/class/thermal/thermal_zone1/temp) -gt 75000 ] && [ $w8 -lt 120 ]; do sleep 2; w8=$((w8+2)); done
	t0=$(cat /sys/class/thermal/thermal_zone1/temp)
	F=$OUT/$a.$w.r$r
	if [ $w = pub ]; then
		env $BASE $envs $pre $B "$M" -t 4 -f $HOME/r457-3576/prompts/p580.txt -n 64 -c 1024 --temp 0 --ignore-eos -q --repeat 5 --spec 0 >$F.out 2>$F.err
	else
		env $BASE $envs $pre $B "$M" -t 4 -p "$CP" -n 128 -c 1024 --chat --temp 0 >$F.out 2>$F.err
	fi
	rc=$?
	h=$(grep -v '^\[' $F.out | md5sum | cut -c1-12)
	gens=$(grep '^\[load' $F.out | sed 's/.*tok in [0-9]* ms, \([0-9.]*\) tok\/s | peak.*/\1/' | tr '\n' ' ')
	pr=$(grep '^\[load' $F.out | sed 's/.*prompt [0-9]* tok in \([0-9]*\) ms.*/\1/' | tr '\n' ' ')
	pin=$(grep -E "pinned to|pool's|pool on" $F.err | head -3 | tr '\n' ';' | cut -c1-160)
	echo "$a [${envs:-none} ${pre:-no-taskset}] $w r$r rc=$rc text $h t0=$((t0/1000)) gen $gens| prompt_ms $pr| $pin"
done; done; done | tee $OUT/summary.txt
