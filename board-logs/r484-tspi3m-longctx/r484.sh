# r484: decode tok/s against context position, RK3576 int4 A16 2 cores + ACLIP table, TaishanPi 3M, no fan.
# Part 2 of r483 rewritten: the kit's prompt builder never ended (cut waiting for a newline),
# binary: the installed charsiu dev .deb (ACLIP tables); cool gate 65 C before every run.
# it passed -m (not an option) and set no NPU environment (it would have run on the CPU).
# Arms per position, interleaved: fp32 KV (default) | CHARSIU_KV16=1. 64 greedy tokens, --spec 0.
K=~/charsiu-longctx-kit; M=/home/gahingwoo/.charsiu/models/Qwen3-0.6B-Q8_0.gguf
E="CHARSIU_NPU=1 CHARSIU_NPU_QUANT=1 CHARSIU_NPU_W4V=1"
mkdir -p ~/r484 && cd ~/r484
cool() { w=0; while [ $(cat /sys/class/thermal/thermal_zone0/temp) -gt 65000 ] && [ $w -lt 300 ]; do sleep 5; w=$((w+5)); done; }
mkp() { awk -v w=$(( $1 * 3 / 4 )) 'BEGIN{RS="[ \t\n]+"} {a[n++]=$0} END{for(i=0;i<w;i++) printf "%s ", a[i%n]; print ""}' $K/corpus.txt; }
for r in 1 2; do for p in 16 512 1024 2048; do
  mkp $p > p$p.txt
  for arm in fp32 kv16; do [ $arm = kv16 ] && KV=1 || KV=0
    cool; env $E CHARSIU_KV16=$KV /opt/charsiu/charsiu_run $M -f p$p.txt -n 64 -t 4 -c 4400 --spec 0 > o.txt 2> e.txt
    echo "rep $r pos~$p $arm rc $? temp $(cat /sys/class/thermal/thermal_zone0/temp) text $(sed '/^\[load/,$d' o.txt | sha256sum | cut -c1-8) | $(grep -o 'prompt [0-9]* tok in [0-9]* ms\|gen [0-9]* tok in [0-9]* ms, [0-9.]* tok/s\|peak [0-9]* MB' o.txt | tr '\n' ' ')"
  done
done; done
echo R484DONE
