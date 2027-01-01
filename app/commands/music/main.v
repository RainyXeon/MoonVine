module music

import app.context
import libs.discord.core as discord

pub fn initialize(mut app context.App) {
	app.add_commands('Music', [
		new_join_command(),
		new_stop_command(),
		new_play_command(),
		new_volume_command(),
		new_pause_command(),
		new_resume_command(),
		new_skip_command(),
		new_previous_command(),
		new_skipto_command(),
		new_replay_command(),
		new_nowplaying_command()
	])
}

fn error_response(mut app context.App, mut invocation context.CommandInvocation, section string, key string, err ?IError) !bool {
	if e := err {
		app.log_error('Command Error: ${e}')
	}

	embed := discord.Embed{}
		.set_description(app.i18n.get(invocation.language, section, key))
		.set_color(app.configs.bot.embed_color)

	invocation.edit_reply(discord.EditMessageParams{ content: ' ', embeds: [embed] })!
	return true
}

fn autocomplete_quick_answer(interaction discord.InteractionCreateEvent, name string, value string) !bool {
	interaction.autocomplete([discord.ApplicationCommandOptionChoice{ name: name, value: value }])!
	return true
}
