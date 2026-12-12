# r482: where a 127-token prompt goes on the RK3588, TaishanPi 4M, no fan

wf/p128-gap 1fe18e7 (= rk3588/llm 5e044c3 + notes), Qwen3-0.6B Q4_0 file,
w8a8, 3 cores, SIZED=1, LAG 1, 4 interleaved reps, same boot.

| Arm | knobs | prompt 127 tok (reps 2-4) |
|---|---|---|
| def | PIPE=1, PIPE_ONE=96 | 203-205 ms (rep 1 cold: 238) |
| nosplit | PIPE=1, PIPE_ONE=0 | 218-220 ms |
| nopipe | PIPE=0, PIPE_ONE=0 | 218-222 ms |

Text hash 8c021b6e and ppl fnv64 7686f861a88c25c8 (41.41, long.txt -n 128)
in every arm.

Stage table of the unsplit, unpipelined 128-row chunk (CHARSIU_STAGES,
second rep; 209-210 ms, 1.64 ms a row): attention 24.2% (~50 ms, CPU);
q k v 15.3%, o 12.3%, gate+up 20.2%, down 15.5% (projections ~63%, ~133 ms);
silu*up 4.9%, rope 4.2%, norms and residuals ~3%. NPU device time 148.2 ms
over the whole run (prompt + 4 decode tokens); 6075 tasks, 2025 per core.

Against the vendor citation (128 tokens in 199 ms) the default is 2-3%
behind. The largest single stage is CPU attention, the next target.
