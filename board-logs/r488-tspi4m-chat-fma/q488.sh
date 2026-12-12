while kill -0 165218 2>/dev/null; do sleep 20; done
mkdir -p ~/r488 && cd ~/r488
{ echo "# r488: chat quality, CHARSIU_ATTN_PV_FMA=1 against 0, wf/p128-gap eb1a963 binary, TaishanPi 4M, no fan"
for m in Qwen3-0.6B-Q8_0 Qwen3-1.7B-Q8_0; do for f in 1 0; do
 echo "## $m fma=$f"
 CHARSIU_RUN=$HOME/kit-p128/charsiu_run sh $HOME/kit-w4ab/chat_quality.sh $HOME/r466-models/$m.gguf CHARSIU_NPU=1 CHARSIU_NPU_QUANT=1 CHARSIU_NPU_W4V=0 CHARSIU_NPU3588_CORES=3 CHARSIU_ATTN_PV_FMA=$f > cq-$m-fma$f.txt 2>&1
 grep -E "^chat_quality:|^MISS|^FAIL" cq-$m-fma$f.txt
done; done; echo R488DONE; } > ~/r488.txt 2>&1
