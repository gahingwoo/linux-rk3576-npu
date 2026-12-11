# r460: the nucleus sort (r459) on the RK3576, TaishanPi 3M, no fan; COOL gate 65 C before every run
B=~/kit-r460; mkdir -p ~/r460 && cd ~/r460
P=$(head -c 640 ~/kit-3576-dev/long.txt 2>/dev/null || head -c 640 ~/r454-3576/long.txt)
echo "boot $(cut -c1-8 /proc/sys/kernel/random/boot_id) gov $(cat /sys/devices/system/cpu/cpu4/cpufreq/scaling_governor) idle temp $(cat /sys/class/thermal/thermal_zone1/temp)"
cool() { w=0; while [ $(cat /sys/class/thermal/thermal_zone1/temp) -gt 65000 ] && [ $w -lt 180 ]; do sleep 3; w=$((w+3)); done; }
run() { n=$1; bin=$2; shift 2; cool; t0=$(cat /sys/class/thermal/thermal_zone1/temp)
  env CHARSIU_NPU=1 CHARSIU_NPU_QUANT=1 CHARSIU_NPU_W4V=1 $B/$bin "$@" > o.txt 2> e.txt
  echo "$r $n $(sed '/^\[load/,$d' o.txt | sha256sum | cut -c1-8) $(grep -o 'prompt [0-9]* tok in [0-9]* ms\|gen [0-9]* tok in [0-9]* ms, [0-9.]* tok/s' o.txt | tr '\n' ' ') t0=$t0 t1=$(cat /sys/class/thermal/thermal_zone1/temp)"; }
M=~/r454-models/Qwen3-0.6B-Q4_0.gguf
for r in 1 2 3 4; do
  run base-s base/charsiu_run $M -n 128 -t 4 --spec 0 --temp 0.7 --seed 7 -p "$P"
  run head-s head/charsiu_run $M -n 128 -t 4 --spec 0 --temp 0.7 --seed 7 -p "$P"
  run base-g base/charsiu_run $M -n 128 -t 4 --spec 0 -p "$P"
  run head-g head/charsiu_run $M -n 128 -t 4 --spec 0 -p "$P"
done
echo R460DONE
