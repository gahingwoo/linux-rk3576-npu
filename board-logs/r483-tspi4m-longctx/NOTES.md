# r483: decode and prompt cost against context length, RK3588, TaishanPi 4M, no fan

Qwen3-0.6B Q8_0, w8a8, 3 cores, taskset 4-7, governor performance, 64 greedy
tokens after a prompt cut from a repeated corpus, --spec 0, -c 4400. Binary:
the wf/longctx kit (rk3588/llm 5e044c3). Arms per position, interleaved,
2 reps, same boot: fp32 KV (the default) and CHARSIU_KV16=1.

Part 1 (r483.txt): dattn_bench, decode attention alone, pooled, 4 threads:
at position 2048 old fp32 28.2 ms, gqa fp32 21.3 ms, kv16 15.1 ms a token;
at 4000 60.1 / 41.6 / 29.5 ms.

Part 2 of the kit never ran: its prompt builder (yes | tr | cut) waited for a
newline forever, it passed -m (not an option) and set no NPU environment.
r483b.sh is the rewrite; r483b.txt its log.

| prompt tok | prompt ms | prompt tok/s | decode fp32 | decode kv16 | peak fp32 / kv16 MB |
|---|---|---|---|---|---|
| 14 | 48-49 | | 35.7-36.1 | 35.6-35.9 | 1234 / 1243 |
| 445 | 922-933 | 480 | 30.8-30.9 | 33.0-33.1 | 1352 / 1408 |
| 878 | 2529-2555 | 345 | 26.1 | 29.5-30.0 | 1457 / 1561 |
| 1754 | 7969-8054 | 219 | 20.2 | 24.3-24.4 | 1654 / 1853 |
| 3407 | 26295-26356 | 129 | 14.4 | 18.5-18.7 | 2015 / 2395 |

- Decode at 1754 is 57% of decode at 14, and 40% at 3407; the half cache
  gives back +20% / +29% there (lossy: the text differs from 14 tokens on;
  ppl +0.5..1.1% priced on wf/r88-long-ctx), and costs +200 / +380 MB, since
  the batched prompt still reads the fp32 copy.
- The prompt is strongly superlinear: 129 tok/s at 3407 tokens against ~625
  at 127 (r482). Causal CPU attention is the likely cause (24% of a 127-token
  chunk in r482); not yet split by stage at these lengths.
- Reps agree to under 1% on every row; text hashes repeat across reps.
