# r500 (TSPI 3M, RK3576): fused attention values with the 0.6B int8 mix

Installed charsiu wf/general a440878, Qwen3-0.6B Q8_0 + step table + the
default mix 0-6:ffn_down,14-27:attn, KV16=1, 520-token prompt, two reps,
then chat_quality greedy + sampled (30 replies).

| CHARSIU_ATTN_PV_FMA | decode tok/s | chat |
|---|---|---|
| 1 | 22.11 / 21.49 | 29/30 PASS (1 MISS: sampled 15-6 still thinking at 128 tokens) |
| 0 | 20.13 / 19.92 | 30/30 PASS |

FMA passes the chat gate on both RK3576 models (1.7B 30/30 in r490), so
soc_defaults turns it on for the RK3576 (charsiu wf/general).
