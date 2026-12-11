# r462: wf/r88-hybrid-split (CPU takes part of a decode call's channels), TaishanPi 4M, no fan
B=~/kit-r462; mkdir -p ~/r462 && cd ~/r462
P=$(cat ~/r435/p128.txt)
echo "boot $(cut -c1-8 /proc/sys/kernel/random/boot_id) gov $(cat /sys/devices/system/cpu/cpu4/cpufreq/scaling_governor) temps $(cat /sys/class/thermal/thermal_zone1/temp)"
run() { n=$1; shift; envs=""; while [ "$1" != "--" ]; do envs="$envs $1"; shift; done; shift
  env CHARSIU_NPU=1 CHARSIU_NPU_QUANT=1 CHARSIU_NPU_W4V=0 CHARSIU_NPU3588_CORES=3 $envs $B/charsiu_run "$@" > o.txt 2> e.txt
  echo "$r $n $(sed '/^\[load/,$d' o.txt | sha256sum | cut -c1-8) $(grep -o 'prompt [0-9]* tok in [0-9]* ms\|gen [0-9]* tok in [0-9]* ms, [0-9.]* tok/s' o.txt | tr '\n' ' ') $(grep -o 'CPU share[^|]*us a call' e.txt | head -1) T=$(cat /sys/class/thermal/thermal_zone1/temp)"; }
for M in Qwen3-0.6B-Q4_0 Qwen3-1.7B-Q4_0; do
  echo "## $M -n 128 greedy"
  for r in 1 2 3; do
    run f0 CHARSIU_NPU3588_CPU_FRAC=0 -- ~/r440/$M.gguf -n 128 -t 4 --spec 0 -p "$P"
    for f in 0.1 0.2 0.35 0.5; do run f$f CHARSIU_NPU3588_CPU_FRAC=$f CHARSIU_NPU3588_CPU_FRAC_HEAD=0 -- ~/r440/$M.gguf -n 128 -t 4 --spec 0 -p "$P"; done
    run f0.2h0.2 CHARSIU_NPU3588_CPU_FRAC=0.2 CHARSIU_NPU3588_CPU_FRAC_HEAD=0.2 -- ~/r440/$M.gguf -n 128 -t 4 --spec 0 -p "$P"
  done
done
for f in 0 0.35; do echo "ppl f=$f $(env CHARSIU_NPU=1 CHARSIU_NPU_QUANT=1 CHARSIU_NPU3588_CORES=3 CHARSIU_NPU3588_CPU_FRAC=$f $B/charsiu_ppl ~/r440/Qwen3-0.6B-Q4_0.gguf ~/kit-even/long.txt -n 64 2>&1 | grep -oE 'fnv64 [0-9a-f]+|^ppl [0-9.]+' | tr '\n' ' ')"; done
echo R462DONE
