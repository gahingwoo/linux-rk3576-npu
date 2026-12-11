# r475: RK3588 decode on the CPU (CHARSIU_NPU3588_DECODE_CPU=1) together with speculation, rk3588/llm 8016a54, TaishanPi 4M, no fan, no taskset
K=~/kit-r474/base; mkdir -p ~/r475 && cd ~/r475
E="CHARSIU_NPU=1 CHARSIU_NPU_QUANT=1 CHARSIU_NPU_W4V=0 CHARSIU_NPU3588_CORES=3"
P1="Explain in three paragraphs what a neural processing unit does."
P2="Write a short story about a lighthouse keeper who finds a message in a bottle."
for M in Qwen3-0.6B-Q4_0 Llama-3.2-1B-Instruct-Q4_0-pure Qwen3-1.7B-Q4_0; do for P in "$P1" "$P2"; do echo "## $M $(printf %s "$P" | cut -c1-20)"
 for r in 1 2; do for a in "npu-spec:CHARSIU_SPEC=auto" "cpu-spec:CHARSIU_SPEC=auto CHARSIU_NPU3588_DECODE_CPU=1" "npu-plain:CHARSIU_SPEC=0" "cpu-plain:CHARSIU_SPEC=0 CHARSIU_NPU3588_DECODE_CPU=1"; do n=${a%%:*}; e=${a#*:}
  env $E $e $K/charsiu_run ~/r440/$M.gguf -n 128 -t 4 -p "$P" > o.txt 2> e.txt
  echo "$r $n $(sed '/^\[load/,$d' o.txt | sha256sum | cut -c1-8) $(grep -o 'gen [0-9]* tok in [0-9]* ms, [0-9.]* tok/s' o.txt) $(grep -o 'accepted [0-9]* ([0-9]*%)' o.txt e.txt | head -1)"
 done; done; done; done; echo R475DONE
