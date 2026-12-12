# r494: RK3576 fp16 attention surface fix verified, TaishanPi 3M, no fan

wf/r76-squeeze 2ca8e2b kit, parts I G H, root.

I (bare fp16 matmul against a CPU reference, 3 processes a shape): every
shape whose input surface is at most 5120 entries is EXACT (worst 0) in all
three runs: K=512 at m=80/148, K=1024 at m=80, all scores shapes K=128.
Over the line it is wrong, as the code reading predicted: K=1024 m=148
(9472 entries) worst 275.9; K=2048 m=80/148 worst 400-417 (these runs ask
past the new guard on purpose).

G (the r492 check, ceiling lifted, fixed binary): all 72 chunks of the
1788-token prompt, layers 14 and 0, 3 runs: 0 cells differ between two NPU
runs, largest gap to the CPU fp16 emulation 0.054 (r492: up to 8356).

H (ceiling lifted): the 1014-token prompt repeats (3167a178 x3), the
1125-token prompt repeats (09d1402b x3); prompt 5.8 / 6.6 s.

Conclusion: the fault was the row block sized in fp16 elements instead of
bytes; with it fixed the NPU attention is exact and repeatable at every
length tested, so the 512 ceiling can go.
