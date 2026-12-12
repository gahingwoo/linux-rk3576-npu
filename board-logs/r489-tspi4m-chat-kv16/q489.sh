while kill -0 168965 2>/dev/null; do sleep 20; done
mkdir -p ~/r489 && cd ~/r489
{ echo "# r489: chat quality with CHARSIU_KV16=1, wf/p128-gap eb1a963 binary, w8a8, TaishanPi 4M, no fan"
for m in Qwen3-0.6B-Q8_0 Qwen3-1.7B-Q8_0; do
 echo "## $m kv16"
 CHARSIU_RUN=$HOME/kit-p128/charsiu_run sh $HOME/kit-w4ab/chat_quality.sh $HOME/r466-models/$m.gguf CHARSIU_NPU=1 CHARSIU_NPU_QUANT=1 CHARSIU_NPU_W4V=0 CHARSIU_NPU3588_CORES=3 CHARSIU_KV16=1 > cq-$m-kv16.txt 2>&1
 grep -E "^chat_quality:|^MISS|^FAIL" cq-$m-kv16.txt
done; echo R489DONE; } > ~/r489.txt 2>&1
