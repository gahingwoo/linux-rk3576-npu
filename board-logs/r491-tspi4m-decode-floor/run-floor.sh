#!/bin/sh
# SPDX-License-Identifier: GPL-2.0-or-later
# Copyright (c) 2026 Jiaxing Hu <gahing@gahingwoo.com>
#
# The RK3588 decode floor on the board: where a W4 token goes, and three
# knobs that cut the fixed cost of a round, A/B in one boot.
#
#   ./run-floor.sh MODELDIR [REPS] 2>&1 | tee floor.txt
#
# MODELDIR holds Qwen3-0.6B-Q8_0.gguf and Qwen3-1.7B-Q8_0.gguf (the files of
# r486; the .aclip tables in this kit are for them). REPS defaults to 3.
# PPL=0 skips the hashes, BUDGET=0 the instrumented runs.
#
# Every run: CHARSIU_NO_WCACHE=1, -t 4, --spec 0, no taskset, the first 540
# bytes of long.txt as the prompt, -n 128 (the r486 protocol).
# The model arms, every knob named:
#   w8  CHARSIU_NPU=1 CHARSIU_NPU_QUANT=1 CHARSIU_NPU3588_CORES=3 CHARSIU_NPU_W4V=0
#   w4  CHARSIU_NPU=1 CHARSIU_NPU_QUANT=1 CHARSIU_NPU3588_CORES=3
#       CHARSIU_NPU3588_W4=1 CHARSIU_NPU_W4V=1 CHARSIU_NPU_W4_GROUP=1024
#       CHARSIU_NPU_KMAX=1024 CHARSIU_NPU_W4_ACLIP=<kit>/<model>.gguf.aclip
#       and on 0.6B CHARSIU_NPU_INT8_LAYERS=0-6:ffn_down,14-27:attn
# The floor arms, on top of a model arm (each =0 is written out on the base
# arm, so no arm leans on a default):
#   base   EARLY_DONE=0 USER_CLEAN=0 LEAN_HANDLES=0
#   sub    USER_CLEAN=1 LEAN_HANDLES=1            (the submit half)
#   early  EARLY_DONE=1                           (the completion half)
#   all    EARLY_DONE=1 USER_CLEAN=1 LEAN_HANDLES=1
#   all-f25, all-f45: all with CHARSIU_NPU3588_CPU_FRAC=0.25 / 0.45 (w4 0.6B;
#          base runs the default 0.35, written out)
# (each knob is CHARSIU_NPU3588_<name>.)
#
# Part 1, BUDGET (instrumented, so its tok/s is not the A/B's): on 0.6B w4,
# REPS runs each of CHARSIU_STAGES=1 (the decode stage table),
# CHARSIU_NPU3588_PROF=1 (per call: preps, packing, finis, submits, wait,
# sums; wait by shape; CPU share per call; rounds and tasks per token; jobs
# and tasks per core) and EARLY_DONE=1 PROF=1 (how long after its words the
# fence is seen: the completion path the early wait skips).
# Part 2, A/B: REPS interleaved reps, every arm once a rep, in order.
# Part 3, ppl: charsiu_ppl long.txt -n 300 on the "all" arms, token by token
# (the decode path these knobs touch) and --batch; the fnv64 must be the
# desk's (the r486 hashes, which every arm must keep).
#
# A wait that times out turns the NPU off for that process ("failed on
# core"); this script then STOPS. Reboot is the user's call.
set -u
KIT=$(cd "$(dirname "$0")" && pwd)
MD=${1:?usage: run-floor.sh MODELDIR [REPS]}
REPS=${2:-3}
PPL=${PPL:-1}
BUDGET=${BUDGET:-1}
RUN=$KIT/charsiu_run
PPLB=$KIT/charsiu_ppl
PROMPT=$(head -c 540 "$KIT/long.txt")
M06=Qwen3-0.6B-Q8_0
M17=Qwen3-1.7B-Q8_0

# r486 (same protocol): text sha256 (16) and ppl fnv64 (long.txt -n 300)
TEXT_06_W8=ce4c18cce6b52617
TEXT_06_W4=d9b1c73611ec7f1a
TEXT_17_W4=00d266171f3a3dac
DESK_06_W8=d57b915dce940114
DESK_06_W4=9e8fca7176bf8426
DESK_17_W4=9d799f392c0b7a8a

for m in $M06 $M17; do
	[ -f "$MD/$m.gguf" ] || { echo "no $MD/$m.gguf"; exit 2; }
	[ -f "$KIT/$m.gguf.aclip" ] || { echo "no $KIT/$m.gguf.aclip"; exit 2; }
done

