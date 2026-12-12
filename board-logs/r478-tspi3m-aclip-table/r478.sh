# r478: RK3576, TaishanPi 3M, no fan, cool gate 65 C. wf/r76-ship 8b268a5 (kit built as r476, renumbered).
# (1) the first prompt under a slow quantiser: lazy vs eager staging
# (2) the ACLIP step table as a default: the search's codes at the plain staging cost
# kit ~/kit-r478: charsiu_run charsiu_ppl (static, wf/r76-ship 8b268a5),
#   Qwen3-0.6B-Q4_0.gguf.aclip Qwen3-0.6B-Q8_0.gguf.aclip q06.calib.sq
# corpora ~/r469/{long,long2,heldout3}.txt; models ~/r454-models (Q4_0), ~/r461-models (Q8_0)
B=~/kit-r478; mkdir -p ~/r478/m && cd ~/r478
ln -sf ~/r454-models/Qwen3-0.6B-Q4_0.gguf ~/r461-models/Qwen3-0.6B-Q8_0.gguf m/
cp $B/*.aclip m/
M=~/r478/m/Qwen3-0.6B-Q4_0.gguf; M8=~/r478/m/Qwen3-0.6B-Q8_0.gguf
rm -f ~/.cache/charsiu/Qwen3-0.6B-Q*.md5
echo "boot $(cut -c1-8 /proc/sys/kernel/random/boot_id) gov $(cat /sys/devices/system/cpu/cpu4/cpufreq/scaling_governor) run $(md5sum $B/charsiu_run | cut -c1-8) ppl $(md5sum $B/charsiu_ppl | cut -c1-8) q4 $(md5sum $M | cut -c1-8) q8 $(md5sum $M8 | cut -c1-8)"
cool() { w=0; while [ $(cat /sys/class/thermal/thermal_zone1/temp) -gt 65000 ] && [ $w -lt 180 ]; do sleep 3; w=$((w+3)); done; }
E="CHARSIU_NPU=1 CHARSIU_NPU_QUANT=1 CHARSIU_NPU_W4V=1 CHARSIU_NO_WCACHE=1"
S="CHARSIU_NPU_W4_ACLIP=$B/q06.calib.sq,CHARSIU_NPU_W4_ACLIP_MEAN=1"
# P plain lazy | Q plain eager (new default without a table) | R search lazy (r473's arm)
# T search eager | U table, Q4_0 file (new default) | V table, Q8_0 file
ARMS="P:$M:CHARSIU_NPU_W4_ACLIP=0,CHARSIU_NPU_EAGER=0 Q:$M:CHARSIU_NPU_W4_ACLIP=0 R:$M:$S,CHARSIU_NPU_EAGER=0 T:$M:$S U:$M: V:$M8:"
P=$(head -c 640 ~/r469/long.txt)
for r in 1 2 3; do for a in $ARMS; do IFS=: read n f e <<A
$a
A
  cool
  env $E ${e//,/ } $B/charsiu_run $f -n 128 -t 4 --spec 0 -p "$P" > o.txt 2> e.txt
  echo "$r $n $(sed '/^\[load/,$d' o.txt | sha256sum | cut -c1-8) $(grep -o 'load [0-9]* ms\|staging [0-9]* ms\|prompt [0-9]* tok in [0-9]* ms\|gen [0-9]* tok in [0-9]* ms, [0-9.]* tok/s\|peak [0-9]* MB' o.txt | tr '\n' ' ') table=$(grep -c 'int4 steps chosen' e.txt)"
done; done
for C in long long2 heldout3; do for a in "Q:$M:CHARSIU_NPU_W4_ACLIP=0" "T:$M:$S" "U:$M:" "W:$M8:CHARSIU_NPU_W4_ACLIP=0" "V:$M8:"; do IFS=: read n f e <<A
$a
A
  cool
  echo "ppl $C $n $(env $E ${e//,/ } $B/charsiu_ppl $f ~/r469/$C.txt -n 300 2>&1 | grep -oE 'fnv64 [0-9a-f]+|^ppl [0-9.]+' | tr '\n' ' ')"
done; done
# the weight cache under the search: written once, then read back (text must equal T's and U's)
rm -f ~/r478/s.wq
for r in 1 2; do cool
  env CHARSIU_NPU=1 CHARSIU_NPU_QUANT=1 CHARSIU_NPU_W4V=1 ${S//,/ } $B/charsiu_run $M --cache-at ~/r478/s.wq -n 128 -t 4 --spec 0 -p "$P" > o.txt 2> e.txt
  echo "cache$r $(sed '/^\[load/,$d' o.txt | sha256sum | cut -c1-8) $(grep -o 'staging [0-9]* ms\|prompt [0-9]* tok in [0-9]* ms\|gen [0-9]* tok in [0-9]* ms, [0-9.]* tok/s' o.txt | tr '\n' ' ')"
done
# chat: read what the model says (ppl has hidden a looping chat before). Greedy, no speculation.
for a in "P:$M:CHARSIU_NPU_W4_ACLIP=0" "U:$M:" "V:$M8:"; do IFS=: read n f e <<A
$a
A
  for Q in "Introduce yourself in a few sentences." "Tell me three facts about Paris, then say which one you find most interesting and why."; do cool
    env $E ${e//,/ } $B/charsiu_run $f --chat -n 200 -t 4 --spec 0 -p "$Q" > o.txt 2> e.txt
    echo "=== chat $n: $Q"; sed "/^\[load/,\$d" o.txt
  done
done
echo R478DONE
