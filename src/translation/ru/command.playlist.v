module ru

import mv_i18n

fn get_command_playlist_translation() (string, mv_i18n.TranslationData) {
	return 'command.playlist', {
		// INFO: Create command!
		'create_created':                               '`💿` | Создана **{0}** • `{1}`'
		'create_toolong':                               '`⚠️` | Имя плейлиста не может быть длиннее **16 символов**!'
		'des_toolong':                                  '`⚠️` | Описание плейлиста не может быть длиннее **1000 символов**!'
		'create_limit_playlist':                        '`⚠️` | Вы не можете создать более **{0} плейлистов**!'
		// INFO: Add command!
		'add_track':                                    '`🔍` | Поискал **{0}** `{1}` • {2}'
		'add_playlist':                                 '`🔍` | Поискал **{0}** `{1}` • (**{2} Песен**) • {3}'
		'add_search':                                   '`🔍` | Поискал **{0}** `{1}` • {2}'
		'add_added':                                    '`➕` | Добавлено **{0} Песен** на `{1}`'
		'add_match':                                    '`⚠️` | Пожалуйста, укажите правильное название песни или URL-адрес!'
		'add_owner':                                    '`⚠️` | Это не ваш **плейлист**!'
		'add_limit_track':                              '`⚠️` | Вы не можете добавить больше, чем **{0}**!'
		// INFO: Delete command!
		'delete_confirm':                               '`❓` | Хотите ли вы удалить `{0}`'
		'delete_deleted':                               '`❌` | Удалено `{0}`'
		'delete_notfound':                              '`⚠️` | Пожалуйста, укажите идентификатор плейлиста!'
		'delete_no':                                    '`⚠️` | Отменено **Удаление**!'
		'delete_owner':                                 '`⚠️` | Это не ваш **плейлист**!'
		// INFO: Detail command!
		'detail_private':                               '`🔒` | Эта плейлист **приватный**!'
		'detail_embed_title':                           '{0}'
		'detail_embed_footer':                          'Страница • {0}/{1} | Общая песен • {2} | Общая времени • {3}'
		'detail_track':                                 '{0}. **{1}** `[{2}]` • Автор: **{3}**'
		'detail_notfound':                              '`⚠️` | Пожалуйста, укажите идентификатор плейлиста!'
		'detail_notnumber':                             '`⚠️` | Укажите номер страницы!'
		'detail_page_notfound':                         '`⚠️` | Здесь только **{0} страницы**!'
		// INFO: Import command!
		'import_private':                               '`🔒` | Эта плейлист **приватный**!'
		'import_imported':                              '`💿` | Импортировано **{0}** • `[{1}]` • (**{2} Песен**) • {3}'
		'import_voice':                                 '`⚠️` | Чтобы использовать эту команду, вы должны находиться в голосовом канале!'
		'import_empty':                                 '`⚠️` | Эта плейлист **пуст**!'
		// INFO: All command!
		'view_embed_title':                             '{0}'
		'view_embed_footer':                            'Страница • {0}/{1} | Общая песен • {2}'
		'view_embed_playlist':                          '{0}. `{1}` • (**{2} Песен**) • Создана: `[{3} ago]`'
		'view_notnumber':                               '`⚠️` | Укажите номер страницы!'
		'view_page_notfound':                           '`⚠️` | Здесь только **{0} страницы**!'
		// INFO: Remove command!
		'remove_removed':                               '`➖` | Удалено в позиции **{0}** песню `{1}`'
		'remove_notfound':                              '`⚠️` | Пожалуйста, укажите идентификатор плейлиста!'
		'remove_song_notfound':                         '`⚠️` | Такая песня не найдена!'
		'remove_owner':                                 '`⚠️` | Это не ваш **плейлист**!'
		// INFO: SaveQueue command!
		'savequeue_saved':                              '`✅` | Сохранена **{0} Песен** на `{1}`'
		'savequeue_notfound':                           '`⚠️` | Пожалуйста, укажите идентификатор плейлиста!'
		'savequeue_owner':                              '`⚠️` | Это не ваш **плейлист**!'
		'savequeue_no_new_saved':                       '`⚠️` | Музыка `{0}` уже существует'
		'savequeue_no_tracks':                          '`⚠️` | В данный момент ни одна песня не играет!'
		// INFO: Info Command!
		'info_id':                                      '`🆔` | ID:'
		'info_total':                                   '`🎵` | Всего песен:'
		'info_created':                                 '`📅` | Создана:'
		'info_private':                                 '`👀` | Видимость:'
		'info_owner':                                   '`👑` | Владелец:'
		'info_des':                                     '`💬` | Описание:'
		'no_des':                                       'Нет описания!'
		'public':                                       'Публичная'
		'private':                                      'Приватная'
		'invalid':                                      '`⚠️` | Пожалуйста, укажите идентификатор плейлиста!'
		// INFO: Editor command!
		'edit_playlist_id_label':                       'Введите **ID**! `[a-z, A-Z, 0-9]`'
		'edit_playlist_name_label':                     'Введите **название**!'
		'edit_playlist_des_label':                      'Введите **описание**!'
		'edit_playlist_private_label':                  'Выберите **видимость**! `[public/private]`'
		'edit_success':                                 '`✅` | Успешно изменен `{0}`!'
		'edit_arg':                                     '`⚠️` | Пожалуйста, укажите идентификатор плейлиста!'
		'edit_notfound':                                '`⚠️` | Пожалуйста, укажите идентификатор плейлиста!'
		'edit_playlist_owner':                          '`⚠️` | Это не ваш **плейлист**!'
		'edit_invalid_id':                              '`⚠️` | Пожалуйста, введите действительный и несуществующий идентификатор плейлиста!'
		'edit_invalid_mode':                            '`⚠️` | Неверный выбор видимости. Пожалуйста, используйте **public** или **private**!'
		// INFO: Editor interaction!
		'ineraction_edit_playlist_id_label':            'ID'
		'ineraction_edit_playlist_name_label':          'Название'
		'ineraction_edit_playlist_des_label':           'Описание'
		'ineraction_edit_playlist_private_label':       'Видимость'
		'ineraction_edit_playlist_id_placeholder':      'Введите ID! [a-z, A-Z, 0-9]'
		'ineraction_edit_playlist_name_placeholder':    'Введите название!'
		'ineraction_edit_playlist_des_placeholder':     'Введите описание!'
		'ineraction_edit_playlist_private_placeholder': 'Введите видимость! [public/private]'
		'ineraction_edit_success':                      '`✅` | Успешно изменен `{0}`!'
		'ineraction_edit_playlist_error':               '`⚠️` | Что-то пошло не так. Пожалуйста, попробуйте еще раз!'
		'ineraction_edit_notfound':                     '`⚠️` | Пожалуйста, укажите идентификатор плейлиста!'
		'ineraction_edit_playlist_owner':               '`⚠️` | Это не ваш **плейлист**!'
		'ineraction_edit_invalid_id':                   '`⚠️` | Пожалуйста, введите действительный и несуществующий идентификатор плейлиста!'
	}
}
