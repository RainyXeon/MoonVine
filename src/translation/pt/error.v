module pt

import mv_i18n

fn get_error_translation() (string, mv_i18n.TranslationData) {
	return 'error', {
		// INFO: Número inválido
		'number_invalid':        '`⚠️` | Por favor, forneça um número válido!'
		// INFO: Executar quando inválido
		'no_node':               '`⚠️` | Nenhum servidor Lavalink foi encontrado. Por favor, tente novamente em **5 minutos**!'
		// INFO: Nenhuma música está tocando atualmente!
		'no_player':             '`⚠️` | Nenhuma música está tocando no momento!'
		// INFO: Precisa entrar no canal de voz & mesmo canal de voz para usar o comando!
		'no_in_voice':           '`⚠️` | Você não está em um canal de voz!'
		'no_same_voice':         '`⚠️` | Você não está no mesmo canal de voz que eu!'
		// INFO: Sem permissão!
		'no_perms':              '`⚠️` | Eu não tenho permissão **{0}** para executar este comando!'
		'no_perms_channel':      '`⚠️` | Eu não tenho permissão **{0}** no canal <#{1}> para executar este comando!'
		// INFO: Obtendo erro!
		'unexpected_error':      '`⚠️` | Algo deu errado. Por favor, tente novamente mais tarde!'
		// INFO: Proprietário do cliente!
		'owner_only':            '`⚠️` | Você não é meu **Proprietário**!'
		// INFO: Sem evento premium!
		'no_premium_author':     'Premium'
		'no_premium_desc':       '`⚠️` | Você não é um usuário Premium!'
		'no_guild_premium_desc': '`⚠️` | Você não está em um servidor premium!'
		// INFO: Limite de taxa!
		'ratelimit':             '`⚠️` | Você está realizando ações muito rapidamente. Por favor, espere **{0} segundos**!'
		// INFO: Argumentos ausentes
		'arg_error':             '`⚠️` | Argumento inválido. Por favor, use {0}'
		// INFO: Erro do Top.gg
		'topgg_error_author':    '❌ | Erro no Top.gg'
		'topgg_error_desc':      'Ocorreu uma exceção ao verificar seu voto no Top.gg, isso pode ser porque o Top.gg está fora do ar. Por favor, tente novamente em 5-10 minutos.'
		'topgg_vote_author':     '❌ | Você ainda não votou'
		'topgg_vote_desc':       'Para usar este comando, você precisa votar neste bot!'
		'topgg_vote_button':     'Clique aqui para votar!'
	}
}
