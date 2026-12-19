module en

import mv_i18n

fn get_command_playlist_translation() (string, mv_i18n.TranslationData) {
	return 'command.playlist', {
		// INFO: Create command!
		'create_created':                               '`💿` | Created **{0}** • `{1}`'
		'create_toolong':                               '`⚠️` | Playlist Name can not be longer than **16 Characters**!'
		'des_toolong':                                  '`⚠️` | Playlist Description can not be longer than **1000 Characters**!'
		'create_limit_playlist':                        '`⚠️` | You can not create more than **{0} Playlists**!'
		// INFO: Add command!
		'add_track':                                    '`🔍` | Searched **{0}** `{1}` • {2}'
		'add_playlist':                                 '`🔍` | Searched **{0}** `{1}` • (**{2} Songs**) • {3}'
		'add_search':                                   '`🔍` | Searched **{0}** `{1}` • {2}'
		'add_added':                                    '`➕` | Added **{0} Songs** to `{1}`'
		'add_match':                                    '`⚠️` | Please provide a valid song name or URL!'
		'add_owner':                                    '`⚠️` | You are not the **Playlist Owner**!'
		'add_limit_track':                              '`⚠️` | You can not add more than **{0} Songs**!'
		// INFO: Delete command!
		'delete_confirm':                               '`❓` | Do you want to delete `{0}`'
		'delete_deleted':                               '`❌` | Deleted `{0}`'
		'delete_notfound':                              '`⚠️` | Please provide a valid Playlist ID!'
		'delete_no':                                    '`⚠️` | Cancelled **Deletion**!'
		'delete_owner':                                 '`⚠️` | You are not the **Playlist Owner**!'
		// INFO: Detail command!
		'detail_private':                               '`🔒` | Playlist is **Private**!'
		'detail_embed_title':                           '{0}'
		'detail_embed_footer':                          'Page • {0}/{1} | Songs • {2} | Total Duration • {3}'
		'detail_track':                                 '{0}. **{1}** `[{2}]` • Author: **{3}**'
		'detail_notfound':                              '`⚠️` | Please provide a valid Playlist ID!'
		'detail_notnumber':                             '`⚠️` | Please provide a valid page number!'
		'detail_page_notfound':                         '`⚠️` | There are only **{0} Pages**!'
		// INFO: Import command!
		'import_private':                               '`🔒` | Playlist is **Private**!'
		'import_imported':                              '`💿` | Imported **{0}** • `[{1}]` • (**{2} Songs**) • {3}'
		'import_voice':                                 '`⚠️` | You need to be in a voice channel to use this command!'
		'import_empty':                                 '`⚠️` | Playlist is **Empty**!'
		// INFO: All command!
		'view_embed_title':                             '{0}'
		'view_embed_footer':                            'Page • {0}/{1} | Playlists • {2}'
		'view_embed_playlist':                          '{0}. `{1}` • (**{2} Songs**) • Created: `[{3} ago]`'
		'view_notnumber':                               '`⚠️` | Please provide a valid page number!'
		'view_page_notfound':                           '`⚠️` | There are only **{0} Pages**!'
		// INFO: Remove command!
		'remove_removed':                               '`➖` | Removed **{0} Number** song from `{1}`'
		'remove_notfound':                              '`⚠️` | Please provide a valid Playlist ID!'
		'remove_song_notfound':                         '`⚠️` | Song not found!'
		'remove_owner':                                 '`⚠️` | You are not the **Playlist Owner**!'
		// INFO: SaveQueue command!
		'savequeue_saved':                              '`✅` | Saved **{0} Songs** to `{1}`'
		'savequeue_notfound':                           '`⚠️` | Please provide a valid Playlist ID!'
		'savequeue_owner':                              '`⚠️` | You are not the **Playlist Owner**!'
		'savequeue_no_new_saved':                       '`⚠️` | Song already exists in `{0}`'
		'savequeue_no_tracks':                          '`⚠️` | No song is currently playing!'
		// INFO: Info Command!
		'info_id':                                      '`🆔` | ID:'
		'info_total':                                   '`🎵` | Total Songs:'
		'info_created':                                 '`📅` | Created:'
		'info_private':                                 '`👀` | Visibility:'
		'info_owner':                                   '`👑` | Owner:'
		'info_des':                                     '`💬` | Description:'
		'no_des':                                       'No description is provided!'
		'public':                                       'Public'
		'private':                                      'Private'
		'invalid':                                      '`⚠️` | Please provide a valid Playlist ID!'
		// INFO: Editor command!
		'edit_playlist_id_label':                       'Enter your **New Playlist ID**! `[a-z, A-Z, 0-9]`'
		'edit_playlist_name_label':                     'Enter your **New Playlist Name**!'
		'edit_playlist_des_label':                      'Enter your **New Playlist Description**!'
		'edit_playlist_private_label':                  'Enter your **New Playlist Visibility**! `[public/private]`'
		'edit_success':                                 '`✅` | Successfully edited `{0}` info!'
		'edit_arg':                                     '`⚠️` | Please provide a valid Playlist ID!'
		'edit_notfound':                                '`⚠️` | Please provide a valid Playlist ID!'
		'edit_playlist_owner':                          '`⚠️` | You are not the **Playlist Owner**!'
		'edit_invalid_id':                              '`⚠️` | Please enter a valid and non existing Playlist ID!'
		'edit_invalid_mode':                            '`⚠️` | Invalid Visibility mode. Please use **public** or **private**!'
		// INFO: Editor interaction!
		'ineraction_edit_playlist_id_label':            'New Playlist ID'
		'ineraction_edit_playlist_name_label':          'New Playlist Name'
		'ineraction_edit_playlist_des_label':           'New Playlist Description'
		'ineraction_edit_playlist_private_label':       'New Playlist Visibility'
		'ineraction_edit_playlist_id_placeholder':      'Enter your New Playlist ID! [a-z, A-Z, 0-9]'
		'ineraction_edit_playlist_name_placeholder':    'Enter your New Playlist Name!'
		'ineraction_edit_playlist_des_placeholder':     'Enter your New Playlist Description!'
		'ineraction_edit_playlist_private_placeholder': 'Enter your New Playlist Visibility! [public/private]'
		'ineraction_edit_success':                      '`✅` | Successfully edited `{0}` info!'
		'ineraction_edit_playlist_error':               '`⚠️` | Something went wrong. Please try again!'
		'ineraction_edit_notfound':                     '`⚠️` | Please provide a valid Playlist ID!'
		'ineraction_edit_playlist_owner':               '`⚠️` | You are not the **Playlist Owner**!'
		'ineraction_edit_invalid_id':                   '`⚠️` | Please enter a valid and non existing Playlist ID!'
	}
}
