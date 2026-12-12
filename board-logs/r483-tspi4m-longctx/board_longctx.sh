#!/bin/sh
# Copyright (c) 2026 Jiaxing Hu <gahing@gahingwoo.com>
# SPDX-License-Identifier: GPL-2.0
#
# DECODE SPEED AGAINST CONTEXT POSITION, ONE BOARD, ONE BOOT.
#
# The KV cache is fp32 by default: Qwen3-0.6B reads 28 layers x 8 kv heads x
# 128 x 4 bytes x 2 = 229 KB per live position per decode token, 470 MB at
# 2048 and 917 MB at 4000 -- more than the w8a8 weights. This measures what
# that costs, with the half cache (CHARSIU_KV16=1, ppl +0.5..1.1% priced in
# c75e540 on wf/r88-long-ctx) as the second arm, interleaved per position.
#
# Part 1: dattn_bench, the shipped decode attention kernels alone at each
#         position (random data, no model), serial and pooled.
# Part 2: charsiu_run, a raw prompt cut to about P tokens, then 64 greedy
#         tokens, --spec 0. The decode position is the "prompt N tok" it
#         prints; the rate is its "gen ... tok/s".
#
#   ./board_longctx.sh MODEL.gguf [POSITIONS] [REPS] > longctx.txt
#
# RK3588: run as is (the runner's W4V=0 CORES=3 defaults are set here too).
# RK3576: CHARSIU_SOC=rk3576 ./board_longctx.sh ... (int4, two cores).
# One job on the board at a time. Wall time is dominated by the 4000-token
# prefills: about 2 x REPS of them.
set -u
KIT=$(cd "$(dirname "$0")" && pwd)
M=${1:?model.gguf}
POS=${2:-"16 512 1024 2048 4000"}
REPS=${3:-2}
SOC=${CHARSIU_SOC:-$(grep -qa rk3588 /proc/device-tree/compatible && echo rk3588 || echo rk3576)}
if [ "$SOC" = rk3588 ]; then
	export CHARSIU_NPU_W4V=${CHARSIU_NPU_W4V:-0}
	export CHARSIU_NPU3588_CORES=${CHARSIU_NPU3588_CORES:-3}
	DEV=/sys/class/devfreq/fdab0000.npu
	[ -w $DEV/min_freq ] && cat $DEV/max_freq > $DEV/min_freq
fi
CORPUS=$KIT/corpus.txt
echo "soc $SOC model $(basename "$M") $(md5sum "$M" | cut -c1-8) positions $POS reps $REPS"
uname -r; date -u
for z in /sys/class/thermal/thermal_zone*/temp; do printf '%s ' "$(cat $z)"; done; echo
cat /sys/devices/system/cpu/cpu*/cpufreq/scaling_governor | sort | uniq -c

echo "== part 1: dattn_bench (attention alone, random data)"
"$KIT/dattn_bench.aarch64" -p 1,512,1024,2048,4000 -m 1 -T 4 -r 7
echo "rc=$?"

echo "== part 2: charsiu_run decode vs position, arms fp32 | kv16"
# about 0.75 words a token on English prose: cut P*0.75 words of the corpus
# repeated; the printed prompt count is the real position
mkp() {
	w=$(( $1 * 3 / 4 )); [ $w -lt 4 ] && w=4
	yes "$(cat "$CORPUS")" 2>/dev/null | tr -s ' \n' ' ' | cut -d' ' -f1-$w
}
for r in $(seq 1 "$REPS"); do
	for p in $POS; do
		mkp "$p" > /tmp/longctx_p$p.txt
		for arm in fp32 kv16; do
			[ $arm = kv16 ] && K=1 || K=0
			out=$(CHARSIU_KV16=$K "$KIT/charsiu_run.aarch64" -m "$M" \
				-f /tmp/longctx_p$p.txt -n 64 -c 4200 --spec 0 2>&1)
			rc=$?
			line=$(printf '%s\n' "$out" | grep -E '^prompt [0-9]+ tok' | tail -1)
			sha=$(printf '%s\n' "$out" | grep -vE '^\[|^prompt |^charsiu:' | sha256sum | cut -c1-12)
			t=$(cat /sys/class/thermal/thermal_zone0/temp)
			echo "rep $r pos~$p arm $arm rc $rc temp $t text $sha | $line"
		done
	done
done
