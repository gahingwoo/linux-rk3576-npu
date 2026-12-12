# r504: Mali-G610 (TSPI 4M) and Mali-G52 (TSPI 3M) microbench, mainline

charsiu wf/g610 c637427 kit (malibench: OpenCL via rusticl; malivk: Vulkan
via panvk), board_mali.sh run as root, NPU idle. 4M: panthor, Mesa 25.0.7
(Debian trixie packages, installed for this run). 3M: panfrost, Mesa 27.0.0
git (Armbian). Every kernel is checked against the CPU on the board.

## The numbers are at 200 MHz on both boards: not the GPUs' capability

The script set the GPU devfreq governor to performance, but the sampled
clock during the runs was 200 MHz throughout on the 4M (116 + 108 samples)
and on the 3M (213 + 248 samples at 200, 1 at 900). On the 4M, after setting
performance: target_freq 1000000000, cur_freq 200000000, trans_stat shows
two transitions since boot; scmi_clk_gpu 200 MHz, vdd_gpu_s0 675 mV. Why the
clock does not follow is not known yet. Everything below is at 200 MHz.

## 4M (G610 at 200 MHz)

- OpenCL: empty kernel 503-529 us submit-to-finish; ~380 us per kernel in
  a chain. No dma-buf import, no SVM; CL_MEM_USE_HOST_PTR copies.
- Vulkan: empty dispatch 290 us wait, 46 us per dispatch in a chain of 252;
  VK_EXT_external_memory_dma_buf yes.
- matvec K 2560 N 9728: Vulkan int8 8.0-8.9 GB/s, int4 2.2-2.3 GB/s
  (OpenCL 3.6 / 1.4). A 4B token's 252 int4 calls in one submit: 836 ms
  (2.3 GB/s), against the NPU's ~115 ms a token.
- softmax at 3800 (native_exp): 3.4 GB/s, max rel err 1e-3.
- DDR: CPU 4 readers alone 26.2 GB/s; with the GPU int4 kernel 24.9 + 1.2.

## 3M (G52 at 200 MHz)

- OpenCL empty kernel 744 us; Vulkan 51 us wait, 17 us per chained dispatch.
- Vulkan int8 2.3 GB/s, int4 0.95 GB/s; a 4B-shaped token 2.0 s.
- softmax WRONG: max rel err 0.98 against fp64 in both exp forms (Mesa 27
  git on Bifrost); not usable as is.

## Decision so far

At 200 MHz neither GPU can take a useful share of decode (int4 2.3 and 0.95
GB/s against the NPU's ~17 GB/s effective). The 4M's Vulkan int8 matvec at
8-9 GB/s at a fifth of the clock is the only number that says the G610 may
matter, if the clock can be raised; that needs the clock question answered
first. The G52 is out for now (slow, and its softmax is wrong).
