module hi

import mv_i18n

fn get_button_music_translation() (string, mv_i18n.TranslationData) {
	return 'button.music', {
		'queue_author':      '💾 {0}'
		'queue_description': '`📀` | वर्तमान में चल रहा है:\n**{0}** `[{1}]` • {2}\n\n`💤` | कतार का बाकी हिस्सा:**{3}**'
		'queue_footer':      'पृष्ठ • {0}/{1} | गाने • {2} | कुल अवधि • {3}'
		// INFO: Pause
		'pause_msg':         '`⏸️` | **प्लेयर** को पॉज़ किया गया है!'
		'resume_msg':        '`▶️` | **प्लेयर** को पुनरारंभ किया गया है!'
		// INFO: Skip
		'skip_msg':          '`⏭️` | **गाना** को स्किप किया गया है!'
		'skip_notfound':     '`⚠️` | स्किप करने के लिए कोई गाना नहीं मिला!'
		// INFO: Stop
		'stop_msg':          '`⏹️` | **प्लेयर** को बंद किया गया है!'
		// INFO: Volume
		'volup_msg':         '`🔊` | वॉल्यूम बदला गया है **{0}%**'
		'voldown_msg':       '`🔉` | वॉल्यूम बदला गया है **{0}%**'
		'volume_max':        '`⚠️` | अवाज अधिकतम क्षमता पे है!'
		'volume_min':        '`⚠️` | अवाज सबसे कम है!'
		// INFO: Clear
		'clear_msg':         '`🗑️` | कतार सफलतापूर्वक **हटा दी गई है**!'
		// INFO: Loop
		'loop_current':      '`🔁` | वर्तमान **गाना** को लूप किया गया है!'
		'loop_all':          '`🔁` | **कतार** को लूप किया गया है!'
		'unloop_all':        '`❌` | लूप अब **अक्षम** है!'
		'loop_invalid':      '`⚠️` | अमान्य लूप मोड। कृपया {0} का उपयोग करें!'
		'loop_already':      '`⚠️` | लूप मोड पहले से ही **{0}** है!'
		// INFO: Previous
		'previous_msg':      '`⏮️` | पिछले **गाने** को स्किप किया गया है!'
		'previous_notfound': '`⚠️` | कोई पिछला गाना नहीं मिला था!'
		// INFO: Shuffle
		'shuffle_msg':       '🔀 कतार को शफल किया गया है'
		// INFO: All filter command!
		'filter_on':         '`✅` | {0} फ़िल्टर अब **enable** है!'
		'filter_already':    '`⚠️` | {0} फ़िल्टर पहले से ही **सक्षम** है!'
		// INFO: Reset command!
		'reset_on':          '`❌` | फ़िल्टर को **रीसेट** किया गया है!'
		'reset_already':     '`⚠️` | फ़िल्टर पहले से ही **रीसेट** किया गया है!'
	}
}
