#!/bin/sh
# r470 (run as root): RK3576 NPU IRQ placement, TaishanPi 3M, no fan. Governor performance for the session, Armbian ondemand restored after.
cd /home/gahingwoo
for p in /sys/devices/system/cpu/cpufreq/policy*; do echo performance > $p/scaling_governor; done
echo "governor: $(cat /sys/devices/system/cpu/cpufreq/policy*/scaling_governor | tr '\n' ' ')"
COOL=70000 RUN=/home/gahingwoo/kit-3576-irq/charsiu_run JOBCOST=/home/gahingwoo/kit-3576-irq/npu_job_cost R=5 bash /home/gahingwoo/board_npu_irq.sh 3 cpu0:0 cpu7:7 big:4-7 c7r:7::CHARSIU_CPUS=4-6 cpu7w:7:f0
for p in /sys/devices/system/cpu/cpufreq/policy*; do echo ondemand > $p/scaling_governor; done
O=/sys/devices/system/cpu/cpufreq/ondemand; [ -d $O ] && { echo 1 > $O/io_is_busy; echo 25 > $O/up_threshold; echo 10 > $O/sampling_down_factor; echo 200000 > $O/sampling_rate; }
echo "restored: $(cat /sys/devices/system/cpu/cpufreq/policy*/scaling_governor | tr '\n' ' ') $(cat $O/io_is_busy $O/up_threshold $O/sampling_down_factor $O/sampling_rate | tr '\n' ' ') irq $(cat /proc/irq/*/smp_affinity_list | sort | uniq -c | tr '\n' ' ')"
echo R470DONE
