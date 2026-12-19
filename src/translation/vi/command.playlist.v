module vi

import mv_i18n

fn get_command_playlist_translation() (string, mv_i18n.TranslationData) {
	return 'command.playlist', {
		// INFO: Create command!
		'create_created':                               '`💿` | Đã tạo **{0}** • `{1}`'
		'create_toolong':                               '`⚠️` | Tên danh sách phát không được dài hơn **16 ký tự**!'
		'des_toolong':                                  '`⚠️` | Mô tả danh sách phát không được dài hơn **1000 ký tự**!'
		'create_limit_playlist':                        '`⚠️` | Bạn không thể tạo nhiều hơn **{0} Danh sách phát**!'
		// INFO: Add command!
		'add_track':                                    '`🔍` | Đã tìm kiếm **{0}** `{1}` • {2}'
		'add_playlist':                                 '`🔍` | Đã tìm kiếm **{0}** `{1}` • (**{2} Bài hát**) • {3}'
		'add_search':                                   '`🔍` | Đã tìm kiếm **{0}** `{1}` • {2}'
		'add_added':                                    '`➕` | Đã thêm **{0} Bài hát** vào `{1}`'
		'add_match':                                    '`⚠️` | Vui lòng cung cấp tên bài hát hoặc URL hợp lệ!'
		'add_owner':                                    '`⚠️` | Bạn không phải là **Chủ sở hữu danh sách phát**!'
		'add_limit_track':                              '`⚠️` | Bạn không thể thêm nhiều hơn **{0} bài hát**!'
		// INFO: Delete command!
		'delete_confirm':                               '`❓` | Bạn có muốn xóa `{0}`'
		'delete_deleted':                               '`❌` | Đã xóa `{0}`'
		'delete_notfound':                              '`⚠️` | Vui lòng cung cấp ID danh sách phát hợp lệ!'
		'delete_no':                                    '`⚠️` | Đã hủy **Xóa**!'
		'delete_owner':                                 '`⚠️` | Bạn không phải là **Chủ sở hữu danh sách phát**!'
		// INFO: Detail command!
		'detail_private':                               '`🔒` | Danh sách phát là **Riêng tư**!'
		'detail_embed_title':                           '{0}'
		'detail_embed_footer':                          'Trang • {0}/{1} | Bài hát • {2} | Tổng thời lượng • {3}'
		'detail_track':                                 '{0}. **{1}** `[{2}]` • Tác giả: **{3}**'
		'detail_notfound':                              '`⚠️` | Vui lòng cung cấp ID danh sách phát hợp lệ!'
		'detail_notnumber':                             '`⚠️` | Vui lòng cung cấp số trang hợp lệ!'
		'detail_page_notfound':                         '`⚠️` | Chỉ có **{0} trang**!'
		// INFO: Import command!
		'import_private':                               '`🔒` | Danh sách phát là **Riêng tư**!'
		'import_imported':                              '`💿` | Đã nhập **{0}** • `[{1}]` • (**{2} Bài hát**) • {3}'
		'import_voice':                                 '`⚠️` | Bạn cần ở trong kênh thoại để sử dụng lệnh này!'
		'import_empty':                                 '`⚠️` | Danh sách phát **trống**!'
		// INFO: All command!
		'view_embed_title':                             '{0}'
		'view_embed_footer':                            'Trang • {0}/{1} | Danh sách phát • {2}'
		'view_embed_playlist':                          '{0}. `{1}` • (**{2} Bài hát**) • Đã tạo: `[{3} trước]`'
		'view_notnumber':                               '`⚠️` | Vui lòng cung cấp số trang hợp lệ!'
		'view_page_notfound':                           '`⚠️` | Chỉ có **{0} trang**!'
		// INFO: Remove command!
		'remove_removed':                               '`➖` | Đã xóa bài hát **{0} Number** khỏi `{1}`'
		'remove_notfound':                              '`⚠️` | Vui lòng cung cấp ID danh sách phát hợp lệ!'
		'remove_song_notfound':                         '`⚠️` | Bài hát không được tìm thấy!'
		'remove_owner':                                 '`⚠️` | Bạn không phải là **Chủ sở hữu danh sách phát**!'
		// INFO: SaveQueue command!
		'savequeue_saved':                              '`✅` | Đã lưu **{0} Bài hát** vào `{1}`'
		'savequeue_notfound':                           '`⚠️` | Vui lòng cung cấp ID danh sách phát hợp lệ!'
		'savequeue_owner':                              '`⚠️` | Bạn không phải là **Chủ sở hữu danh sách phát**!'
		'savequeue_no_new_saved':                       '`⚠️` | Bài hát đã tồn tại trong `{0}`'
		'savequeue_no_tracks':                          '`⚠️` | Hiện tại không có bài hát nào đang phát!'
		// INFO: Info Command!
		'info_id':                                      '`🆔` | ID:'
		'info_total':                                   '`🎵` | Tổng số bài hát:'
		'info_created':                                 '`📅` | Tạo:'
		'info_private':                                 '`👀` | Hiển thị:'
		'info_owner':                                   '`👑` | Người sở hữu:'
		'info_des':                                     '`💬` | Sự miêu tả:'
		'no_des':                                       'Không có mô tả được cung cấp!'
		'public':                                       'Công cộng'
		'private':                                      'Riêng tư'
		'invalid':                                      '`⚠️` | Vui lòng cung cấp ID danh sách phát hợp lệ!'
		// INFO: Editor command!
		'edit_playlist_id_label':                       'Nhập **ID danh sách phát mới** của bạn! `[a-z, A-Z, 0-9]`'
		'edit_playlist_name_label':                     'Nhập **Tên danh sách phát mới** của bạn!'
		'edit_playlist_des_label':                      'Nhập **Mô tả danh sách phát mới** của bạn!'
		'edit_playlist_private_label':                  'Nhập **Chế độ hiển thị danh sách phát mới** của bạn! `[public/private]`'
		'edit_success':                                 '`✅` | Đã chỉnh sửa thành công thông tin `{0}`!'
		'edit_arg':                                     '`⚠️` | Vui lòng cung cấp ID danh sách phát hợp lệ!'
		'edit_notfound':                                '`⚠️` | Vui lòng cung cấp ID danh sách phát hợp lệ!'
		'edit_playlist_owner':                          '`⚠️` | Bạn không phải là **Chủ sở hữu danh sách phát**!'
		'edit_invalid_id':                              '`⚠️` | Vui lòng nhập ID danh sách phát hợp lệ và không tồn tại!'
		'edit_invalid_mode':                            '`⚠️` | Chế độ hiển thị không hợp lệ. Vui lòng sử dụng **public** hoặc **private**!'
		// INFO: Editor interaction!
		'ineraction_edit_playlist_id_label':            'ID danh sách phát mới'
		'ineraction_edit_playlist_name_label':          'Tên danh sách phát mới'
		'ineraction_edit_playlist_des_label':           'Mô tả danh sách phát mới'
		'ineraction_edit_playlist_private_label':       'Hiển thị danh sách phát mới'
		'ineraction_edit_playlist_id_placeholder':      'Nhập ID danh sách phát mới của bạn! [a-z, A-Z, 0-9]'
		'ineraction_edit_playlist_name_placeholder':    'Nhập tên danh sách phát mới của bạn!'
		'ineraction_edit_playlist_des_placeholder':     'Nhập Mô tả danh sách phát mới của bạn!'
		'ineraction_edit_playlist_private_placeholder': 'Nhập Chế độ hiển thị danh sách phát mới của bạn! [public/private]'
		'ineraction_edit_success':                      '`✅` | Đã chỉnh sửa thành công thông tin `{0}`!'
		'ineraction_edit_playlist_error':               '`⚠️` | Đã xảy ra lỗi. Vui lòng thử lại!'
		'ineraction_edit_notfound':                     '`⚠️` | Vui lòng cung cấp ID danh sách phát hợp lệ!'
		'ineraction_edit_playlist_owner':               '`⚠️` | Bạn không phải là **Chủ sở hữu danh sách phát**!'
		'ineraction_edit_invalid_id':                   '`⚠️` | Vui lòng nhập ID danh sách phát hợp lệ và không tồn tại!'
	}
}
