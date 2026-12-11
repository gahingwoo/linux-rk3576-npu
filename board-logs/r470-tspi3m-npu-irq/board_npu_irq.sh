#!/bin/bash
# Copyright (c) 2026 Jiaxing Hu <gahing@gahingwoo.com>
# SPDX-License-Identifier: GPL-2.0
#
# WHICH CORE TAKES THE NPU'S INTERRUPT, AS AN ARM. RK3576 decode.
#
# rocket finishes every task in a threaded interrupt handler: the hard IRQ
# wakes the irq thread, which either writes the next task's registers
# (rocket_job_handle_irq, one round trip a task) or detaches the IOMMU and
# signals the job's fence. The scheduler's credit limit is 1 a core, so the
# NEXT job on that core cannot start until that path has run. The per task
# resubmit, the detach and the fence signal run wherever the NPU IRQ is
# routed, and the GIC routes a default mask to CPU 0, which on the RK3576 is
# an A53. The fence callback then queues the scheduler's next run_job (the
# next job's IOMMU attach) on an unbound workqueue from that CPU; where its
# worker runs is NOT read here, which is what the WQMASK arm is for.
#
# The RK3588 measured the same question in r446 (TaishanPi 4M, IRQs on cpu0,
# an A55): a tiny 3 core job 88 us on cpu0, 69 us on cpu7; Qwen3-0.6B decode
# 27.18-27.22 tok/s -> 27.80-28.02 with the IRQs on cpu7, text identical. It
# has never been measured on the RK3576, where decode is 113 calls a token,
# about 80-100 us of each call beyond its weight bytes (r458 stage table).
#
# NOTHING IN THE BINARY CHANGES. Every arm runs the same charsiu_run with the
# same environment; only /proc/irq/N/smp_affinity_list moves between runs.
# The generated text must be one hash across all arms -- a different hash is
# a FAILED arm, not a speed result.
#
# usage: board_npu_irq.sh ROUNDS ARM [ARM...]
#   ARM      NAME:CPUS[:WQMASK[:ENV=V,ENV=V]]
#            e.g.  cpu0:0  cpu7:7  big:4-7  cpu7w:7:f0  c7r:7::CHARSIU_CPUS=4-6
#            CPUS goes to every NPU IRQ's smp_affinity_list; "keep" leaves
#            the boot value. WQMASK (hex) goes to the unbound workqueue
#            cpumask (/sys/devices/virtual/workqueue/cpumask); empty or absent
#            puts the boot value back. ENV is that arm's own environment,
#            after the base and ENVX (no commas inside a value).
#   env      RUN=path of charsiu_run (default ~/kit-3576-dev/charsiu_run)
#            JOBCOST=path of npu_job_cost.aarch64: also time a tiny job per
#              arm (the four submit arms and the task chain sweep)
#            MODEL (default ~/r454-models/Qwen3-0.6B-Q4_0.gguf)
#            CORPUS (default ~/r457-3576/long.txt), BYTES (default 580,
#              the r458 prompt of 128 tokens), R (repeats a run, default 5)
#            COOL=millidegrees: wait up to 120 s for thermal_zone1 to fall
#              under it before each run (the 3M has no fan)
#            ENVX="CHARSIU_X=1 ..." extra environment for every arm
#   needs    sudo without a password prompt (sudo -n) for the two writes;
#            the boot values are restored on exit, whatever happens.
#
# Protocol is r431/r458's: long.txt prefix, -t 4 -n 64 -c 1024 --temp 0
# --ignore-eos -q --repeat R --spec 0, CHARSIU_NPU=1 CHARSIU_NPU_QUANT=1
# CHARSIU_NPU_W4V=1 CHARSIU_CPUS=4-7. Arms interleaved inside each round.
set -u

