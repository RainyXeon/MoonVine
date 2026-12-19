module hi

import mv_i18n

fn get_command_playlist_translation() (string, mv_i18n.TranslationData) {
	return 'command.playlist', {
		// INFO: क्रीएट कमांड!
		'create_created':                               '`💿` | **{0}** बना दी गई • `{1}`'
		'create_toolong':                               '`⚠️` | प्लेलिस्ट का नाम **16 अक्षर** से अधिक लंबा नहीं हो सकता!'
		'des_toolong':                                  '`⚠️` | प्लेलिस्ट विवरण **1000 अक्षर** से अधिक लंबा नहीं हो सकता!'
		'create_limit_playlist':                        '`⚠️` | आप **{0} प्लेलिस्ट्स** से अधिक नहीं बना सकते!'
		// INFO: एड कमांड!
		'add_track':                                    '`🔍` | **{0}** `{1}` • {2} ने खोजा'
		'add_playlist':                                 '`🔍` | **{0}** `{1}` • (**{2} गाने**) • {3} ने खोजा'
		'add_search':                                   '`🔍` | **{0}** `{1}` • {2} ने खोजा'
		'add_added':                                    '`➕` | **{0} गाने** को `{1}` में जोड़ा गया'
		'add_match':                                    '`⚠️` | कृपया एक मान्य गाने का नाम या URL प्रदान करें!'
		'add_owner':                                    '`⚠️` | आप **प्लेलिस्ट मालिक** नहीं हैं!'
		'add_limit_track':                              '`⚠️` | आप **{0} गानों** से अधिक नहीं जोड़ सकते!'
		// INFO: डिलीट कमांड!
		'delete_confirm':                               '`❓` | क्या आप `{0}` को हटाना चाहते हैं'
		'delete_deleted':                               '`❌` | `{0}` को हटा दिया गया'
		'delete_notfound':                              '`⚠️` | कृपया एक मान्य प्लेलिस्ट आईडी प्रदान करें!'
		'delete_no':                                    '`⚠️` | **हटाना** रद्द किया गया है!'
		'delete_owner':                                 '`⚠️` | आप **प्लेलिस्ट मालिक** नहीं हैं!'
		// INFO: डिटेल कमांड!
		'detail_private':                               '`🔒` | प्लेलिस्ट **निजी** है!'
		'detail_embed_title':                           '{0}'
		'detail_embed_footer':                          'पृष्ठ • {0}/{1} | गाने • {2} | कुल अवधि • {3}'
		'detail_track':                                 '{0}. **{1}** `[{2}]` • लेखक: **{3}**'
		'detail_notfound':                              '`⚠️` | कृपया एक मान्य प्लेलिस्ट आईडी प्रदान करें!'
		'detail_notnumber':                             '`⚠️` | कृपया एक मान्य पृष्ठ संख्या प्रदान करें!'
		'detail_page_notfound':                         '`⚠️` | केवल **{0} पृष्ठ** हैं!'
		// INFO: आयतन कमांड!
		'import_private':                               '`🔒` | प्लेलिस्ट **निजी** है!'
		'import_imported':                              '`💿` | **{0}** आयात की गई • `[{1}]` • (**{2} गाने**) • {3}'
		'import_voice':                                 '`⚠️` | इस कमांड का उपयोग करने के लिए आपको एक आवाज चैनल में होना चाहिए!'
		'import_empty':                                 '`⚠️` | प्लेलिस्ट **खाली** है!'
		// INFO: ऑल कमांड!
		'view_embed_title':                             '{0}'
		'view_embed_footer':                            'पृष्ठ • {0}/{1} | प्लेलिस्ट्स • {2}'
		'view_embed_playlist':                          '{0}. `{1}` • (**{2} गाने**) • बनाया गया: `[{3} पहले]`'
		'view_notnumber':                               '`⚠️` | कृपया एक मान्य पृष्ठ संख्या प्रदान करें!'
		'view_page_notfound':                           '`⚠️` | केवल **{0} पृष्ठ** हैं!'
		// INFO: रिमूव कमांड!
		'remove_removed':                               '`➖` | **{0} संख्या** गाना `{1}` से हटा दिया गया'
		'remove_notfound':                              '`⚠️` | कृपया एक मान्य प्लेलिस्ट आईडी प्रदान करें!'
		'remove_song_notfound':                         '`⚠️` | गाना नहीं मिला!'
		'remove_owner':                                 '`⚠️` | आप **प्लेलिस्ट मालिक** नहीं हैं!'
		// INFO: सेवक्यू कमांड!
		'savequeue_saved':                              '`✅` | **{0} गाने** को `{1}` में सहेजा गया'
		'savequeue_notfound':                           '`⚠️` | कृपया एक मान्य प्लेलिस्ट आईडी प्रदान करें!'
		'savequeue_owner':                              '`⚠️` | आप **प्लेलिस्ट मालिक** नहीं हैं!'
		'savequeue_no_new_saved':                       '`⚠️` | गाना पहले से ही `{0}` में मौजूद है'
		'savequeue_no_tracks':                          '`⚠️` | कोई गाना वर्तमान में बज रहा नहीं है!'
		// INFO: इंफो कमांड!
		'info_id':                                      '`🆔` | आईडी:'
		'info_total':                                   '`🎵` | कुल गाने:'
		'info_created':                                 '`📅` | बनाया गया:'
		'info_private':                                 '`👀` | दृश्यता:'
		'info_owner':                                   '`👑` | मालिक:'
		'info_des':                                     '`💬` | विवरण:'
		'no_des':                                       'कोई विवरण प्रदान नहीं है!'
		'public':                                       'सार्वजनिक'
		'private':                                      'निजी'
		'invalid':                                      '`⚠️` | कृपया एक मान्य प्लेलिस्ट आईडी प्रदान करें!'
		// INFO: एडिटर कमांड!
		'edit_playlist_id_label':                       'अपना **नया प्लेलिस्ट आईडी** दर्ज करें! `[a-z, A-Z, 0-9]`'
		'edit_playlist_name_label':                     'अपना **नया प्लेलिस्ट नाम** दर्ज करें!'
		'edit_playlist_des_label':                      'अपना **नया प्लेलिस्ट विवरण** दर्ज करें!'
		'edit_playlist_private_label':                  'अपनी **नई प्लेलिस्ट दृश्यता** दर्ज करें! `[public/private]`'
		'edit_success':                                 '`✅` | सफलतापूर्वक **{0}** की जानकारी संपादित की गई!'
		'edit_arg':                                     '`⚠️` | कृपया एक मान्य प्लेलिस्ट आईडी प्रदान करें!'
		'edit_notfound':                                '`⚠️` | कृपया एक मान्य प्लेलिस्ट आईडी प्रदान करें!'
		'edit_playlist_owner':                          '`⚠️` | आप **प्लेलिस्ट मालिक** नहीं हैं!'
		'edit_invalid_id':                              '`⚠️` | कृपया एक मान्य और पहले से मौजूद ना होने वाला प्लेलिस्ट आईडी दर्ज करें!'
		'edit_invalid_mode':                            '`⚠️` | अमान्य दृश्यता मोड। कृपया **public** या **private** का उपयोग करें!'
		// INFO: एडिटर इंटरएक्शन!
		'ineraction_edit_playlist_id_label':            'नया प्लेलिस्ट आईडी'
		'ineraction_edit_playlist_name_label':          'नया प्लेलिस्ट नाम'
		'ineraction_edit_playlist_des_label':           'नया प्लेलिस्ट विवरण'
		'ineraction_edit_playlist_private_label':       'नई प्लेलिस्ट दृश्यता'
		'ineraction_edit_playlist_id_placeholder':      'अपना नया प्लेलिस्ट आईडी दर्ज करें! [a-z, A-Z, 0-9]'
		'ineraction_edit_playlist_name_placeholder':    'अपना नया प्लेलिस्ट नाम दर्ज करें!'
		'ineraction_edit_playlist_des_placeholder':     'अपना नया प्लेलिस्ट विवरण दर्ज करें!'
		'ineraction_edit_playlist_private_placeholder': 'अपनी नई प्लेलिस्ट दृश्यता दर्ज करें! [public/private]'
		'ineraction_edit_success':                      '`✅` | **{0}** की जानकारी संपादित की गई!'
		'ineraction_edit_playlist_error':               '`⚠️` | कुछ गड़बड़ हो गई है। कृपया पुन: प्रयास करें!'
		'ineraction_edit_notfound':                     '`⚠️` | कृपया एक मान्य प्लेलिस्ट आईडी प्रदान करें!'
		'ineraction_edit_playlist_owner':               '`⚠️` | आप **प्लेलिस्ट मालिक** नहीं हैं!'
		'ineraction_edit_invalid_id':                   '`⚠️` | कृपया एक मान्य और पहले से मौजूद ना होने वाला प्लेलिस्ट आईडी दर्ज करें!'
	}
}
