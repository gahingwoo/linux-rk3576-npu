# r486: RK3588 W4A8 decode and prefill on the NPU, A/B against w8a8, TaishanPi 4M, no fan

wf/w4a8-wire 5dfef8c kit (rk3588_w4ab). Qwen3-0.6B Q8_0 and Qwen3-1.7B Q8_0,
3 cores, w8 and w4 interleaved per model, 3 reps, same boot. W4 arm:
CHARSIU_NPU3588_W4=1, KMAX/group 1024, ACLIP table from release aclip-1, and
on 0.6B CHARSIU_NPU_INT8_LAYERS=0-6:ffn_down,14-27:attn. NO_WCACHE on both.

| model | arm | decode 128 tok | prompt 127 tok | peak MB |
|---|---|---|---|---|
| 0.6B | w8 | 34.4-35.0 tok/s | 208-213 ms | 1283 |
| 0.6B | w4 | 44.8-44.9 tok/s | 196-200 ms | 1054 |
| 1.7B | w8 | 14.5-14.7 tok/s | 413-469 ms | 3493 |
| 1.7B | w4 | 21.3-21.4 tok/s | 387-392 ms | 2693 |

Decode +29% (0.6B) and +46% (1.7B); the prompt is faster too; memory lower.

ppl on long.txt -n 300, per token and --batch: every board fnv64 equals the
desk reference (8 of 8 MATCH). w8 37.1589 / w4 39.9557 (+7.5%) on 0.6B;
w8 21.6704 / w4 22.2311 (+2.6%) on 1.7B.

tests/chat_quality.sh on the w4 arm: 0.6B 29/30 (one miss), 1.7B 30/30;
both PASS. Text hashes repeat across reps in every arm.
