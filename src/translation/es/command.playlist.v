module es

import mv_i18n

fn get_command_playlist_translation() (string, mv_i18n.TranslationData) {
	return 'command.playlist', {
		// INFO: Create command!
		'create_created':                               '`💿` | Creada **{0}** • `{1}`'
		'create_toolong':                               '`⚠️` | ¡El nombre de la lista de reproducción no puede ser más largo que **16 caracteres**!'
		'des_toolong':                                  '`⚠️` | ¡La descripción de lista de reproducción no puede ser más larga que **1000 caracteres**!'
		'create_limit_playlist':                        '`⚠️` | ¡No puedes crear más de {0} listas de reproducción!'
		// INFO: Add command!
		'add_track':                                    '`🔍` | Buscado **{0}** `{1}` • {2}'
		'add_playlist':                                 '`🔍` | Buscado **{0}** `{1}` • (**{2} Canciones**) • {3}'
		'add_search':                                   '`🔍` | Buscado **{0}** `{1}` • {2}'
		'add_added':                                    '`➕` | Se añadieron ** canciones{0} ** a `{1}`'
		'add_match':                                    '`⚠️` | ¡Por favor proporcione un nombre de canción o URL válido!'
		'add_owner':                                    '`⚠️` | ¡No eres el **Propietario de la lista de reproducción**!'
		'add_limit_track':                              '`⚠️` | No puedes agregar más de {0} canciones.'
		// INFO: Delete command!
		'delete_confirm':                               '`❓` | Quieres eliminar `{0}`'
		'delete_deleted':                               '`❌` | Eliminada `{0}`'
		'delete_notfound':                              '`⚠️` | ¡Por favor, proporciona un ID de lista de reproducción válido!'
		'delete_no':                                    '`⚠️` | ¡Cancelado **Borrado**!'
		'delete_owner':                                 '`⚠️` | ¡No eres el **Propietario de la lista de reproducción**!'
		// INFO: Detail command!
		'detail_private':                               '`🔒` | ¡La lista de reproducción es **Privada**!'
		'detail_embed_title':                           '{0}:'
		'detail_embed_footer':                          'Página • {0}/{1} | Canciónes • {2} | Duración total • {3}'
		'detail_track':                                 '{0}. **{1}** `[{2}]` • Autor: **{3}**'
		'detail_notfound':                              '`⚠️` | ¡Por favor, proporciona un ID de lista de reproducción válido!'
		'detail_notnumber':                             '`⚠️` | ¡Por favor proporcione un número de página válido!'
		'detail_page_notfound':                         '`⚠️` | ¡Solo hay **{0} páginas**!'
		// INFO: Import command!
		'import_private':                               '`🔒` | ¡La lista de reproducción es **Privada**!'
		'import_imported':                              '`💿` | Importado **{0}** • `[{1}]` • (**{2} canciones**) • {3}'
		'import_voice':                                 '`⚠️` | ¡Necesitas estar en un canal de voz para usar este comando!'
		'import_empty':                                 '`⚠️` | ¡La lista de reproducción esta **vacía**!'
		// INFO: All command!
		'view_embed_title':                             '{0}'
		'view_embed_footer':                            'Página • {0}/{1} | listas de reproducción • {2}'
		'view_embed_playlist':                          '{0}. `{1}` • (**{2} Canciones**) • Creado: `[{3} hace]`'
		'view_notnumber':                               '`⚠️` | ¡Por favor proporcione un número de página válido!'
		'view_page_notfound':                           '`⚠️` | ¡Solo hay **{0} Páginas**!'
		// INFO: Remove command!
		'remove_removed':                               '`➖` | Se ha eliminado **{0} Número** canción de `{1}`'
		'remove_notfound':                              '`⚠️` | ¡Por favor, proporciona un ID de lista de reproducción válido!'
		'remove_song_notfound':                         '`⚠️` | ¡Canción no encontrada!'
		'remove_owner':                                 '`⚠️` | ¡No eres el **Propietario de la lista de reproducción**!'
		// INFO: SaveQueue command!
		'savequeue_saved':                              '`✅` | Guardado **{0} Canciones** a `{1}`'
		'savequeue_notfound':                           '`⚠️` | ¡Por favor, proporciona un ID de lista de reproducción válido!'
		'savequeue_owner':                              '`⚠️` | ¡No eres el **Propietario de la lista de reproducción**!'
		'savequeue_no_new_saved':                       '`⚠️` | La canción ya existe en `{0}`'
		'savequeue_no_tracks':                          '`⚠️` | ¡No hay canción en reproducción actualmente!'
		// INFO: Info Command!
		'info_id':                                      '`🆔` | ID:'
		'info_total':                                   '`🎵` | Canciones totales:'
		'info_created':                                 '`📅` | Creada:'
		'info_private':                                 '`👀` | Visibilidad:'
		'info_owner':                                   '`👑` | Propietario:'
		'info_des':                                     '`💬` | Descripción:'
		'no_des':                                       'No se ha proporcionado descripción.'
		'public':                                       'Pública'
		'private':                                      'Privada'
		'invalid':                                      '`⚠️` | ¡Por favor, proporciona un ID de lista de reproducción válido!'
		// INFO: Editor command!
		'edit_playlist_id_label':                       '**Ingresa tu nuevo ID de lista de reproducción**! `[a-z, A-Z, 0-9]`'
		'edit_playlist_name_label':                     '¡Introduce tu **Nuevo Nombre de la Lista de Reproducción**!'
		'edit_playlist_des_label':                      '¡Introduce tu **Nueva descripción de la lista de reproducción**!'
		'edit_playlist_private_label':                  '**¡Ingresa la visibilidad de tu nueva lista de reproducción**! `[public/private]`'
		'edit_success':                                 '`✅` | ¡Editado con éxito `{0}` info!'
		'edit_arg':                                     '`⚠️` | ¡Por favor, proporciona un ID de lista de reproducción válido!'
		'edit_notfound':                                '`⚠️` | ¡Por favor, proporciona un ID de lista de reproducción válido!'
		'edit_playlist_owner':                          '`⚠️` | ¡No eres el **Propietario de la lista de reproducción**!'
		'edit_invalid_id':                              '`⚠️` | ¡Por favor, introduzca un ID de lista de reproducción válido y no existente!'
		'edit_invalid_mode':                            '`⚠️` | Modo de visibilidad inválido. ¡Por favor usa **public** o **private**!'
		// INFO: Editor interaction!
		'ineraction_edit_playlist_id_label':            'Nuevo ID de lista de reproducción'
		'ineraction_edit_playlist_name_label':          'Nuevo nombre de lista de reproducción'
		'ineraction_edit_playlist_des_label':           'Nueva descripción de lista de reproducción'
		'ineraction_edit_playlist_private_label':       'Nueva visibilidad de lista de reproducción'
		'ineraction_edit_playlist_id_placeholder':      '**¡Ingresa tu nuevo ID de lista de reproducción**! `[a-z, A-Z, 0-9]`'
		'ineraction_edit_playlist_name_placeholder':    '¡Introduce tu **Nuevo Nombre de la Lista de Reproducción**!'
		'ineraction_edit_playlist_des_placeholder':     '¡Introduce tu **Nueva descripción de la lista de reproducción**!'
		'ineraction_edit_playlist_private_placeholder': '**¡Ingresa la visibilidad de tu nueva lista de reproducción**! `[public/private]`'
		'ineraction_edit_success':                      '`✅` | ¡Editado con éxito `{0}` info!'
		'ineraction_edit_playlist_error':               '`⚠️` | Algo salió mal. ¡Inténtalo de nuevo!'
		'ineraction_edit_notfound':                     '`⚠️` | ¡Por favor, proporciona un ID de lista de reproducción válido!'
		'ineraction_edit_playlist_owner':               '`⚠️` | ¡No eres el **Propietario de la lista de reproducción**!'
		'ineraction_edit_invalid_id':                   '`⚠️` | ¡Por favor, introduzca un ID de lista de reproducción válido y no existente!'
	}
}
