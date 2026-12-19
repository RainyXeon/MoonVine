module ko

import mv_i18n

fn get_command_premium_translation() (string, mv_i18n.TranslationData) {
	return 'command.premium', {
		// INFO: Generate command!
		'gen_author':               '프리미엄 키 생성!'
		'gen_desc':                 '`🔑` | **생성됨!** `[{0}]`\n```\n{1}\n```\n`💰` | **플랜:** `{2}`\n`📅` | **사용기한:** {3}'
		'gen_footer':               '프리미엄 코드 사용법 • {0}redeem <code>'
		// INFO: Profile command!
		'profile_author':           '프리미엄 프로필'
		'profile_error_desc':       '`⚠️` | **{0}**는 프리미엄 사용자가 아니에요!'
		'profile_desc':             '`👤` | **사용자:** `{0}`\n`💰` | **플랜:** `{1}`\n`📅` | **사용기한:** {2}'
		// INFO: Guild profile command!
		'guild_profile_author':     'Guild Premium Profile'
		'guild_profile_desc':       '`👤` | **Guild:** `{0}`\n`💰` | **플랜:** `{1}`\n`📅` | **사용기한:** {2}'
		// INFO: Redeem command!
		'redeem_title':             '프리미엄 키 사용'
		'redeem_desc':              '`💰` | **플랜:** `{0}`\n`📅` | **사용기한:** {1}'
		'redeem_already':           '`⚠️` | 이미 프리미엄 사용자입니다!'
		'redeem_invalid':           '`⚠️` | 유효하지 않은 프리미엄 코드입니다. 유효한 코드를 사용해주세요!'
		'redeem_invalid_mode':      '`⚠️` | 유효하지 않은 프리미엄 사용 유형입니다. `guild` 또는 `user` 만 사용하세요.'
		'redeem_already_guild':     '`⚠️` | 이 길드는 이미 **프리미엄**입니다!'
		// INFO: Remove command!
		'remove_desc':              '`✅` | 성공적으로 다음 유저의 프리미엄을 제거했어요! {0}'
		'remove_already':           '`⚠️` | 이미 {0} 의 프리미엄이 제거되었어요!'
		'remove_no_params':         '`⚠️` | 사용자를 언급하거나 사용자 ID를 제공해주세요!'
		'remove_404':               '`⚠️` | {0} 님은 프리미엄 사용자가 아니에요!'
		// INFO: Guild remove command!
		'guild_remove_desc':        '`✅` | 성공적으로 {0} 길드의 프리미엄을 제거했어요!'
		'guild_remove_already':     '`⚠️` | Guild {0} 의 프리미엄이 이미 제거되었어요!'
		'guild_remove_no_params':   '`⚠️` | **Guild ID**를 제공해주세요!'
		'guild_remove_404':         '`⚠️` | {0} 는 **프리미엄 길드**가 아니에요!'
		// INFO: Guild list command
		'guild_list_title':         '💫 프리미엄 길드 목록'
		'guild_list_notnumber':     '`⚠️` | 유효한 페이지 번호를 제공해주세요!'
		'guild_list_page_notfound': '`⚠️` | 총 **{0} 페이지**만 있어요!'
		// INFO: User list command
		'list_title':               '💫 프리미엄 사용자 목록'
		'list_notnumber':           '`⚠️` | 유효한 페이지 번호를 제공해주세요!'
		'list_page_notfound':       '`⚠️` | 총 **{0} 페이지**만 있어요!'
	}
}
