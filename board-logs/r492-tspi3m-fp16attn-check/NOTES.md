# r492: RK3576 NPU fp16 attention past ~512 positions is corrupt, TaishanPi 3M, no fan

wf/r76-squeeze ad134e0 kit, parts G H F, root, Qwen3-0.6B Q8_0 + table.

G (CHARSIU_ATTN_NPU_CHECK=2, the CPU keeps the answer), 1788-token prompt,
layers 14 and 0, 3 runs: chunks of rows 0..455 are exact to fp16 (two NPU
runs: 0 cells differ; rms 1e-6 against a CPU fp16 emulation, max 3e-4).
From the chunk 456..603 on, two NPU runs differ in 3800-8600 cells and the
values are garbage: layer 14 worst cells 887, 1001, 6539, 8356 where the
emulation gives about 1-2; 55-97 thousand cells over 1% of their row. The
chunk that breaks is the first to need the 1024 rung of the V surface.

H: 1014- and 1125-token prompts both vary across 3 runs; a 1024 ceiling does
not cover it.

F: after the CHARSIU_NPU=0 fix, C0 (CPU only) repeats (619d2eed x3) and A0
(CHARSIU_ATTN_NPU=0) repeats (114a4f61 x3); N1, W1, T1, S0 vary.

Consequence: the NPU attention must not run past the 512 rung by default
until the >512 surface is fixed; r484's "repeats at 878" was luck.
