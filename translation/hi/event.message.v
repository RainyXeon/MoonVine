module hi

import libs.i18n

fn get_event_message_translation() (string, i18n.TranslationData) {
	return 'event.message', {
		// INFO: Help command!
		'intro1':   '・**{0}** एक उन्नत संगीत बॉट है जिसमें भरपूर सुविधाएं हैं!'
		'intro2':   '・**RainyXeon** द्वारा संचालित'
		'intro3':   '・**1sT - service** के साथ साझेदारी'
		'prefix':   '・**बॉट प्रिफ़िक्स:** {0}'
		'ver':      '・**बॉट संस्करण:** `{0}`'
		'djs':      '・**डिस्कॉर्ड.js:** `{0}`'
		'lavalink': '・**ऑटोफिक्स:** `{0}`'
		'help1':    '・**शुरुआत के लिए:** {0}'
		'help2':    '・**अधिक जानकारी के लिए:** {0}'
		'wel':      '👋 {0} में आपका स्वागत है'
		'codename': '・**कोडनेम:** `{0}`'
	}
}
