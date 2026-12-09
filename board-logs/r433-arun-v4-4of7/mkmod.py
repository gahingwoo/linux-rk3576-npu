import sys,re
# usage: mkmod.py DIR [no47]   -- adds test_timeout_ms and a timeout diag to DIR/rocket_job.c
d=sys.argv[1]; no47='no47' in sys.argv[2:]
p=d+'/rocket_job.c'; s=open(p).read()
anchor='static struct dma_fence *rocket_job_run(struct drm_sched_job *sched_job)\n{'
assert s.count(anchor)==1
s=s.replace(anchor,'''/* TEST ONLY, never part of a patch: force job timeouts, and say what the
 * hardware looked like at each of the first diag_max timeouts. */
static unsigned int test_timeout_ms;
module_param(test_timeout_ms, uint, 0644);
static unsigned int diag_max = 40;
module_param(diag_max, uint, 0644);
static atomic_t diag_n = ATOMIC_INIT(0);

static void rocket_test_diag(struct rocket_core *core, const char *when)
{
	struct resource *r = platform_get_resource(to_platform_device(core->dev), IORESOURCE_MEM, 0);
	u32 st[2] = {}, raw[2] = {}, dte[2] = {}, pfa[2] = {};
	void __iomem *m;
	int b;

	if (atomic_inc_return(&diag_n) > diag_max)
		return;
	m = r ? ioremap(r->start + 0x2000, 0x200) : NULL;
	if (m) {
		for (b = 0; b < 2; b++) {
			dte[b] = readl(m + b * 0x100 + 0x00);
			st[b]  = readl(m + b * 0x100 + 0x04);
			pfa[b] = readl(m + b * 0x100 + 0x0c);
			raw[b] = readl(m + b * 0x100 + 0x14);
		}
		iounmap(m);
	}
	dev_info(core->dev, "diag %s: pc mask %08x status %08x raw %08x task_status %08x | mmu0 st %08x raw %08x dte %08x pfa %08x | mmu1 st %08x raw %08x dte %08x pfa %08x\\n",
		 when, rocket_pc_readl(core, INTERRUPT_MASK), rocket_pc_readl(core, INTERRUPT_STATUS),
		 rocket_pc_readl(core, INTERRUPT_RAW_STATUS), rocket_pc_readl(core, TASK_STATUS),
		 st[0], raw[0], dte[0], pfa[0], st[1], raw[1], dte[1], pfa[1]);
}

'''+anchor,1)
a2='''	if (job->next_task_idx == job->task_count)
		return NULL;
'''
assert s.count(a2)==1
s=s.replace(a2,a2+'''
	core->sched.timeout = msecs_to_jiffies(test_timeout_ms ? test_timeout_ms : JOB_TIMEOUT_MS);
''',1)
a3='\tdev_err(core->dev, "NPU job timed out");\n'
assert s.count(a3)==1
s=s.replace(a3,'\trocket_test_diag(core, "at timeout");\n'+a3,1)
a4='\t/* Restart the scheduler */\n\tdrm_sched_start(&core->sched, 0);\n'
assert s.count(a4)==1
s=s.replace(a4,'\tif (bad)\n\t\trocket_test_diag(core, "after reset");\n'+a4,1)
if no47:
    old='''	rocket_core_reset(core);

	iommu_detach_group(NULL, core->iommu_group);
'''
    assert s.count(old)==1, 'no47 hunk'
    s=s.replace(old,'''	/* TEST: v19 order, detach before reset (Arun v4 4/7 reverted) */
	iommu_detach_group(NULL, core->iommu_group);

	rocket_core_reset(core);
''',1)
if '#include <linux/platform_device.h>' not in s:
    s='#include <linux/platform_device.h>\n'+s
open(p,'w').write(s)
print('ok',d,'no47' if no47 else '')
