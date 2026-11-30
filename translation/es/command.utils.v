module es

import libs.i18n

fn get_command_utils_translation() (string, i18n.TranslationData) {
	return 'command.utils', {
		// INFO: Language command!
		'lang_set':         '`📙` | ¡El idioma se ha establecido en **{0}**!'
		'lang_change':      '`🔧` | *Se ha cambiado el idioma a:* `{0}`'
		'lang_perm':        '`⚠️` | ¡No tienes permiso para usar este comando!'
		'provide_lang':     '`⚠️` | Idioma inválido. ¡Por favor usa {0}!'
		// INFO: Shutdown command!
		'restart_msg':      '`🔌` | **Apagando**...'
		// INFO: Prefix command!
		'prefix_set':       '`㊙️` | Prefijo ha sido establecido a ** **{0}**'
		'prefix_change':    '`㊙️` |  El prefijo se ha cambiado a **{0}**'
		'prefix_arg':       '`⚠️` | ¡Por favor proporcione un prefijo válido!'
		'prefix_length':    '`⚠️` | ¡El prefijo no puede tener más de **10 caracteres**!'
		// INFO: SongNoti command!
		'songnoti_set':     '`🔔` | ¡Las notificaciones de la canción se han establecido a **{0}**!'
		'songnoti_already': '`⚠️` | ¡Las notificaciones de canciones ya están configuradas en **{0}**!'
		// INFO: 24/7 command!
		'247_on':           '`✅` | ¡El modo 24/7 ahora está **Habilitado**!'
		'247_off':          '`❌` | ¡El modo 24/7 ahora está **Deshabilitado**!'
		'247_already':      '¡`⚠️` | ¡El modo 24/7 ya está configurado como **{0}**!'
		// INFO: Setup command!
		'setup_msg':        '**`⚙️` | Sistema de Música Creado** {0}\n```Nota: ¡No borre ningún mensaje enviado por mí para que el Sistema de Música funcione correctamente!```'
		'setup_deleted':    '**`⚙️` | Sistema de Música Eliminado!**'
		'setup_topic':      '⏹️ **Detener**\n⏮️ **Anterior**\n⏯️ **Pausar/Reanudar**\n⏭️ **Saltar**\n🔁 **Activar/Desactivar bucle**'
		'setup_enable':     '`⚠️` | ¡El sistema de música ya existe!'
		'setup_null':       '`⚠️` | ¡Sistema de Música no encontrado!'
	}
}
