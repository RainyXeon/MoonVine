module pt

import mv_i18n

fn get_command_playlist_translation() (string, mv_i18n.TranslationData) {
	return 'command.playlist', {
		// INFO: Comando de Criar!
		'create_created':                               '`💿` | Criada **{0}** • `{1}`'
		'create_toolong':                               '`⚠️` | O nome da Playlist não pode ter mais de **16 Caracteres**!'
		'des_toolong':                                  '`⚠️` | A descrição da Playlist não pode ter mais de **1000 Caracteres**!'
		'create_limit_playlist':                        '`⚠️` | Você não pode criar mais de **{0} Playlists**!'
		// INFO: Comando de Adicionar!
		'add_track':                                    '`🔍` | Pesquisada **{0}** `{1}` • {2}'
		'add_playlist':                                 '`🔍` | Pesquisada **{0}** `{1}` • (**{2} Músicas**) • {3}'
		'add_search':                                   '`🔍` | Pesquisada **{0}** `{1}` • {2}'
		'add_added':                                    '`➕` | Adicionadas **{0} Músicas** a `{1}`'
		'add_match':                                    '`⚠️` | Por favor, forneça um nome de música ou URL válido!'
		'add_owner':                                    '`⚠️` | Você não é o **Dono da Playlist**!'
		'add_limit_track':                              '`⚠️` | Você não pode adicionar mais de **{0} Músicas**!'
		// INFO: Comando de Deletar!
		'delete_confirm':                               '`❓` | Você quer deletar `{0}`'
		'delete_deleted':                               '`❌` | Deletada `{0}`'
		'delete_notfound':                              '`⚠️` | Por favor, forneça um ID de Playlist válido!'
		'delete_no':                                    '`⚠️` | Exclusão **Cancelada**!'
		'delete_owner':                                 '`⚠️` | Você não é o **Dono da Playlist**!'
		// INFO: Comando de Detalhes!
		'detail_private':                               '`🔒` | A Playlist é **Privada**!'
		'detail_embed_title':                           '{0}'
		'detail_embed_footer':                          'Página • {0}/{1} | Músicas • {2} | Duração Total • {3}'
		'detail_track':                                 '{0}. **{1}** `[{2}]` • Autor: **{3}**'
		'detail_notfound':                              '`⚠️` | Por favor, forneça um ID de Playlist válido!'
		'detail_notnumber':                             '`⚠️` | Por favor, forneça um número de página válido!'
		'detail_page_notfound':                         '`⚠️` | Existem apenas **{0} Páginas**!'
		// INFO: Comando de Importar!
		'import_private':                               '`🔒` | A Playlist é **Privada**!'
		'import_imported':                              '`💿` | Importada **{0}** • `[{1}]` • (**{2} Músicas**) • {3}'
		'import_voice':                                 '`⚠️` | Você precisa estar em um canal de voz para usar este comando!'
		'import_empty':                                 '`⚠️` | A Playlist está **Vazia**!'
		// INFO: Comando de Visualizar Todos!
		'view_embed_title':                             '{0}'
		'view_embed_footer':                            'Página • {0}/{1} | Playlists • {2}'
		'view_embed_playlist':                          '{0}. `{1}` • (**{2} Músicas**) • Criada: `[{3} ago]`'
		'view_notnumber':                               '`⚠️` | Por favor, forneça um número de página válido!'
		'view_page_notfound':                           '`⚠️` | Existem apenas **{0} Páginas**!'
		// INFO: Comando de Remover!
		'remove_removed':                               '`➖` | Removida a música número **{0}** de `{1}`'
		'remove_notfound':                              '`⚠️` | Por favor, forneça um ID de Playlist válido!'
		'remove_song_notfound':                         '`⚠️` | Música não encontrada!'
		'remove_owner':                                 '`⚠️` | Você não é o **Dono da Playlist**!'
		// INFO: Comando de Salvar Fila!
		'savequeue_saved':                              '`✅` | Salvas **{0} Músicas** em `{1}`'
		'savequeue_notfound':                           '`⚠️` | Por favor, forneça um ID de Playlist válido!'
		'savequeue_owner':                              '`⚠️` | Você não é o **Dono da Playlist**!'
		'savequeue_no_new_saved':                       '`⚠️` | Música já existente em `{0}`'
		'savequeue_no_tracks':                          '`⚠️` | Nenhuma música está tocando atualmente!'
		// INFO: Comando de Informações!
		'info_id':                                      '`🆔` | ID:'
		'info_total':                                   '`🎵` | Total de Músicas:'
		'info_created':                                 '`📅` | Criada em:'
		'info_private':                                 '`👀` | Visibilidade:'
		'info_owner':                                   '`👑` | Dono:'
		'info_des':                                     '`💬` | Descrição:'
		'no_des':                                       'Nenhuma descrição fornecida!'
		'public':                                       'Pública'
		'private':                                      'Privada'
		'invalid':                                      '`⚠️` | Por favor, forneça um ID de Playlist válido!'
		// INFO: Comando de Editor!
		'edit_playlist_id_label':                       'Insira o seu **Novo ID da Playlist**! `[a-z, A-Z, 0-9]`'
		'edit_playlist_name_label':                     'Insira o seu **Novo Nome da Playlist**!'
		'edit_playlist_des_label':                      'Insira a sua **Nova Descrição da Playlist**!'
		'edit_playlist_private_label':                  'Insira a sua **Nova Visibilidade da Playlist**! `[pública/privada]`'
		'edit_success':                                 '`✅` | `{0}` editada com sucesso!'
		'edit_arg':                                     '`⚠️` | Por favor, forneça um ID de Playlist válido!'
		'edit_notfound':                                '`⚠️` | Por favor, forneça um ID de Playlist válido!'
		'edit_playlist_owner':                          '`⚠️` | Você não é o **Dono da Playlist**!'
		'edit_invalid_id':                              '`⚠️` | Por favor, insira um ID de Playlist válido e que não exista!'
		'edit_invalid_mode':                            '`⚠️` | Modo de Visibilidade inválido. Por favor, use **pública** ou **privada**!'
		// INFO: Interação de Editor!
		'ineraction_edit_playlist_id_label':            'Novo ID da Playlist'
		'ineraction_edit_playlist_name_label':          'Novo Nome da Playlist'
		'ineraction_edit_playlist_des_label':           'Nova Descrição da Playlist'
		'ineraction_edit_playlist_private_label':       'Nova Visibilidade da Playlist'
		'ineraction_edit_playlist_id_placeholder':      'Insira o seu Novo ID da Playlist! [a-z, A-Z, 0-9]'
		'ineraction_edit_playlist_name_placeholder':    'Insira o seu Novo Nome da Playlist!'
		'ineraction_edit_playlist_des_placeholder':     'Insira a sua Nova Descrição da Playlist!'
		'ineraction_edit_playlist_private_placeholder': 'Insira a sua Nova Visibilidade da Playlist! [pública/privada]'
		'ineraction_edit_success':                      '`✅` | `{0}` editada com sucesso!'
		'ineraction_edit_playlist_error':               '`⚠️` | Algo deu errado. Por favor, tente novamente!'
		'ineraction_edit_notfound':                     '`⚠️` | Por favor, forneça um ID de Playlist válido!'
		'ineraction_edit_playlist_owner':               '`⚠️` | Você não é o **Dono da Playlist**!'
		'ineraction_edit_invalid_id':                   '`⚠️` | Por favor, insira um ID de Playlist válido e que não exista!'
	}
}
