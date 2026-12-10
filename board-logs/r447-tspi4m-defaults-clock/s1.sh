cd ~/kit-night
M06=~/r440/Qwen3-0.6B-Q4_0.gguf; M1=~/r440/Llama-3.2-1B-Instruct-Q4_0-pure.gguf; M17=~/r440/Qwen3-1.7B-Q4_0.gguf
o() { echo "$*: $(env CHARSIU_NPU=1 CHARSIU_NPU_QUANT=1 "$@" 2>&1 | grep -o -E "fnv64 [0-9a-f]*|[0-9]+ refused|given to the device.*" | tr "\n" " ")"; }
for M in $M06 $M1 $M17; do for c in 1 3; do for md in "" --batch; do
  o CHARSIU_NPU3588_CORES=$c ./charsiu_ppl $M long.txt -n 64 $md
  o CHARSIU_NPU3588_CORES=$c CHARSIU_NPU3588_KDIAG=1 CHARSIU_NPU3588_FUSE=1 CHARSIU_NPU3588_HOST_POOL=1 CHARSIU_NPU3588_STREAM_ROWS=8 ./charsiu_ppl $M long.txt -n 64 $md
done; done; done
for k in 2 4 6; do o CHARSIU_PREFILL_CHUNK=$k CHARSIU_NPU3588_STREAM_ROWS=8 CHARSIU_NPU3588_CORES=3 ./charsiu_ppl $M06 long.txt -n 64 --verify; done
echo S1DONE
