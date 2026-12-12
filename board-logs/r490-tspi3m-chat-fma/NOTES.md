# r490: chat quality with CHARSIU_ATTN_PV_FMA=1 on the RK3576 (int4 + tables), TaishanPi 3M

1.7B Q8_0: 30/30. 0.6B Q8_0 (table, no int8 mix): 25/30 with one looping reply
(sampled 7x8), against 26/30 without fma (r481). Not yet run: 0.6B with the
int8 mix (the new default) and fma.
