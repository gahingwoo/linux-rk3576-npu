K=~/kit-r472b; cd ~/r472; P="Explain in three paragraphs what a neural processing unit does."
for M in Qwen3-0.6B-Q4_0 Qwen3-1.7B-Q4_0; do for r in 1 2; do for a in "default:" "off:CHARSIU_NPU3588_SPEC=0"; do n=${a%%:*}; e=${a#*:}
 env CHARSIU_NPU=1 CHARSIU_NPU_QUANT=1 CHARSIU_NPU_W4V=0 $e $K/charsiu_run ~/r440/$M.gguf -n 128 -t 4 -p "$P" > o.txt 2> e.txt
 echo "$M $r $n $(sed '/^\[load/,$d' o.txt | sha256sum | cut -c1-8) $(grep -o 'gen [0-9]* tok in [0-9]* ms, [0-9.]* tok/s' o.txt) $(grep -o 'spec k=[^;]*' o.txt e.txt | head -1) $(grep -o 'speculation[^\n]*' e.txt | head -1)"
done; done; done; echo R472BDONE
