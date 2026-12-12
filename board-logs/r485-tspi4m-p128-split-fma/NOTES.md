# r485: prompt split point and fused attention values, RK3588, TaishanPi 4M, no fan

wf/p128-gap eb1a963 kit, Qwen3-0.6B Q4_0 file, w8a8, 3 cores, SIZED=1,
PIPE=1, PIPE_ONE=96, LAG 1. 4 interleaved reps at 127 tokens, 3 at the long
lengths, same boot.

127 tokens (prompt ms, reps 1-4):
- def 206 209 207 203 | s60 209 211 212 267 | s66 206 208 210 312 |
  s72 219 219 225 221 | narrow (PREFILL_WIDE=0) 211 205 205 209
- fma (CHARSIU_ATTN_PV_FMA=1) 196 197 199 199 | fma66 207 202 202 207
- The split point does not help: s72 is 6-8% slower, s60/s66 tie with two
  outliers. The fused values (fma) are the one arm that moves: -4..-5%.
- Stage table, unsplit chunk: attention 23.5% -> 20.7% of the chunk with fma.

Long prompts (prompt ms, 3 reps each):
| tokens | def | narrow | fma |
|---|---|---|---|
| 512 | 1120-1161 | 1108-1127 | 1003-1015 (-10%) |
| 1023 | 3183-3227 | 3182-3205 | 2761-2772 (-13%) |
| 2049 | 10378-10428 | 10394-10413 | 8668-8675 (-17%) |
Stage table at 2049 tokens: attention is 76.9% of the prompt (3.96 ms a
row); 72.2% with fma (3.12 ms a row). Long prompts are attention.

Exactness: every exact arm prints fnv64 7686f861a88c25c8 (ppl 41.41). fma is
lossy: fnv64 0bb7d85d54880312, ppl 41.62 (+0.5%); text differs from the
default on all three chat prompts, read by eye: all fluent and on topic.
CPU attention at 2049 tokens runs ~60 GFLOP/s against a ~150 GFLOP/s fp32
peak of four A76 (inferred), so the CPU has at most ~2.5x left; the NPU is
the larger lever for long prompts.
