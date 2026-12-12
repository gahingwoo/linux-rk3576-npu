# r502 (TSPI 4M, RK3588, 8 GB): the load-time memory budget

charsiu wf/general 0651312 (dev e96e292 + self-calibration + FMA on the
RK3576 + wf/membudget), static charsiu_run.aarch64, tools/mem_budget_board.sh
(the /proc/vmstat version) over the six zoo models and Qwen3-4B Q8_0, -c 2048,
24-token greedy completion. /proc/vmstat oom_kill 11 before, 11 after.

| model | mode | plan | need MB | decode tok/s (24 tok) |
|---|---|---|---|---|
| Llama-3.2-1B Q8_0 | w8a8 | full | 2686 | 24.2 |
| Phi-3.5-mini Q4_0 | w8a8 | release (host copies dropped, CPU share off, long-prompt mirror off) | 6098 of 9554 | 7.33 |
| Qwen3-0.6B Q8_0 | W4A8 | full | 1481 | 66.2 (speculating on a repeating answer) |
| Qwen3-1.7B Q8_0 | W4A8 | full | 2454 | 53.2 (same) |
| SmolLM2-1.7B Q4_0 | w8a8 | full | 4556 | 15.6 |
| gemma-3-1b Q4_0 | w8a8 | full | 2204 | 25.0 |
| Qwen3-4B Q8_0 | w8a8 | release | 5226 of 8691 | 7.19 |

Phi-3.5 and Qwen3-4B w8a8, both OOM-killed before (r497, r499), now load
and answer. Phi-3.5 w8a8 without the CPU share is only 1.1x its CPU rate
(6.63 in r497).

SmolLM2 w8a8 completes "The capital of France is" correctly here, while
r497's chat replies were all "controvers controvers ...": the fault is not
in every forward pass; a chat-template prompt is longer and goes through
the batched prompt path.
