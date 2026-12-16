module owner

import context
import libs.discord
import os
import runtime
import time
import v.util.version
import v.vmod

$if windows {
  #include <windows.h>
  #include <psapi.h>
  #include <processthreadsapi.h>

  struct C.PROCESS_MEMORY_COUNTERS {
    cb                         u32
    PageFaultCount             u32
    PeakWorkingSetSize         uint
    WorkingSetSize             uint
    QuotaPeakPagedPoolUsage    uint
    QuotaPagedPoolUsage        uint
    QuotaPeakNonPagedPoolUsage uint
    QuotaNonPagedPoolUsage     uint
    PagefileUsage              uint
    PeakPagefileUsage          uint
  }

  struct C.FILETIME {
    dwLowDateTime  u32
    dwHighDateTime u32
  }

  fn C.GetCurrentProcess() voidptr
  fn C.GetProcessMemoryInfo(process voidptr, ppsmemCounters &C.PROCESS_MEMORY_COUNTERS, cb u32) bool
  fn C.GetProcessTimes(hProcess voidptr, lpCreationTime &C.FILETIME, lpExitTime &C.FILETIME, lpKernelTime &C.FILETIME, lpUserTime &C.FILETIME) bool
} $else {
  #include <sys/resource.h>

  struct C.rusage {
    ru_utime  C.timeval
    ru_stime  C.timeval
    ru_maxrss i64
    ru_minflt i64
    ru_majflt i64
  }

  fn C.getrusage(who int, usage &C.rusage) int
}

$if gcboehm ? {
  fn C.GC_get_heap_size() uint
  fn C.GC_get_free_bytes() uint
  fn C.GC_get_unmapped_bytes() uint
  fn C.GC_get_gc_no() uint
}

struct ProcessMemStats {
  rss_bytes        u64
  heap_total_bytes u64
  heap_used_bytes  u64
  external_bytes   u64
  gc_cycles        u64
}

fn get_process_memory_stats() ProcessMemStats {
  mut rss := u64(0)

  $if linux {
    if statm := os.read_file('/proc/self/statm') {
      parts := statm.trim_space().split(' ')
      if parts.len >= 2 {
        rss = parts[1].u64() * 4096
      }
    }
  } $else $if windows {
    mut pmc := C.PROCESS_MEMORY_COUNTERS{
      cb: u32(sizeof(C.PROCESS_MEMORY_COUNTERS))
    }
    if C.GetProcessMemoryInfo(C.GetCurrentProcess(), &pmc, pmc.cb) {
      rss = u64(pmc.WorkingSetSize)
    }
  } $else {
    mut usage := C.rusage{}
    if C.getrusage(0, &usage) == 0 {
      $if macos {
        rss = u64(usage.ru_maxrss)
      } $else {
        rss = u64(usage.ru_maxrss) * 1024
      }
    }
  }

  if rss == 0 {
    rss = u64(runtime.used_memory() or { 0 })
  }

  mut heap_total := u64(0)
  mut heap_used := u64(0)
  mut gc_cycles := u64(0)

  $if gcboehm ? {
    heap_total = u64(C.GC_get_heap_size())
    free_bytes := u64(C.GC_get_free_bytes()) + u64(C.GC_get_unmapped_bytes())
    heap_used = if heap_total > free_bytes { heap_total - free_bytes } else { 0 }
    gc_cycles = u64(C.GC_get_gc_no())
  }

  external := if rss > heap_total { rss - heap_total } else { 0 }

  return ProcessMemStats{
    rss_bytes:        rss
    heap_total_bytes: heap_total
    heap_used_bytes:  heap_used
    external_bytes:   external
    gc_cycles:        gc_cycles
  }
}

fn get_cpu_model() string {
  $if linux {
    if cpuinfo := os.read_file('/proc/cpuinfo') {
      for line in cpuinfo.split_into_lines() {
        if line.starts_with('model name') || line.starts_with('Model') || line.starts_with('Hardware') {
          if idx := line.index(':') {
            return line[idx + 1..].trim_space()
          }
        }
      }
    }
  } $else $if macos {
    res := os.execute('sysctl -n machdep.cpu.brand_string')
    if res.exit_code == 0 && res.output.trim_space() != '' {
      return res.output.trim_space()
    }
  } $else $if windows {
    if proc_id := os.getenv_opt('PROCESSOR_IDENTIFIER') {
      if proc_id != '' {
        return proc_id
      }
    }
  }
  return 'Unknown CPU (${runtime.nr_cpus()} cores)'
}

fn get_process_cpu_sec() f64 {
  $if windows {
    mut create, mut exit, mut kernel, mut user := C.FILETIME{}, C.FILETIME{}, C.FILETIME{}, C.FILETIME{}
    if C.GetProcessTimes(C.GetCurrentProcess(), &create, &exit, &kernel, &user) {
      k_ticks := (u64(kernel.dwHighDateTime) << 32) | u64(kernel.dwLowDateTime)
      u_ticks := (u64(user.dwHighDateTime) << 32) | u64(user.dwLowDateTime)
      return f64(k_ticks + u_ticks) / 10_000_000.0
    }
    return 0.0
  } $else {
    mut usage := C.rusage{}
    if C.getrusage(0, &usage) == 0 {
      user := f64(usage.ru_utime.tv_sec) + f64(usage.ru_utime.tv_usec) / 1_000_000.0
      sys := f64(usage.ru_stime.tv_sec) + f64(usage.ru_stime.tv_usec) / 1_000_000.0
      return user + sys
    }
    return 0.0
  }
}

