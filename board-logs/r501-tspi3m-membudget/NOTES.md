# r501 (TSPI 3M, RK3576, 4 GB): the load-time memory budget

charsiu wf/membudget 5edc999 (static charsiu_run.aarch64 built on the desk),
tools/mem_budget_board.sh over the six zoo models, the zoo sweep defaults,
-c 2048, 24-token greedy completion each. The board copy of the script still
counted OOM kills with an unprivileged dmesg (dmesg_restrict=1, reads zero
whatever happens; fixed in cf1fb5d), so the count here is from
/proc/vmstat oom_kill by hand: 8 before the run, 8 after. No kills.

| model | plan | need MB | avail MB | decode tok/s (24 tok) |
|---|---|---|---|---|
| Llama-3.2-1B Q8_0 | full (NPU) | 1152 | 3502 | 22.1 |
| Phi-3.5-mini Q4_0 | cpu, no calibration | 4545 NPU / 4396 CPU | 3512 | 2.47 |
| Qwen3-0.6B Q8_0 | full | 1306 | 3518 | 30.2 |
| Qwen3-1.7B Q8_0 | full | 1947 | 3489 | 26.6 |
| SmolLM2-1.7B Q4_0 | full | 2308 | 3460 | 15.0 |
| gemma-3-1b Q4_0 | full | 1078 | 3477 | 18.5 |

Phi-3.5, OOM-killed after an 18.5-minute calibration in r498, now says in one
line that the NPU path does not fit, skips the calibration, and answers on
the CPU ("The capital of France is Paris. Paris is the capital city...").
The host copy of the staged codes is dropped after packing on every model
(host codes 0 MB after staging, peak 48-148 MB during it).
