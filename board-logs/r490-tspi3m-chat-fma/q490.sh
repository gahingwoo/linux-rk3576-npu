cd ~/r490
{ echo "# r490: chat quality with CHARSIU_ATTN_PV_FMA=1, wf/p128-gap eb1a963 binary, RK3576 int4 + tables, TaishanPi 3M, no fan"
for m in Qwen3-1.7B-Q8_0 Qwen3-0.6B-Q8_0; do
 echo "## $m fma=1"
 CHARSIU_RUN=$HOME/kit-p128/charsiu_run sh $HOME/r481/chat_quality.sh $HOME/.charsiu/models/$m.gguf CHARSIU_NPU=1 CHARSIU_NPU_QUANT=1 CHARSIU_NPU_W4V=1 CHARSIU_ATTN_PV_FMA=1 > cq-$m-fma1.txt 2>&1
 grep -E "^chat_quality:|^MISS|^FAIL" cq-$m-fma1.txt
done; echo R490DONE; } > ~/r490.txt 2>&1