COMMON="CHARSIU_NO_WCACHE=1 CHARSIU_NPU=1 CHARSIU_NPU_QUANT=1 CHARSIU_NPU3588_CORES=3"
model_env() { # MODEL WIDTH
	case $2 in
	w8) echo "$COMMON CHARSIU_NPU_W4V=0" ;;
	w4)
		x="$COMMON CHARSIU_NPU3588_W4=1 CHARSIU_NPU_W4V=1 CHARSIU_NPU_W4_GROUP=1024"
		x="$x CHARSIU_NPU_KMAX=1024 CHARSIU_NPU_W4_ACLIP=$KIT/$1.gguf.aclip"
		[ "$1" = $M06 ] && x="$x CHARSIU_NPU_INT8_LAYERS=0-6:ffn_down,14-27:attn"
		echo "$x" ;;
	esac
}
floor_env() { # ARM
	P=CHARSIU_NPU3588_
	case $1 in
	base)    echo "${P}EARLY_DONE=0 ${P}USER_CLEAN=0 ${P}LEAN_HANDLES=0 ${P}CPU_FRAC=0.35" ;;
	sub)     echo "${P}EARLY_DONE=0 ${P}USER_CLEAN=1 ${P}LEAN_HANDLES=1 ${P}CPU_FRAC=0.35" ;;
	early)   echo "${P}EARLY_DONE=1 ${P}USER_CLEAN=0 ${P}LEAN_HANDLES=0 ${P}CPU_FRAC=0.35" ;;
	all)     echo "${P}EARLY_DONE=1 ${P}USER_CLEAN=1 ${P}LEAN_HANDLES=1 ${P}CPU_FRAC=0.35" ;;
	all-f25) echo "${P}EARLY_DONE=1 ${P}USER_CLEAN=1 ${P}LEAN_HANDLES=1 ${P}CPU_FRAC=0.25" ;;
	all-f45) echo "${P}EARLY_DONE=1 ${P}USER_CLEAN=1 ${P}LEAN_HANDLES=1 ${P}CPU_FRAC=0.45" ;;
	esac
}

dead() { # FILE
	if grep -q "failed on core" "$1"; then
		echo "STOP: an NPU job failed in $1:"
		grep "failed on core" "$1"
		echo "the NPU is off for that process; nothing else is run. Reboot is the user's call."
		exit 3
	fi
}

temps() {
	t=""
	for z in /sys/class/thermal/thermal_zone*/temp; do
		[ -r "$z" ] && t="$t $(( $(cat "$z") / 1000 ))"
	done
	echo "# temps C:$t"
}

# one generation: MODEL WIDTH ARM TAG [EXTRA ENV...]; prints the hash and the timing
# line. It runs in $(...), so the caller checks e-TAG.txt with dead (an exit here
# would leave only the subshell).
gen() {
	m=$1; wd=$2; a=$3; tag=$4; shift 4
	# shellcheck disable=SC2046
	env $(model_env "$m" "$wd") $(floor_env "$a") "$@" "$RUN" "$MD/$m.gguf" -n 128 -t 4 \
		--spec 0 -p "$PROMPT" > "o-$tag.txt" 2> "e-$tag.txt"
	h=$(sed '/^\[load /,$d' "o-$tag.txt" | sha256sum | cut -c1-16)
	l=$(grep -o 'prompt [0-9]* tok in [0-9]* ms\|gen [0-9]* tok in [0-9]* ms, [0-9.]* tok/s\|peak [0-9]* MB' "o-$tag.txt" | tr '\n' ' ')
	echo "$h $l"
}

want_text() { # MODEL WIDTH
	case $1-$2 in
	$M06-w8) echo $TEXT_06_W8 ;; $M06-w4) echo $TEXT_06_W4 ;; $M17-w4) echo $TEXT_17_W4 ;;
	esac
}

echo "# run-floor $(sha256sum "$RUN" | cut -c1-12) charsiu_run, $(sha256sum "$PPLB" | cut -c1-12) charsiu_ppl, $(date -u +%FT%TZ) $(uname -r) boot $(cut -c1-8 /proc/sys/kernel/random/boot_id)"
echo "# rocket: $(grep -o '^rocket .*' /proc/modules 2>/dev/null || echo 'built in or absent') srcversion $(cat /sys/module/rocket/srcversion 2>/dev/null || echo none)"
echo "# governors: $(cat /sys/devices/system/cpu/cpufreq/policy*/scaling_governor 2>/dev/null | sort | uniq -c | tr '\n' ' ')"
for g in /sys/devices/system/cpu/cpufreq/policy*/scaling_governor; do
	[ "$(cat "$g")" = performance ] && continue
	if [ -w "$g" ]; then echo performance > "$g"; else echo "# WARN: $g is $(cat "$g") and not writable"; fi
