module info

import app.context
import libs.discord.core as discord
import v.vmod
import v.util.version

pub fn new_info_command() context.Command {
	mut command := context.Command{
		name:              ['info']
		description:       'Shows the information of the Bot'
		category:          'Info'
		accessableby:      [.member]
		usage:             ''
		aliases:           []
		audio:             false
		using_interaction: true
		same_voice_check:  false
		options:           []
	}
	command.execute = info_execute
	return command
}

fn info_execute(mut app context.App, mut invocation context.CommandInvocation) !bool {
	invocation.defer_reply()!

	manifest := vmod.decode(@VMOD_FILE) or { vmod.Manifest{} }
	codename := (manifest.unknown['codename'] or { ['N/A'] })[0]
	author := if manifest.author != '' { manifest.author } else { 'N/A' }
	license := if manifest.license != '' { manifest.license } else { 'Apache-2.0' }
	total_pkgs := manifest.dependencies.len + manifest.catalog.len
	bot_id, bot_username, bot_avatar := if bot := app.client.users.me.get_cached() {
		bot.id, bot.username, bot.avatar or { 'unknown' }
	} else {
		'unknown', 'unknown', 'unknown'
	}

	total_members := app.client.guilds.cache.reduce(0, fn (acc int, _ string, guild discord.Guild) int {
		return acc + guild.member_count
	})

	bot_info := '
		```
		Codename          | ${codename}
		Bot Version       | ${manifest.version}
		Git Commit        | ${@VMODHASH}
		V Version         | ${version.v_version}
		C Compiler        | ${@CCOMPILER} (${@BACKEND})
		Build Date (UTC)  | (${@BUILD_DATE}) ${@BUILD_TIME}
		Discord I-SDK     | ${discord.metadata_version_string}
		Bot License       | ${manifest.license}
		Guild Count       | ${app.client.guilds.cache.len()}
		User Count        | ${total_members}
		Total Packages    | ${total_pkgs}
		Author            | ${author}
		License           | ${license}
		```
	'.trim_indent()

	embed := discord.Embed{}
		.set_author(discord.EmbedAuthorParams{
			name:     bot_username
			icon_url: discord.display_avatar_url(bot_id, bot_avatar)
		})
		.set_fields([discord.EmbedField{ name: 'Bot Info', value: bot_info }])
		.set_color(app.configs.bot.embed_color)

	invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: [embed] })!
	return true
}
