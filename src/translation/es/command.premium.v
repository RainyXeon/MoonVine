module es

import mv_i18n

fn get_command_premium_translation() (string, mv_i18n.TranslationData) {
	return 'command.premium', {
		// INFO: Generate command!
		'gen_author':               'Generar Premium'
		'gen_desc':                 '🔑 | **Generado** `[{0}]`\n```{1}```\n💰 | **Plan:** `{2}`\n📅 | **Caduca:** `{3}`'
		'gen_footer':               'Canjear Premium • {0}canjear <code>\n'
		// INFO: Profile command!
		'profile_author':           'Perfil Premium'
		'profile_error_desc':       '`⚠️` | **{0}** ¡No es un usuario Premium!'
		'profile_desc':             '`👤` | **Usuario:** `{0}`\n`💰` | **Plan:** `{1}`\n`📅` | **Expira:** `{2}`'
		// INFO: Guild profile command!
		'guild_profile_author':     'Perfil Premium del Servidor'
		'guild_profile_desc':       '`👤` | **Servidor:** `{0}`\n`💰` | **Plan:** `{1}`\n`📅` | **Expira:** `{2}`'
		// INFO: Redeem command!
		'redeem_title':             'Canjear Premium'
		'redeem_desc':              '`💰` | **Plan:** `{0}`\n`📅` | **Expira:** `{1}'
		'redeem_already':           '`⚠️` | ¡Ya eres un **Usuario Premium**!'
		'redeem_invalid':           '`⚠️` | Código Premium no válido. ¡Por favor usa un código válido!'
		'redeem_invalid_mode':      '`⚠️` | Tipo de canje de Premium inválido. Usa solamente `guild` o `user`.'
		'redeem_already_guild':     '`⚠️` | ¡Este servidor ya está en **Premium**!'
		// INFO: Remove command!
		'remove_desc':              '`✅` | ¡Eliminado con éxito el Servidor Premium dé {0}!'
		'remove_already':           '`⚠️` | ¡ {0} Ya fue eliminado!'
		'remove_no_params':         '`⚠️` | ¡Por favor mencione un **Usuario** o proporcione un **ID de usuario**!'
		'remove_404':               '`⚠️` | {0}** ¡no es un usuario Premium**!'
		// INFO: Guild remove command!
		'guild_remove_desc':        '`✅` | ¡Eliminado con éxito el Servidor Premium dé {0}!'
		'guild_remove_already':     '`⚠️` | ¡El servidor de {0} ya ha sido eliminado!'
		'guild_remove_no_params':   '`⚠️` | ¡Por favor proporcione un **ID del Servidor**!'
		'guild_remove_404':         '`⚠️` | {0}** ¡no es un usuario Premium**!'
		// INFO: Guild list command
		'guild_list_title':         '💫 Lista de Servidores Premium'
		'guild_list_notnumber':     '`⚠️` | ¡Por favor proporcione un número de página válido!'
		'guild_list_page_notfound': '`⚠️` | ¡Solo hay **{0} páginas** disponibles!'
		// INFO: User list command
		'list_title':               '💫 Lista de Usuarios Premium'
		'list_notnumber':           '`⚠️` | ¡Por favor proporcione un número de página válido!'
		'list_page_notfound':       '`⚠️` | ¡Solo hay **{0} Páginas**!'
	}
}
