module en

import mv_i18n

fn get_button_music_translation() (string, mv_i18n.TranslationData) {
	return 'button.music', {
		'queue_author':      '💾 {0}'
		'queue_description': '`📀` | Currently Playing:\n**{0}** `[{1}]` • {2}\n\n`💤` | Rest of Queue:**{3}**'
		'queue_footer':      'Page • {0}/{1} | Songs • {2} | Total Duration • {3}'
		// INFO: Pause
		'pause_msg':         '`⏸️` | Paused the **Player**!'
		'resume_msg':        '`▶️` | Resumed the **Player**!'
		// INFO: Skip
		'skip_msg':          '`⏭️` | Skipped the **Song**!'
		'skip_notfound':     '`⚠️` | No song was found to Skip to!'
		// INFO: Stop
		'stop_msg':          '`⏹️` | Stopped the **Player**!'
		// INFO: Volume
		'volup_msg':         '`🔊` | Changed Volume to **{0}%**'
		'voldown_msg':       '`🔉` | Changed Volume to **{0}%**'
		'volume_invalid':    '`⚠️` | Invalid Volume. Please use a number between **1** and **100**!'
		'volume_max':        '`⚠️` | Player is already at max volume!'
		'volume_min':        '`⚠️` | Player is already at min volume!'
		// INFO: Clear
		'clear_msg':         '`🗑️` | Queue has been **Cleared**!'
		// INFO: Loop
		'loop_current':      '`🔁` | Looping current **Song**!'
		'loop_all':          '`🔁` | Looping **Queue**!'
		'unloop_all':        '`❌` | Loop is now **Disabled**!'
		'loop_invalid':      '`⚠️` | Invalid Loop mode. Please use {0}!'
		'loop_already':      '`⚠️` | Loop mode is already **{0}**!'
		// INFO: Previous
		'previous_msg':      '`⏮️` | Skipped to Previous **Song**!'
		'previous_notfound': '`⚠️` | No Previous song was found!'
		// INFO: Shuffle
		'shuffle_msg':       '🔀 Shuffled the Queue'
		// INFO: All filter command!
		'filter_on':         '`✅` | {0} filter is now **enable**!'
		'filter_already':    '`⚠️` | {0} filter is already **enabled**!'
		// INFO: Reset command!
		'reset_on':          '`❌` | Filter has been **Reset**!'
		'reset_already':     '`⚠️` | Filter has already been **Reset**!'
	}
}
