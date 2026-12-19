module ru

import mv_i18n

fn get_error_translation() (string, mv_i18n.TranslationData) {
	return 'error', {
		// INFO: Invalid Number
		'number_invalid':        '`⚠️` | Пожалуйста, укажите число!'
		// INFO: Execute when invalid
		'no_node':               '`⚠️` | Сервер Lavalink не найден. Пожалуйста, повторите попытку через **5 минут**!'
		// INFO: No song is currently playing!
		'no_player':             '`⚠️` | В данный момент ни одна песня не играет!'
		// INFO: Need to join voice & same voice to use command!
		'no_in_voice':           '`⚠️` | Вы не находитесь в голосовом канале!'
		'no_same_voice':         '`⚠️` | Вы находитесь не на том же голосовом канале!'
		// INFO: No permission!
		'no_perms':              '`⚠️` | У меня нет **{0}** разрешения на выполнение этой команды!'
		'no_perms_channel':      '`⚠️` | У меня нет **{0}** прав в <#{1}> для выполнения этой команды!'
		// INFO: Getting error!
		'unexpected_error':      '`⚠️` | Что-то пошло не так. Пожалуйста, повторите попытку позже!'
		// INFO: Client owner!
		'owner_only':            '`⚠️` | Ты не мой **владелец**!'
		// INFO: No premium Event!
		'no_premium_author':     'Премиум'
		'no_premium_desc':       '`⚠️` | Вы не являетесь пользователем Premium!'
		'no_guild_premium_desc': '`⚠️` | Вы не состоите в премиум ДС сервере!'
		// INFO: Rate limit!
		'ratelimit':             '`⚠️` | Вы выполняете действия слишком быстро. Пожалуйста, подождите через **{0} секунд**!'
		// INFO: Missing args
		'arg_error':             '`⚠️` | Недопустимый аргумент. Пожалуйста, используйте {0}'
		// INFO: Top.gg error
		'topgg_error_author':    '❌ | Top.gg ошибка'
		'topgg_error_desc':      'При проверке вашего голоса на сайте top.gg произошел ошибка. Это может быть связано с тем, что Top.gg не работает. Пожалуйста, повторите попытку через 5–10 минут.'
		'topgg_vote_author':     '❌ | Вы еще не проголосовали'
		'topgg_vote_desc':       'Чтобы использовать эту команду, вам необходимо проголосовать за этого бота!'
		'topgg_vote_button':     'Нажмите здесь, чтобы проголосовать!'
	}
}
