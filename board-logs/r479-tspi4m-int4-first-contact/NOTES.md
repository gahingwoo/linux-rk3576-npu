# r479: RK3588 int4 arm, first board contact, TaishanPi 4M, no fan

wf/orli-ideas 2f852a5 kit (rk3588_w4_probe + rk3588_gemm_bench), NPU clock
held at 1 GHz, mainline rocket. Log w4.txt.

- A: computes, bit-exact against the CPU, nibble order hh, at K 128 and 1024,
  resident and streamed. No timeout anywhere in the run.
- B: int16 output exact; int32 output with int4 operands is not exact (or
  not legal), so slices must keep partials inside int16 (1024-wide slices do
  on real Qwen3-0.6B weights, desk check).
- C: backend shapes, 64 tokens, three cores, K 3072 in slices: exact.
- D, decode shapes, M = 1, three cores, streamed, int8 (slice 1024) vs int4
  (slice 512), interleaved, med of 50:
  K1024 N2048: int8 94-97 us, int4 65-66 us (1.45x).
  K1024 N1024: int8 65-67 us, int4 50-64 us.
  K2048 N1024: int8 104-105 us, int4 85 us (1.23x).
  K1024 N6144 (0.6B gate+up): int8 271-272 us, int4 131-133 us (2.05x).
  K3072 N1024 (0.6B down): int8 147 us, int4 122-123 us (1.2x).
  K2048 N12288 (1.7B gate+up): int8 909-912 us, int4 545-557 us (1.65x).
  A 64-token chunk, K1024 N3072: int8 at 64 rows 202 us, int8 at 128 rows
  237 us, int4 at 128 rows (the same 64 tokens split into nibble rows) 179 us:
  int4 is not slower for prompts.
- Accuracy is the open wall (desk: plain RTN int4 ppl +44..+120% over w8a8 on
  Qwen3-0.6B); not wired into decode.
