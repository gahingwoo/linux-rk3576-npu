# r469: offline GPTQ int4 sidecar (wf/r76-gptq 4e4e83e) on the RK3576, TaishanPi 3M, no fan, cool gate 65 C
B=~/kit-r469; mkdir -p ~/r469 && cd ~/r469
M=~/r454-models/Qwen3-0.6B-Q4_0.gguf
echo "boot $(cut -c1-8 /proc/sys/kernel/random/boot_id) model $(md5sum $M | cut -c1-8)"
cool() { w=0; while [ $(cat /sys/class/thermal/thermal_zone1/temp) -gt 65000 ] && [ $w -lt 180 ]; do sleep 3; w=$((w+3)); done; }
E="CHARSIU_NPU=1 CHARSIU_NPU_QUANT=1 CHARSIU_NPU_W4V=1 CHARSIU_NO_WCACHE=1"
for C in long.txt long2.txt heldout3.txt; do
 for a in "A:" "B:CHARSIU_W4_FILE=$HOME/r469/q06-rtn.w4g" "C:CHARSIU_W4_FILE=$HOME/r469/q06-gptq.w4g"; do n=${a%%:*}; e=${a#*:}; cool
  echo "ppl $C $n $(env $E $e $B/charsiu_ppl $M ~/r469/$C -n 300 2>&1 | grep -oE 'fnv64 [0-9a-f]+|^ppl [0-9.]+|supplied[^,]*, [0-9]+ fell back|A16[^ ]*' | sort -u | tr '\n' ' ')"
 done
done
P=$(head -c 640 ~/r469/long.txt)
for r in 1 2 3; do for a in "A:" "C:CHARSIU_W4_FILE=$HOME/r469/q06-gptq.w4g"; do n=${a%%:*}; e=${a#*:}; cool
  env $E $e $B/charsiu_run $M -n 128 -t 4 --spec 0 -p "$P" > o.txt 2> e.txt
  echo "$r $n $(sed '/^\[load/,$d' o.txt | sha256sum | cut -c1-8) $(grep -o 'load [0-9]* ms\|staging [0-9]* ms\|prompt [0-9]* tok in [0-9]* ms\|gen [0-9]* tok in [0-9]* ms, [0-9.]* tok/s\|peak [0-9]* MB' o.txt | tr '\n' ' ')"
done; done
echo R469DONE