fn get_cpu_usage_percent() f64 {
  t1 := time.now()
  cpu1 := get_process_cpu_sec()

  time.sleep(100 * time.millisecond)

  t2 := time.now()
  cpu2 := get_process_cpu_sec()

  wall_sec := f64(t2 - t1) / f64(time.second)
  if wall_sec <= 0 {
    return 0.0
  }
  return ((cpu2 - cpu1) / wall_sec) * 100.0 / f64(runtime.nr_cpus())
}

fn format_duration(d time.Duration) string {
  total_ms := d.milliseconds()
  if total_ms <= 0 {
    return '0ms'
  }
  if total_ms < 1000 {
    return '${total_ms}ms'
  }

  total_sec := total_ms / 1000
  days := total_sec / 86400
  hours := (total_sec % 86400) / 3600
  mins := (total_sec % 3600) / 60
  secs := total_sec % 60

  mut parts := []string{}
  if days > 0 {
    parts << '${days}d'
  }
  if hours > 0 {
    parts << '${hours}h'
  }
  if mins > 0 {
    parts << '${mins}m'
  }
  if secs > 0 || parts.len == 0 {
    parts << '${secs}s'
  }
  return parts.join(' ')
}

pub fn new_host_command() context.Command {
  mut command := context.Command{
    name:              ['host']
    description:       'Show the host information/status!'
    category:          'Owner'
    accessableby:      [context.AccessableBy.owner]
    usage:             ''
    aliases:           []
    audio:             false
    player_check:      false
    using_interaction: true
    same_voice_check:  false
    options:           []
  }
  command.execute = host_execute
  return command
}

fn host_execute(mut app context.App, mut invocation context.CommandInvocation) !bool {
  invocation.defer_reply()!

  // System & process metrics
  uname := os.uname()
  os_arch := '${uname.sysname} ${uname.release} (${uname.machine})'
  cpu_model := get_cpu_model()
  cpu_cores := runtime.nr_cpus()
  cpu_percent := get_cpu_usage_percent()

  total_ram_bytes := u64(runtime.total_memory() or { 0 })
  free_ram_bytes := u64(runtime.free_memory() or { 0 })
  total_ram_mb := f64(total_ram_bytes) / (1024.0 * 1024.0)
  total_ram_gb := total_ram_mb / 1024.0
  sys_used_mb := if total_ram_bytes > free_ram_bytes {
    f64(total_ram_bytes - free_ram_bytes) / (1024.0 * 1024.0)
  } else {
    0.0
  }

  mem := get_process_memory_stats()
  rss_mb := f64(mem.rss_bytes) / (1024.0 * 1024.0)
  heap_used_mb := f64(mem.heap_used_bytes) / (1024.0 * 1024.0)
  heap_total_mb := f64(mem.heap_total_bytes) / (1024.0 * 1024.0)
  external_mb := f64(mem.external_bytes) / (1024.0 * 1024.0)
  heap_pct := if heap_total_mb > 0 { (heap_used_mb / heap_total_mb) * 100.0 } else { 0.0 }

  uptime_str := format_duration(app.uptime.elapsed())
  gw_ping := app.client.gateway.ping()

  // Manifest & build metadata
  manifest := vmod.decode(@VMOD_FILE) or { vmod.Manifest{} }
  codename := (manifest.unknown['codename'] or { ['N/A'] })[0]
  total_pkgs := manifest.dependencies.len + manifest.catalog.len

  bot_id, bot_username, bot_avatar := if bot := app.client.users.me.get_cached() {
    bot.id, bot.username, bot.avatar or { 'unknown' }
  } else {
    'unknown', 'unknown', 'unknown'
  }

  total_members := app.client.guilds.cache.reduce(0, fn (acc int, _ string, guild discord.Guild) int {
    return acc + guild.member_count
  })

  host_info := '
    ```
    - OS: ${os_arch}
    - CPU: ${cpu_model} (${cpu_cores} cores @ ${cpu_percent:.2f}%)
    - Uptime: ${uptime_str} (Gateway Ping: ${gw_ping}ms)
    - System RAM: ${sys_used_mb:.2f} MB / ${total_ram_gb:.2f} GB
    - Process Memory: ${rss_mb:.2f} / ${total_ram_mb:.2f} (MB)
    - ├── RSS: ${rss_mb:.2f} MB
    - ├── Used Heap (GC): ${heap_used_mb:.2f} MB
    - ├── Total Heap (GC): ${heap_total_mb:.2f} MB
    - ├── Heap Usage: ${heap_pct:.2f}% (Cycles: ${mem.gc_cycles})
    - └── Non-Heap / C: ${external_mb:.2f} MB
    - V Compiler: ${version.v_version} (${@CCOMPILER} / ${@BACKEND})
    ```
  '.trim_indent()

  bot_info := '
    ```
    - Codename: ${codename}
    - Bot Version: ${manifest.version}
    - Git Commit: ${@VMODHASH}
    - Build Date (UTC): (${@BUILD_DATE})${@BUILD_TIME}
    - V Version: ${version.v_version}
    - Discord I-SDK: ${discord.metadata_version_string}
    - Bot License: ${manifest.license}
    - Guild Count: ${app.client.guilds.cache.len()}
    - User Count: ${total_members}
    - Total Packages: ${total_pkgs}
    ```
  '.trim_indent()

  embed := discord.Embed{}
    .set_author(discord.EmbedAuthorParams{
      name:     '${bot_username} Host Status'
      icon_url: discord.display_avatar_url(bot_id, bot_avatar)
    })
    .set_color(app.configs.bot.embed_color)!
    .set_fields([
      discord.EmbedField{ name: 'Host info', value: host_info },
      discord.EmbedField{ name: 'Bot info', value: bot_info },
    ])
    .set_current_timestamp()

  invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: [embed] })!
  return true
}
