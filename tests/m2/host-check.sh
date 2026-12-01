#!/usr/bin/env bash
# Records host kernel settings that a privileged Android phone could change (A-26, M2-04).
#
#   tests/m2/host-check.sh > before.txt
#   ... start the phone ...
#   tests/m2/host-check.sh > after.txt; diff before.txt after.txt
#
# Nothing here needs root; it only reads.
set -uo pipefail
for f in kernel/sysrq kernel/modprobe kernel/panic_on_oops kernel/hung_task_panic \
         kernel/hung_task_timeout_secs kernel/kptr_restrict kernel/perf_event_paranoid \
         kernel/randomize_va_space kernel/sched_schedstats vm/mmap_rnd_bits \
         vm/mmap_rnd_compat_bits vm/overcommit_memory vm/min_free_kbytes \
         vm/dirty_background_ratio vm/dirty_expire_centisecs vm/swappiness; do
  printf '%-32s %s\n' "$f" "$(cat "/proc/sys/$f" 2>/dev/null || echo '?')"
done
printf '%-32s %s\n' "sysrq-trigger" "$(stat -c '%A %U:%G' /proc/sysrq-trigger)"
printf '%-32s %s\n' "sys/power/state" "$(cat /sys/power/state)"
