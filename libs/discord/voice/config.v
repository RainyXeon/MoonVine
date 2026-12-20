module voice

// VoiceConfig holds Discord voice gateway credentials and initial session state.
pub struct VoiceConfig {
pub mut:
	guild_id         string
	channel_id       string
	user_id          string
	session_id       string
	token            string
	endpoint         string
	initial_user_ids []string
}

// ready reports whether all fields required to open a voice connection are populated.
pub fn (cfg VoiceConfig) ready() bool {
	return cfg.channel_id != '' && cfg.session_id != '' && cfg.token != '' && cfg.endpoint != ''
}
