module info

import context
import libs.discord
import runtime
import time
import v.vmod
import v.util.version

$if windows {
	#include <windows.h>
	#include <processthreadsapi.h>

	pub struct C.FILETIME {
		dwLowDateTime  u32
		dwHighDateTime u32
	}

	fn C.GetCurrentProcess() voidptr
	fn C.GetProcessTimes(hProcess voidptr, lpCreationTime &C.FILETIME, lpExitTime &C.FILETIME, lpKernelTime &C.FILETIME, lpUserTime &C.FILETIME) bool
} $else {
	#include <sys/resource.h>

	pub struct C.rusage {
		ru_utime  C.timeval
		ru_stime  C.timeval
		ru_maxrss i64
		ru_minflt i64
		ru_majflt i64
	}

	fn C.getrusage(who int, usage &C.rusage) int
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
	// Normalized across all available CPU cores
	return ((cpu2 - cpu1) / wall_sec) * 100.0 / f64(runtime.nr_cpus())
}

pub fn new_info_command()  context.Command {
	mut command := context.Command{
		name:              ['info']
		description:       'Shows the information of the Bot'
		category:          'Info'
		accessableby:      [context.AccessableBy.member]
		usage:             ''
		aliases:           []
		audio:             false
		player_check:      false
		using_interaction: true
		same_voice_check:  false
		options:           []
	}
	command.execute = info_execute
	return command
}

fn info_execute(mut app context.App, mut invocation context.CommandInvocation) !bool {
	invocation.defer_reply()!

	// Resource metrics
	used_ram_mb := f64(runtime.used_memory() or { 0 }) / (1024.0 * 1024.0)
	total_ram_mb := f64(runtime.total_memory() or { 0 }) / (1024.0 * 1024.0)
	cpu_percent := get_cpu_usage_percent()

	mut manifest := vmod.decode(@VMOD_FILE) or { vmod.Manifest{} }
	defer {
		unsafe { free_vmod_manifest(mut manifest) }
	}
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

	raw_info := '
		```
		Codename          | ${codename}
		Bot Version       | ${manifest.version}
		Git Commit        | ${@VMODHASH}
		V Version         | ${version.v_version}
		C Compiler        | ${@CCOMPILER} (${@BACKEND})
		Target OS / Arch  | ${@OS} / ${@PLATFORM} (${runtime.nr_cpus()} CPUs)
		CPU Usage         | ${cpu_percent:.2f}%
		Memory Usage      | ${used_ram_mb:.2f} MB / ${total_ram_mb:.0f} MB
		Build Date (UTC)  | (${@BUILD_DATE}) ${@BUILD_TIME}
		Discord I-SDK     | ${discord.metadata_version_string}
		Bot License       | ${manifest.license}
		Guild Count       | ${app.client.guilds.cache.len()}
		User Count        | ${total_members}
		Total Packages    | ${total_pkgs}
		```
	'
	bot_info := raw_info.trim_indent()
	avatar_url := discord.display_avatar_url(bot_id, bot_avatar)
	mut fields := [discord.EmbedField{
		name:  'Bot Info'
		value: bot_info
	}]
	defer {
		unsafe {
			raw_info.free()
			bot_info.free()
			avatar_url.free()
			(&array(&fields)).free()
		}
	}

	embed := discord.Embed{}
		.set_author(discord.EmbedAuthorParams{
			name:     bot_username
			icon_url: avatar_url
		})
		.set_fields(fields)
		.set_color(app.configs.bot.embed_color)!

	mut embeds := [embed]
	defer {
		unsafe { (&array(&embeds)).free() }
	}
	invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: embeds })!
	return true
}

@[unsafe]
fn free_vmod_manifest(mut m vmod.Manifest) {
	unsafe {
		m.name.free()
		m.base_url.free()
		m.description.free()
		m.version.free()
		m.license.free()
		m.repo_url.free()
		m.repo_branch.free()
		m.author.free()
		m.backend.free()
		m.dependencies.free()
		for _, mut vals in m.unknown {
			vals.free()
		}
		m.unknown.free()
		for _, mut v in m.catalog {
			v.free()
		}
		m.catalog.free()
		m.workspaces.free()
	}
}
