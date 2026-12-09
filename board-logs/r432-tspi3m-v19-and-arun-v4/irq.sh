#!/bin/sh
# jobs run vs NPU irqs vs timeouts, normal and forced. root. usage: irq.sh LABEL
L=$1; cd /home/woo/t
export CHARSIU_NPU=1 CHARSIU_NPU_QUANT=1 CHARSIU_NPU_W4V=1 CHARSIU_NPU_KMAX=1024 \
  CHARSIU_NPU_W4_GROUP=1024 CHARSIU_NPU_MAXN=262144 CHARSIU_COEF_ELEMS=65536
P=/sys/module/rocket/parameters/test_timeout_ms; T=/sys/kernel/tracing
irqs(){ awk '/27700000.npu/{a=$2} /27708000.npu/{b=$2} END{print a+0, b+0}' /proc/interrupts; }
one(){ tag=$1; ms=$2
  echo 0 > $T/tracing_on; echo > $T/trace; echo 1 > $T/events/gpu_scheduler/drm_sched_job_run/enable; echo 1 > $T/events/gpu_scheduler/drm_sched_job_done/enable
  dmesg -C; set -- $(irqs); i0=$1; i1=$2
  echo $ms > $P; echo 1 > $T/tracing_on
  timeout 120 ./charsiu_run Qwen3-0.6B-Q4_0.gguf -n 16 -t 4 > o.x 2> e.x
  echo 0 > $T/tracing_on; echo 0 > $P
  set -- $(irqs); j0=$(($1-i0)); j1=$(($2-i1))
  run=$(grep -c drm_sched_job_run: $T/trace); done=$(grep -c drm_sched_job_done: $T/trace)
  to=$(dmesg | grep -c "job timed out"); lost=$(grep -c "LOST" $T/trace)
  echo "[$L $tag] jobs_run=$run jobs_done=$done irq0=$j0 irq1=$j1 timeouts=$to text=$(sed '/^\[/,$d' o.x | sha256sum | cut -c1-12) $(grep -o 'gen 16 tok in [0-9]* ms' o.x)"
}
one normal 0
one forced 1
one normal-after 0
