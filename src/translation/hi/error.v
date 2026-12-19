module hi

import mv_i18n

fn get_error_translation() (string, mv_i18n.TranslationData) {
	return 'error', {
		// INFO: Invalid Number
		'number_invalid':    '`⚠️` | कृपया एक मान्य संख्या प्रदान करें!'
		// INFO: Execute when invalid
		'no_node':           '`⚠️` | कोई Lavalink सर्वर नहीं मिला। कृपया **5 मिनट** बाद पुनः प्रयास करें!'
		// INFO: No song is currently playing!
		'no_player':         '`⚠️` | वर्तमान में कोई गाना नहीं बज रहा है!'
		// INFO: Need to join voice & same voice to use command!
		'no_in_voice':       '`⚠️` | आप एक आवाज चैनल में नहीं हैं!'
		'no_same_voice':     '`⚠️` | आप मेरे से समान आवाज चैनल में नहीं हैं!'
		// INFO: No permission!
		'no_perms':          '`⚠️` | मेरे पास इस कमांड को निष्पादित करने के लिए **{0}** अनुमति नहीं है!'
		'no_perms_channel':  '`⚠️` | I do not have **{0}** permission in <#{1}> to execute this command!'
		// INFO: Getting error!
		'unexpected_error':  '`⚠️` | कुछ गड़बड़ हो गया है। कृपया बाद में पुनः प्रयास करें!'
		// INFO: Client owner!
		'owner_only':        '`⚠️` | आप मेरे **मालिक** नहीं हैं!'
		// INFO: No premium Event!
		'no_premium_author': 'प्रीमियम'
		'no_premium_desc':   '`⚠️` | आप प्रीमियम उपयोगकर्ता नहीं हैं!'
		// INFO: Rate limit!
		'ratelimit':         '`⚠️` | आप बहुत तेजी से क्रियाएँ कर रहे हैं। कृपया **{0} सेकंड** के लिए प्रतीक्षा करें!'
		// INFO: Missing args
		'arg_error':         '`⚠️` | अमान्य तर्क। कृपया {0} का उपयोग करें।'
	}
}
