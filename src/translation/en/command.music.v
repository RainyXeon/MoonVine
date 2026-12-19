module en

import mv_i18n

fn get_command_music_translation() (string, mv_i18n.TranslationData) {
	return 'command.music', {
		// INFO: Autoplay command!
		'autoplay_on':            '`✅` | Autoplay is now **Enabled**!'
		'autoplay_off':           '`❌` | Autoplay is now **Disabled**!'
		'autoplay_already':       '`⚠️` | Autoplay is already **{0}**!'
		// INFO: ClearQueue command!
		'clearqueue_msg':         '`🗑️` | Queue has been **Cleared**!'
		// INFO: Forward command!
		'forward_msg':            '`⏩` | Forwarded to `{0}`'
		'forward_beyond':         '`⚠️` | Song is about to end. You can not Forward beyond it!'
		// INFO: Join command!
		'join_msg':               '`🔊` | Joined {0}'
		'join_voice':             '`⚠️` | You need to be in a voice channel to use this command!'
		'join_already':           '`⚠️` | I am already in {0}'
		// INFO: Stop command!
		'stop_msg':               '`⏹️` | Stopped the **Player**!'
		// INFO: Loop command!
		'loop_current':           '`🔁` | Looping current **Song**!'
		'loop_all':               '`🔁` | Looping **Queue**!'
		'unloop_all':             '`❌` | Loop is now **Disabled**!'
		'loop_invalid':           '`⚠️` | Invalid Loop mode. Please use {0}!'
		'loop_already':           '`⚠️` | Loop mode is already **{0}**!'
		// INFO: Lyrics command!
		'lyrics_title':           '📜 {0}'
		'lyrics_notfound':        '`⚠️` | Lyrics not found!'
		'lyrics_toolong':         '`⚠️` | Lyrics are too long to be displayed!'
		// INFO: Nowplaying command!
		'np_icon':                'https://cdn.discordapp.com/emojis/741605543046807626.gif'
		'np_title':               'Now Playing'
		'np_current_duration':    '`⏰` | Current Duration: `[{0} / {1}]`'
		// INFO: Pause command!
		'pause_msg':              '`⏸️` | Paused the **Player**!'
		// INFO: Play command!
		'play_track':             '`💾` | Queued **{0}** `{1}` • {2}'
		'play_playlist':          '`💾` | Queued **{0}** `{1}` • (**{2} Songs**) • {3}'
		'play_result':            '`💾` | Queued **{0}** `{1}` • {2}'
		'play_arg':               '`⚠️` | Please provide a valid song name or URL!'
		'play_match':             '`⚠️` | Song not found!'
		'play_emoji':             '`⚠️` | You can not play songs using emoji!'
		// INFO: File command!
		'file_notfound':          '`⚠️` | Please provide a valid File!'
		'play_invalid_file':      '`⚠️` | Invalid File type. Please use **mp3** or **ogg**!'
		'play_warning_file':      '`⚠️` | I could not detect the File type. Please use **mp3** or **ogg**!'
		// INFO: Previous command!
		'previous_msg':           '`⏮️` | Skipped to Previous **Song**!'
		'previous_notfound':      '`⚠️` | No Previous song was found!'
		// INFO: Queue command!
		'queue_author':           '💾 {0}'
		'queue_description':      '`📀` | Currently Playing:\n**{0}** `[{1}]` • {2}\n\n`💤` | Rest of Queue:**{3}**'
		'queue_footer':           'Page • {0}/{1} | Songs • {2} | Total Duration • {3}'
		'queue_notnumber':        '`⚠️` | Please provide a valid page number!'
		'queue_page_notfound':    '`⚠️` | There are only **{0} Pages**!'
		// INFO: Replay command!
		'replay_msg':             '`🔄` | Replayed the **Song**!'
		// INFO: Resume command!
		'resume_msg':             '`▶️` | Resumed the **Player**!'
		// INFO: Rewind command!
		'rewind_msg':             '`⏪` | Rewinded to `{0}`'
		'rewind_beyond':          '`⚠️` | Song just started. You can not Rewind beyond it!'
		// INFO: RemoveTrack command!
		'removetrack_desc':       '`🗑️` | Removed **{0}** `{1}` • {2}'
		'removetrack_already':    '`⚠️` | I can not Remove a song that is already playing!'
		'removetrack_notfound':   '`⚠️` | Song not found!'
		// INFO: Seek command!
		'seek_msg':               '`➿` | Seeked to `{0}`'
		'seek_beyond':            '`⚠️` | You can not Seek beyond the song duration!'
		'seek_invalid':           '`⚠️` | Invalid Seek duration. Please use a valid timestamp. Example: **1:30**!'
		// INFO: Shuffle command!
		'shuffle_msg':            '🔀 Shuffled the Queue'
		// INFO: Unshuffle command!
		'unshuffle_msg':          '🔀 Unshuffled the Queue'
		// INFO: Skip command!
		'skip_msg':               '`⏭️` | Skipped the **Song**!'
		'skip_notfound':          '`⚠️` | No song was found to Skip to!'
		// INFO: Volume command!
		'volume_msg':             '`🔊` | Volume has been set to **{0}%**'
		'volume_invalid':         '`⚠️` | Invalid Volume. Please use a number between **1** and **100**!'
		// INFO: RemoveTrack command!
		'insert_desc':            '`➕` | Inserted **{0}** `{1}` • {2}'
		'insert_already':         '`⚠️` | I can not insert a song that is already playing!'
		'insert_notfound':        '`⚠️` | Song not found!'
		// INFO: Radio command!
		'radio_list_author':      'List all radio avaliable in {0}'
		'radio_list_placeholder': 'Choose a provider / country to get radio id list'
		'radio_list_move':        '`✅` | Moved to **{0}**'
		'radio_accept':           '`✅` | Currently playing radio number **{0} [{1}]({2})**'
	}
}
