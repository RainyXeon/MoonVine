module pt

import libs.i18n

fn get_command_utils_translation() (string, i18n.TranslationData) {
	return 'command.utils', {
		// INFO: Comando de idioma!
		'lang_set':         '`📙` | O idioma foi definido para **{0}**!'
		'lang_change':      '`📙` | O idioma foi alterado para **{0}**!'
		'lang_perm':        '`⚠️` | Você não tem permissão para usar este comando!'
		'provide_lang':     '`⚠️` | Idioma inválido. Por favor, use:\n`{0}`'
		// INFO: Comando de desligar!
		'restart_msg':      '`🔌` | **Desligando...**'
		// INFO: Comando de prefixo!
		'prefix_set':       '`㊙️` | O prefixo foi definido para **{0}**'
		'prefix_change':    '`㊙️` | O prefixo foi alterado para **{0}**'
		'prefix_arg':       '`⚠️` | Por favor, forneça um prefixo válido!'
		'prefix_length':    '`⚠️` | O prefixo não pode ter mais de **10 caracteres**!'
		// INFO: Comando de notificação de música!
		'songnoti_set':     '`🔔` | As notificações de música foram definidas para **{0}**!'
		'songnoti_already': '`⚠️` | As notificações de música já estão **{0}**!'
		// INFO: Comando 24/7!
		'247_on':           '`✅` | O modo 24/7 está agora **ativado**!'
		'247_off':          '`❌` | O modo 24/7 está agora **desativado**!'
		'247_already':      '`⚠️` | O modo 24/7 já está **{0}**!'
		// INFO: Comando de configuração!
		'setup_msg':        '**`⚙️` | Sistema de música criado** {0}\n```Nota: Não exclua nenhuma mensagem enviada por mim para que o Sistema de Música funcione corretamente!```'
		'setup_deleted':    '**`⚙️` | Sistema de música excluído!**'
		'setup_topic':      '⏹ **Parar**\n⏮️ **Anterior**\n⏯ **Pausar/Continuar**\n⏭️ **Pular**\n🔁 **Repetir/Desativar repetição**'
		'setup_enable':     '`⚠️` | O Sistema de Música já existe!'
		'setup_null':       '`⚠️` | Sistema de Música não encontrado!'
	}
}
