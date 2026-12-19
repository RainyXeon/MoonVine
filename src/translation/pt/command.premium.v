module pt

import mv_i18n

fn get_command_premium_translation() (string, mv_i18n.TranslationData) {
	return 'command.premium', {
		// INFO: Comando de gerar!
		'gen_author':               'Gerar código premium'
		'gen_desc':                 '`🔑` | **Código gerado com sucesso** `[{0}]`\n```\n{1}\n```\n`💰` | **Plano:** `{2}`\n`📅` | **Expira em:** {3}'
		'gen_footer':               'Use • {0}redeem <code> para ativar o premium'
		// INFO: Comando de perfil!
		'profile_author':           'Perfil premium'
		'profile_error_desc':       '`⚠️` | O usuário **{0}** não é um membro premium!'
		'profile_desc':             '`👤` | **Usuário:** `{0}`\n`💰` | **Plano:** `{1}`\n`📅` | **Expira em:** {2}'
		// INFO: Comando de perfil de servidor!
		'guild_profile_author':     'Perfil do servidor premium'
		'guild_profile_desc':       '`👤` | **Servidor:** `{0}`\n`💰` | **Plano:** `{1}`\n`📅` | **Expira em:** {2}'
		// INFO: Comando de resgatar!
		'redeem_title':             'Resgatar premium'
		'redeem_desc':              '`💰` | **Plano:** `{0}`\n`📅` | **Expira em:** {1}'
		'redeem_already':           '`⚠️` | Você já é um usuário **premium**!'
		'redeem_invalid':           '`⚠️` | Código inválido. Tente novamente ou use um código válido!'
		'redeem_invalid_mode':      '`⚠️` | Tipo de ativação do premium inválido! Use `guild` ou `user`.'
		'redeem_already_guild':     '`⚠️` | Este servidor já é **premium**!'
		// INFO: Comando de remover!
		'remove_desc':              '`✅` | Premium removido de {0} com sucesso!'
		'remove_already':           '`⚠️` | {0} já teve o premium removido!'
		'remove_no_params':         '`⚠️` | Por favor, forneça o **nome de usuário** ou **ID de usuário** para remover o premium!'
		'remove_404':               '`⚠️` | O usuário {0} não é um **membro premium**!'
		// INFO: Comando de remover do servidor!
		'guild_remove_desc':        '`✅` | Premium removido do servidor {0} com sucesso!'
		'guild_remove_already':     '`⚠️` | O servidor {0} já teve o premium removido!'
		'guild_remove_no_params':   '`⚠️` | Por favor, forneça o **ID do servidor** para remover o premium!'
		'guild_remove_404':         '`⚠️` | O servidor {0} não é um **servidor premium**!'
		// INFO: Comando de lista de servidores!
		'guild_list_title':         '💫 Lista de servidores premium!'
		'guild_list_notnumber':     '`⚠️` | A página deve ser um número!'
		'guild_list_page_notfound': '`⚠️` | Apenas **{0} páginas disponíveis**!'
		// INFO: Comando de lista de usuários!
		'list_title':               '💫 Lista de usuários premium'
		'list_notnumber':           '`⚠️` | A página deve ser um número!'
		'list_page_notfound':       '`⚠️` | Apenas **{0} páginas disponíveis**!'
	}
}
