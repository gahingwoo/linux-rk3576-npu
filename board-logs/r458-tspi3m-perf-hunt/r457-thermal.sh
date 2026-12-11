#!/bin/bash
# r457 F: one best-config run (performance, qos held) with big-core temp,
# big-core clock and cpufreq cooling state sampled every 0.5 s.
OUT=$HOME/r457-3576/F-thermal; mkdir -p $OUT
pgrep -f "kit-3576.*charsiu_run" >/dev/null && { echo OTHER JOB; exit 1; }
echo gahingwoo | sudo -S -p "" sh -c "for p in /sys/devices/system/cpu/cpufreq/policy*; do echo performance > \$p/scaling_governor; done"
( while :; do echo "$(date +%s.%N | cut -c1-14) big=$(cat /sys/class/thermal/thermal_zone1/temp) ddr=$(cat /sys/class/thermal/thermal_zone5/temp) npu=$(cat /sys/class/thermal/thermal_zone4/temp) f4=$(cat /sys/devices/system/cpu/cpufreq/policy4/scaling_cur_freq) max4=$(cat /sys/devices/system/cpu/cpufreq/policy4/scaling_max_freq) cd0=$(cat /sys/class/thermal/cooling_device0/cur_state) cd1=$(cat /sys/class/thermal/cooling_device1/cur_state)"; sleep 0.5; done ) > $OUT/samples.txt &
S=$!
sleep 3
env CHARSIU_NPU=1 CHARSIU_NPU_QUANT=1 CHARSIU_NPU_W4V=1 CHARSIU_CPUS=4-7 CHARSIU_NPU_DMA_LATENCY_US=100 $HOME/kit-3576-stable/charsiu_run $HOME/r454-models/Qwen3-0.6B-Q4_0.gguf -t 4 -f $HOME/r457-3576/prompts/p580.txt -n 64 -c 1024 --temp 0 --ignore-eos -q --repeat 5 --spec 0 > $OUT/run.out 2> $OUT/run.err
sleep 2; kill $S
grep "^\[load" $OUT/run.out | sed "s/.*gen/gen/"
awk "{for(i=2;i<=NF;i++){split(\$i,a,\"=\"); v[a[1]]=v[a[1]]\" \"a[2]}} END{for(k in v) print k\":\"v[k]}" $OUT/samples.txt | cut -c1-400
