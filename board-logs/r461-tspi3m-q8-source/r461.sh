# r461: Qwen3-0.6B int4 on the NPU from a Q8_0 source file vs the Q4_0 file, TaishanPi 3M, no fan, cool gate 65 C
K=~/kit-3576-dev; mkdir -p ~/r461 && cd ~/r461
echo "boot $(cut -c1-8 /proc/sys/kernel/random/boot_id) gov $(cat /sys/devices/system/cpu/cpu4/cpufreq/scaling_governor) charsiu $(md5sum $K/charsiu_ppl | cut -c1-8) q4 $(md5sum ~/r454-models/Qwen3-0.6B-Q4_0.gguf | cut -c1-8) q8 $(md5sum ~/r461-models/Qwen3-0.6B-Q8_0.gguf | cut -c1-8)"
cool() { w=0; while [ $(cat /sys/class/thermal/thermal_zone1/temp) -gt 65000 ] && [ $w -lt 180 ]; do sleep 3; w=$((w+3)); done; }
E="CHARSIU_NPU=1 CHARSIU_NPU_QUANT=1 CHARSIU_NPU_W4V=1"
for C in long long2; do for F in r454-models/Qwen3-0.6B-Q4_0 r461-models/Qwen3-0.6B-Q8_0; do cool
  echo "ppl $C $(basename $F) $(env $E $K/charsiu_ppl ~/$F.gguf ~/r461/$C.txt -n 300 2>&1 | grep -oE 'fnv64 [0-9a-f]+|^ppl [0-9.]+|refused|A16[^,]*|w4a16[^,]*' | sort -u | tr '\n' ' ')"
done; done
P=$(head -c 640 ~/r461/long.txt)
for r in 1 2 3; do for F in r454-models/Qwen3-0.6B-Q4_0 r461-models/Qwen3-0.6B-Q8_0; do cool
  env $E $K/charsiu_run ~/$F.gguf -n 128 -t 4 --spec 0 -p "$P" > o.txt 2> e.txt
  echo "run $r $(basename $F) $(sed '/^\[load/,$d' o.txt | sha256sum | cut -c1-8) $(grep -o 'staging [0-9]* ms\|prompt [0-9]* tok in [0-9]* ms\|gen [0-9]* tok in [0-9]* ms, [0-9.]* tok/s\|peak [0-9]* MB' o.txt | tr '\n' ' ')"
done; done
sed '/^\[load/,$d' o.txt | head -c 400; echo
echo R461DONE
