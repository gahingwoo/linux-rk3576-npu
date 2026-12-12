# r477: RK3588 speculation under sampled chat (wf/spec-sample 5f47024, on rk3588/llm), TaishanPi 4M, no fan
# Arms: plain = no speculation; m = auto + match rule (must hash = plain at same seed);
# r = auto + residual rule (own hash, must repeat); k5m = 5 drafts + match (must hash = plain).
K=~/kit-r477; mkdir -p ~/r477 && cd ~/r477
P1="Explain in three paragraphs what a neural processing unit does."
P2="Copy this list exactly, one item a line: apple banana cherry date elderberry fig grape honeydew kiwi lemon mango nectarine orange papaya quince raspberry strawberry tangerine"
P3="Write a short story about a lighthouse keeper who finds a message in a bottle."
P4="Write a Python function that returns the n-th Fibonacci number, with a docstring and three tests."
S="plain:CHARSIU_SPEC=0 m:CHARSIU_SPEC=auto,CHARSIU_SPEC_SAMPLE=1 r:CHARSIU_SPEC=auto,CHARSIU_SPEC_SAMPLE=2 k5m:CHARSIU_SPEC=5,CHARSIU_SPEC_SAMPLE=1"
G="plain:CHARSIU_SPEC=0 auto:CHARSIU_SPEC=auto k5:CHARSIU_SPEC=5"
export N=256
grep . /sys/devices/system/cpu/cpufreq/policy*/scaling_governor
for M in ~/r466-models/Qwen3-0.6B-Q8_0.gguf ~/r440/Qwen3-0.6B-Q4_0.gguf; do
  for P in "$P1" "$P2" "$P3" "$P4"; do
    for SEED in 7 11 23; do
      echo "## sampled-chat $(basename $M) seed $SEED $(printf %s "$P" | cut -c1-30)"
      ARGS="--chat --temp 0.7 --top-p 0.8 --seed $SEED" PROMPT="$P" $K/run-spec-ab.sh $M 2 $S
    done
    echo "## greedy-chat $(basename $M) $(printf %s "$P" | cut -c1-30)"
    ARGS="--chat" PROMPT="$P" $K/run-spec-ab.sh $M 2 $G
    echo "## greedy-completion $(basename $M) $(printf %s "$P" | cut -c1-30)"
    ARGS="" PROMPT="$P" $K/run-spec-ab.sh $M 2 $G
  done
done
for P in "$P1" "$P3"; do
  for SEED in 7 11; do
    echo "## sampled-chat Qwen3-1.7B-Q8_0 seed $SEED $(printf %s "$P" | cut -c1-30)"
    ARGS="--chat --temp 0.7 --top-p 0.8 --seed $SEED" PROMPT="$P" $K/run-spec-ab.sh ~/r466-models/Qwen3-1.7B-Q8_0.gguf 2 plain:CHARSIU_SPEC=0 m:CHARSIU_SPEC=auto,CHARSIU_SPEC_SAMPLE=1 k5m:CHARSIU_SPEC=5,CHARSIU_SPEC_SAMPLE=1
  done
done
echo R477DONE
