# r487: RK3576 squeeze kit (wf/r76-squeeze 5c6701e), TaishanPi 3M, no fan

Root run (sudo), governor ondemand (Armbian tuned), cool gate 65 C (mostly
reached; runs end 74-78 C). Qwen3-1.7B Q4_0 + table, Qwen3-0.6B Q8_0 + table.

E. NPU clock: clk_rknn_dsu0 594 MHz from gpll, scmi_clk_npu 594 MHz (read
only), vdd_npu 750 mV.

F. The r484 repeat failure, 1788-token prompt, 3 reps each (text hashes):
C0 CHARSIU_NPU=0 varies (prompt 183-188 s); N1 default varies; W1 (weight
cache) varies; T1 one thread varies; S0 BATCH_PARALLEL=0 varies;
A0 CHARSIU_ATTN_NPU=0 repeats (114a4f61 x3), prompt 23.7-24.2 s against
11.7-12.1 s for N1; decode 8.9 tok/s either way. The hardened fp16 counters
read 0 refused / unwritten / abandoned / retired. The varying side is the
NPU fp16 attention, which C0 apparently does not turn off.

A. CPU clock hold (CHARSIU_CPU_HOLD=1 vs 0), text identical:
1.7B decode 12.0-12.9 -> 13.1-13.6 tok/s (+5..8%); 0.6B 24.8-26.4 -> 25.3-27.1
(+2..4%); prompt -3..-6%.

B. CHARSIU_KV16 on 1.7B, text identical at both lengths:
148 tokens 12.1-12.5 -> 12.9-13.1 tok/s (+5%); 520 tokens 10.3-10.4 -> 12.0-12.1
(+16%); peak +30..70 MB.

C. 0.6B Q8_0 + table, INT8_LAYERS=0-6:ffn_down,14-27:attn (X) vs none (U):
decode 24.5-26.5 -> 22.2-22.9 tok/s (-10%); ppl long 44.22 -> 38.65, long2
79.48 -> 68.41, heldout3 37.90 -> 35.07 (-7..-14%); chat_quality on X 30/30
(the table alone scored 26/30 in r481); peak +60 MB.

D. 1.7B stage tables. Prompt, 148 rows, 6.96 ms a row: gate+up 34.8%, down
18.7%, attention 15.7%, qkv 13.0%; of the NPU entry (5.09 ms a row) the
read-back is 3.02 (59%), fence 1.20, pack 0.74. Decode 78.4 ms a token:
gate+up 31.4%, down 19.8%, qkv 15.0%, attention 9.7%, o 8.6%.