done
echo "# npu devfreq: $(cat /sys/class/devfreq/fdab0000.npu/cur_freq 2>/dev/null) cur, $(cat /sys/class/devfreq/fdab0000.npu/min_freq 2>/dev/null) min"
echo "# npu irqs: $(grep -i npu /proc/interrupts | awk '{print $1}' | tr -d ':' | while read -r i; do printf '%s->%s ' "$i" "$(cat /proc/irq/"$i"/smp_affinity_list 2>/dev/null)"; done)"
echo "# other NPU users: $(pgrep -a 'charsiu|rknn' | grep -v run-floor || echo none)"
temps

# first contact: one short run of the all arm on each model
for m in $M06 $M17; do
	r=$(gen $m w4 all smoke-$m); dead e-smoke-$m.txt
	echo "# smoke $m w4 all: $r | $(grep -o 'floor knobs: .*' e-smoke-$m.txt | head -1)"
done

if [ "$BUDGET" = 1 ]; then
	echo "## part 1: budget, $M06 w4 base (instrumented runs)"
	for rep in $(seq "$REPS"); do
		r=$(gen $M06 w4 base st-$rep CHARSIU_STAGES=1); dead e-st-$rep.txt
		echo "stages $rep $r"
		r=$(gen $M06 w4 base prof-$rep CHARSIU_NPU3588_PROF=1); dead e-prof-$rep.txt
		echo "prof $rep $r"
		r=$(gen $M06 w4 early lead-$rep CHARSIU_NPU3588_PROF=1); dead e-lead-$rep.txt
		echo "lead $rep $r"
	done
	echo "### the stage table of rep $REPS (token loop; 'charsiu stages:' is decode)"
	sed -n '/^charsiu stages:/,/quantising x/p' "e-st-$REPS.txt" | tail -17
	echo "### PROF of rep $REPS"
	grep -E 'NPU:|rounds:|per call, us|wait by shape|CPU share|out prep at|sync bytes|per core|register cache' "e-prof-$REPS.txt"
	echo "### the early wait under PROF, every rep"
	for rep in $(seq "$REPS"); do
		grep -E 'floor knobs|fence seen' "e-lead-$rep.txt" | sed "s/^/rep $rep: /"
	done
	temps
fi

echo "## part 2: A/B, interleaved; text hash must equal the r486 one of its model arm"
for rep in $(seq "$REPS"); do
	for spec in "$M06 w4 base" "$M06 w4 sub" "$M06 w4 early" "$M06 w4 all" "$M06 w4 all-f25" \
		    "$M06 w4 all-f45" "$M06 w8 base" "$M06 w8 all" "$M17 w4 base" "$M17 w4 all"; do
		# shellcheck disable=SC2086
		set -- $spec
		r=$(gen "$1" "$2" "$3" "$1-$2-$3-$rep"); dead "e-$1-$2-$3-$rep.txt"
		w=$(want_text "$1" "$2")
		ok=DIFFERS; [ "${r%% *}" = "$w" ] && ok=same
		echo "$rep $1 $2 $3 $r text $ok"
		grep -o 'floor knobs: .*' "e-$1-$2-$3-$rep.txt" | head -1 | sed 's/^/    /'
	done
	temps
done

if [ "$PPL" = 1 ]; then
	echo "## part 3: ppl, long.txt -n 300, logits fnv64 against the desk"
	for spec in "$M06 w4 all $DESK_06_W4" "$M06 w4 all-f25 $DESK_06_W4" "$M06 w4 all-f45 $DESK_06_W4" \
		    "$M06 w8 all $DESK_06_W8" "$M17 w4 all $DESK_17_W4"; do
		# shellcheck disable=SC2086
		set -- $spec
		for mode in token batch; do
			case $3 in all-f*) [ $mode = batch ] && continue ;; esac
			b=; [ $mode = batch ] && b=--batch
			f="p-$1-$2-$3-$mode.txt"
			# shellcheck disable=SC2046
			env $(model_env "$1" "$2") $(floor_env "$3") "$PPLB" "$MD/$1.gguf" "$KIT/long.txt" \
				-n 300 $b > "$f" 2>&1
			dead "$f"
			got=$(grep -o 'fnv64 [0-9a-f]*' "$f" | head -1 | cut -d' ' -f2)
			p=$(grep '^ppl' "$f" | cut -d' ' -f2)
			echo "ppl $1 $2 $3 $mode $p fnv64 ${got:-NONE} desk $4 $([ "$got" = "$4" ] && echo MATCH || echo DIFFERS) | $(grep -o 'floor knobs: .*' "$f" | head -1)"
		done
	done
	temps
fi
echo FLOORDONE
