#!/bin/sh
# SPDX-License-Identifier: GPL-2.0-or-later
# Copyright (c) 2026 Jiaxing Hu <gahing@gahingwoo.com>
#
# What the Mali GPU costs and moves, on the board: malibench (OpenCL through
# rusticl) and malivk (Vulkan through panvk). The same kit for the
# TaishanPi 4M (RK3588, Mali-G610, panthor) and the TaishanPi 3M (RK3576,
# Mali-G52, panfrost).
#
#   cd /home/gahingwoo/g610 && sh board_mali.sh 2>&1 | tee mali-$(hostname).txt
#
# Sets the CPU governors and the GPU devfreq governor to performance for the
# run (sudo) and puts them back at the end. Nothing here touches the NPU
# unless NPUCMD is given.
# NPUCMD="..." (optional): a charsiu decode command line, run alone, beside
# a GPU int4 matvec loop (LOOPSECS, default 60), and alone again, to see who
# loses what on the shared DDR.
set -u
KIT=$(cd "$(dirname "$0")" && pwd)
cd "$KIT" || exit 2
export RUSTICL_ENABLE=panfrost
# panvk on Bifrost (G52) refuses to load without this; harmless on Valhall
export PAN_I_WANT_A_BROKEN_VULKAN_DRIVER=1

echo "# board_mali $(date -u +%FT%TZ) $(uname -r) $(hostname)"
echo "# model: $(tr -d '\0' < /proc/device-tree/model 2>/dev/null)"
echo "# mesa: $(dpkg-query -W -f '${Package} ${Version}\n' 'mesa-*' 'libgl1-mesa-dri' 2>/dev/null | tr '\n' ';')"
echo "# icd loaders: $(ls /etc/OpenCL/vendors/ 2>/dev/null | tr '\n' ' ') vulkan: $(ls /usr/share/vulkan/icd.d/ 2>/dev/null | tr '\n' ' ')"
echo "# gpu driver: $(lsmod | grep -E '^(panthor|panfrost) ' | cut -d' ' -f1) render: $(ls /dev/dri/ | tr '\n' ' ')"
echo "# mem: $(awk '/MemTotal|MemAvailable/ {printf "%s %d MB ", $1, $2/1024}' /proc/meminfo)"

GPUDF=$(ls -d /sys/class/devfreq/*gpu* 2>/dev/null | head -1)
CPUGOV=""
for p in /sys/devices/system/cpu/cpufreq/policy*; do
	CPUGOV="$CPUGOV $p=$(cat $p/scaling_governor)"
done
echo "# cpu governors before:$CPUGOV"
if [ -n "$GPUDF" ]; then
	GPUGOV=$(cat "$GPUDF/governor")
	echo "# gpu devfreq $GPUDF: governor $GPUGOV cur $(cat $GPUDF/cur_freq) avail $(cat $GPUDF/available_frequencies)"
else
	echo "# no gpu devfreq node"
fi
restore() {
	for pg in $CPUGOV; do
		echo "${pg#*=}" | sudo tee "${pg%%=*}/scaling_governor" > /dev/null
	done
	[ -n "$GPUDF" ] && echo "$GPUGOV" | sudo tee "$GPUDF/governor" > /dev/null
	echo "# governors restored: cpu $(cat /sys/devices/system/cpu/cpufreq/policy*/scaling_governor | tr '\n' ' ')gpu $([ -n "$GPUDF" ] && cat $GPUDF/governor)"
}
trap restore EXIT
for p in /sys/devices/system/cpu/cpufreq/policy*; do
	echo performance | sudo tee $p/scaling_governor > /dev/null
done
[ -n "$GPUDF" ] && echo performance | sudo tee "$GPUDF/governor" > /dev/null
echo "# cpu governors now: $(cat /sys/devices/system/cpu/cpufreq/policy*/scaling_governor | tr '\n' ' ')"
[ -n "$GPUDF" ] && echo "# gpu governor now: $(cat $GPUDF/governor) cur $(cat $GPUDF/cur_freq)"
temps() { echo "# temps C: $(for t in /sys/class/thermal/thermal_zone*/temp; do echo $(( $(cat $t) / 1000 )); done | tr '\n' ' ')"; }
temps

# the GPU clock, sampled through each run
fsamp() { # NAME CMD...
	n=$1
	shift
	if [ -n "$GPUDF" ]; then
		( while :; do cat $GPUDF/cur_freq; sleep 0.5; done ) > "$KIT/.freq.$n" &
		fp=$!
	fi
	"$@"
	rc=$?
	if [ -n "$GPUDF" ]; then
		kill $fp 2>/dev/null
		wait $fp 2>/dev/null
		echo "# $n gpu clock during the run (MHz): $(sort -n $KIT/.freq.$n | uniq -c | awk '{printf "%dx%d ", $1, $2/1000000}')"
		rm -f "$KIT/.freq.$n"
	fi
	echo "# $n exit $rc"
	return $rc
}

echo "## malibench (OpenCL, rusticl)"
fsamp malibench timeout 900 "$KIT/malibench" all
temps
echo "## malivk (Vulkan, panvk)"
fsamp malivk timeout 900 "$KIT/malivk" all
temps

if [ -n "${NPUCMD:-}" ]; then
	# A B A: alone, beside the GPU int4 matvec loop, alone again
	echo "## NPU decode alone / beside the GPU loop / alone"
	echo "# A alone"
	sh -c "$NPUCMD" 2>&1 | grep -E 'tok/s' | tail -2
	"$KIT/malibench" loop ${LOOPSECS:-60} > "$KIT/.loop" 2>&1 &
	lp=$!
	sleep 3
	echo "# B beside the GPU loop"
	sh -c "$NPUCMD" 2>&1 | grep -E 'tok/s' | tail -2
	kill $lp 2>/dev/null
	wait $lp 2>/dev/null
	echo "# GPU loop GB/s a second: $(grep -E 'loop t' "$KIT/.loop" | awk '{printf "%s ", $5}')"
	rm -f "$KIT/.loop"
	echo "# A alone again"
	sh -c "$NPUCMD" 2>&1 | grep -E 'tok/s' | tail -2
fi
echo "BOARD_MALI_DONE"
