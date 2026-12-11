# r473: int4 group scales by activation-weighted error (wf/r76-calib-scales 3dbe66b, CHARSIU_NPU_W4_ACLIP) on the RK3576, TaishanPi 3M, no fan, cool gate 65 C
K=~/kit-r473; mkdir -p ~/r473 && cd ~/r473
cool() { w=0; while [ $(cat /sys/class/thermal/thermal_zone1/temp) -gt 65000 ] && [ $w -lt 180 ]; do sleep 3; w=$((w+3)); done; }
E="CHARSIU_NPU=1 CHARSIU_NPU_QUANT=1 CHARSIU_NPU_W4V=1"
echo "boot $(cut -c1-8 /proc/sys/kernel/random/boot_id)"
for pair in "Qwen3-0.6B-Q4_0 q06" "Llama-3.2-1B-Instruct-Q4_0-pure l1b" "Qwen3-1.7B-Q4_0 q17"; do set -- $pair
 for C in long long2; do [ $2 = q17 ] && [ $C = long2 ] && continue
  cool; echo "ppl $1 $C A $(env $E $K/charsiu_ppl ~/r454-models/$1.gguf ~/r469/$C.txt -n 300 2>&1 | grep -oE 'fnv64 [0-9a-f]+|^ppl [0-9.]+' | tr '\n' ' ')"
  cool; echo "ppl $1 $C B $( (/usr/bin/time -f 'wall %e s' env $E CHARSIU_NPU_W4_ACLIP=~/r473/$2.calib.sq CHARSIU_NPU_W4_ACLIP_MEAN=1 $K/charsiu_ppl ~/r454-models/$1.gguf ~/r469/$C.txt -n 300) 2>&1 | grep -oE 'fnv64 [0-9a-f]+|^ppl [0-9.]+|wall [0-9.]+ s|ACLIP[^,]*' | tr '\n' ' ')"
 done
done
P=$(head -c 640 ~/r469/long.txt)
for r in 1 2; do for a in "A:" "B:CHARSIU_NPU_W4_ACLIP=$HOME/r473/q06.calib.sq CHARSIU_NPU_W4_ACLIP_MEAN=1"; do n=${a%%:*}; e=${a#*:}; cool
  env $E $e $K/charsiu_run ~/r454-models/Qwen3-0.6B-Q4_0.gguf -n 128 -t 4 --spec 0 -p "$P" > o.txt 2> e.txt
  echo "$r $n $(sed '/^\[load/,$d' o.txt | sha256sum | cut -c1-8) $(grep -o 'load [0-9]* ms\|staging [0-9]* ms\|prompt [0-9]* tok in [0-9]* ms\|gen [0-9]* tok in [0-9]* ms, [0-9.]* tok/s\|peak [0-9]* MB' o.txt | tr '\n' ' ')"
done; done
echo R473DONE