[ $# -ge 2 ] || { sed -n '/^# usage:/,/^# Protocol/p' "$0" | sed 's/^# \{0,1\}//'; exit 2; }
ROUNDS=$1; shift
RUN=${RUN:-$HOME/kit-3576-dev/charsiu_run}
MODEL=${MODEL:-$HOME/r454-models/Qwen3-0.6B-Q4_0.gguf}
CORPUS=${CORPUS:-$HOME/r457-3576/long.txt}
BYTES=${BYTES:-580}; R=${R:-5}; ENVX=${ENVX:-}
BASE="CHARSIU_NPU=1 CHARSIU_NPU_QUANT=1 CHARSIU_NPU_W4V=1 CHARSIU_CPUS=4-7"
OUT=$HOME/charsiu-board/npu-irq-$(date +%Y%m%d-%H%M%S)
WQ=/sys/devices/virtual/workqueue/cpumask
TZ1=/sys/class/thermal/thermal_zone1/temp

for f in "$RUN" "$MODEL" "$CORPUS"; do
	[ -r "$f" ] || { echo "missing: $f"; exit 1; }
done
sudo -n true 2>/dev/null || { echo "needs sudo -n (no password prompt)"; exit 1; }

# rocket's cores register their IRQ under the device name, NNNNNNNN.npu
IRQS=$(awk '$NF ~ /\.npu$/ {sub(":","",$1); print $1}' /proc/interrupts | tr '\n' ' ')
[ -n "$IRQS" ] || { echo "no NPU IRQ in /proc/interrupts; read it by hand"; exit 1; }

declare -A ORIG
for i in $IRQS; do ORIG[$i]=$(cat /proc/irq/$i/smp_affinity_list); done
WQORIG=$(cat $WQ 2>/dev/null || echo "")
restore() {
	for i in $IRQS; do echo "${ORIG[$i]}" | sudo -n tee /proc/irq/$i/smp_affinity_list >/dev/null; done
	[ -n "$WQORIG" ] && echo "$WQORIG" | sudo -n tee $WQ >/dev/null
	echo "restored: $(for i in $IRQS; do printf 'irq %s -> %s; ' $i "$(cat /proc/irq/$i/smp_affinity_list)"; done)wq $(cat $WQ 2>/dev/null)"
}
trap restore EXIT

place() {   # CPUS WQMASK
	for i in $IRQS; do
		if [ "$1" = keep ]; then
			echo "${ORIG[$i]}" | sudo -n tee /proc/irq/$i/smp_affinity_list >/dev/null
		else
			echo "$1" | sudo -n tee /proc/irq/$i/smp_affinity_list >/dev/null ||
				{ echo "could not move irq $i to $1"; exit 1; }
		fi
	done
	if [ -n "$WQORIG" ]; then
		echo "${2:-$WQORIG}" | sudo -n tee $WQ >/dev/null ||
			{ echo "could not set the workqueue cpumask to ${2:-$WQORIG}"; exit 1; }
	fi
}

# every NPU interrupt so far, all CPUs: the numeric columns after "NN:"
irqcount() {
	awk -v l=" $IRQS " '{n=$1; sub(":","",n)} index(l, " " n " ") {
		for (k = 2; k <= NF && $k ~ /^[0-9]+$/; k++) s += $k } END { print s + 0 }' /proc/interrupts
}

mkdir -p "$OUT"
P=$OUT/prompt.txt
head -c "$BYTES" "$CORPUS" | tr '\n' ' ' > "$P"
{
echo "board_npu_irq $(date -Is) boot $(cat /proc/sys/kernel/random/boot_id) $(uname -r) as $(id -un)"
echo "run $RUN md5 $(md5sum < "$RUN" | cut -c1-12)  model md5 $(md5sum < "$MODEL" | cut -c1-12)"
echo "prompt: first $BYTES bytes of $CORPUS; R=$R; base $BASE; extra ${ENVX:-none}"
echo "npu irqs: $(for i in $IRQS; do printf '%s (%s, boot %s) ' $i "$(awk -v n="$i:" '$1==n{print $NF}' /proc/interrupts)" "${ORIG[$i]}"; done)"
echo "workqueue cpumask at boot: ${WQORIG:-unreadable}"
echo "governor: $(cat /sys/devices/system/cpu/cpufreq/policy*/scaling_governor | tr '\n' ' ')"
echo "arms: $*"
} | tee "$OUT/header.txt"

for r in $(seq 1 "$ROUNDS"); do
	for arm in "$@"; do
		IFS=: read -r name cpus wqm aenv <<<"$arm"
		pgrep -f 'charsiu_run|charsiu_ppl|charsiu_serve' >/dev/null &&
			{ echo "ANOTHER NPU JOB IS RUNNING, stopping"; exit 1; }
		place "$cpus" "$wqm"
		sleep 1
		if [ -n "${COOL:-}" ]; then
			w=0
			while [ "$(cat $TZ1)" -gt "$COOL" ] && [ $w -lt 120 ]; do sleep 2; w=$((w+2)); done
		fi
		t0=$(cat $TZ1)
		F=$OUT/$name.r$r
		c0=$(irqcount)
		env $BASE $ENVX ${aenv//,/ } "$RUN" "$MODEL" -t 4 -f "$P" -n 64 -c 1024 --temp 0 \
			--ignore-eos -q --repeat "$R" --spec 0 >"$F.out" 2>"$F.err"
		rc=$?
		c1=$(irqcount)
		t1=$(cat $TZ1)
		# the text is stdout minus every line that starts with "[" (timings)
		h=$(grep -v '^\[' "$F.out" | md5sum | cut -c1-12)
		gens=$(grep '^\[load' "$F.out" | sed 's/.*gen [0-9]* tok in [0-9]* ms, \([0-9.]*\) tok\/s.*/\1/' | tr '\n' ' ')
		pr=$(grep '^\[load' "$F.out" | sed 's/.*prompt [0-9]* tok in \([0-9]*\) ms.*/\1/' | tr '\n' ' ')
		q=$(grep -c 'holding the CPUs out of idle' "$F.err")
		echo "$name [irq $cpus wq ${wqm:-boot} env ${aenv:-none}] r$r rc=$rc text $h qos=$q irqs=$((c1 - c0)) gen $gens| prompt_ms $pr| C $((t0 / 1000))->$((t1 / 1000))"
		if [ -n "${JOBCOST:-}" ]; then
			"$JOBCOST" 400 > "$F.jobcost" 2>&1
			echo "$name r$r jobcost: $(grep -E '^ +(1|2|4|8|16) +[0-9.]+ +[0-9.]+$' "$F.jobcost" | awk '{printf "%st=%sus ", $1, $2}')$(grep -E '^  [AD] ' "$F.jobcost" | sed -E 's/^  ([AD]) .* ([0-9]+\.[0-9]+) us.*/\1=\2us/' | tr '\n' ' ')"
		fi
	done
done | tee -a "$OUT/summary.txt"
echo "logs in $OUT"
