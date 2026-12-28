module lunalink

// default_client_name is sent in the Client-Name header when NodeConfig.client_name is empty.
pub const default_client_name = 'lunalink/0.0.1'

// default_reconnect_delay_ms is the default delay between WebSocket reconnection attempts.
pub const default_reconnect_delay_ms = 5000

// default_max_reconnect_attempts is the default cap on consecutive reconnect attempts (0 = unlimited).
pub const default_max_reconnect_attempts = 10

// NodeConfig defines connection settings for a single Lavalink v4 node.
pub struct NodeConfig {
pub:
	name                   string = 'main'
	host                   string = '127.0.0.1'
	port                   int    = 2333
	password               string = 'youshallnotpass'
	secure                 bool
	client_name            string = default_client_name
	reconnect_delay_ms     int    = default_reconnect_delay_ms
	max_reconnect_attempts int    = default_max_reconnect_attempts
	resume_session_id      string
}

// rest_url returns the HTTP(S) base URL for this Lavalink node.
pub fn (c NodeConfig) rest_url() string {
	scheme := if c.secure { 'https' } else { 'http' }
	return '${scheme}://${c.host}:${c.port}'
}

// ws_url returns the WebSocket URL for this Lavalink v4 node.
pub fn (c NodeConfig) ws_url() string {
	scheme := if c.secure { 'wss' } else { 'ws' }
	return '${scheme}://${c.host}:${c.port}/v4/websocket'
}

// effective_client_name returns client_name or default_client_name when blank.
pub fn (c NodeConfig) effective_client_name() string {
	return if c.client_name != '' { c.client_name } else { default_client_name }
}

// TrackInfo describes metadata for a Lavalink v4 audio track.
pub struct TrackInfo {
pub:
	identifier  string
	is_seekable bool @[json: 'isSeekable']
	author      string
	length      i64
	is_stream   bool @[json: 'isStream']
	position    i64
	title       string
	uri         ?string
	artwork_url ?string @[json: 'artworkUrl']
	isrc        ?string
	source_name string @[json: 'sourceName']
}

// Track represents a Lavalink v4 encoded track and its decoded metadata.
pub struct Track {
pub:
	encoded string
	info    TrackInfo
}

// PlaylistInfo describes metadata for a loaded playlist.
pub struct PlaylistInfo {
pub:
	name           string
	selected_track int @[json: 'selectedTrack']
}

// LoadException describes an error returned when loading tracks fails.
pub struct LoadException {
pub:
	message  ?string
	severity string
	cause    string
}

// LoadType classifies the payload returned by GET /v4/loadtracks.
pub enum LoadType {
	track
	playlist
	search
	empty
	error
}

// LoadResult holds the parsed response from GET /v4/loadtracks.
pub struct LoadResult {
pub:
	load_type     LoadType
	tracks        []Track
	playlist_info ?PlaylistInfo
	exception     ?LoadException
}

// first_track returns the first track in tracks, or none when empty.
pub fn (r LoadResult) first_track() ?Track {
	if r.tracks.len == 0 {
		return none
	}
	return r.tracks[0]
}

// VoiceState holds the Discord voice credentials required by Lavalink v4.
pub struct VoiceState {
pub mut:
	token      string
	endpoint   string
	session_id string  @[json: 'sessionId']
	channel_id ?string @[json: 'channelId']
}

// ready reports whether token, endpoint, and session_id are all populated.
pub fn (v VoiceState) ready() bool {
	return v.token != '' && v.endpoint != '' && v.session_id != ''
}

// PlayerState reports real-time playback progress and voice connectivity.
pub struct PlayerState {
pub:
	time      i64
	position  i64
	connected bool
	ping      int
}

// EqualizerBand defines gain (-0.25 to 1.0) for one of Lavalink's 15 EQ bands (0-14).
pub struct EqualizerBand {
pub mut:
	band int
	gain f64
}

// Karaoke configures Lavalink's karaoke vocal-reduction filter.
pub struct Karaoke {
pub mut:
	level        ?f64
	mono_level   ?f64 @[json: 'monoLevel']
	filter_band  ?f64 @[json: 'filterBand']
	filter_width ?f64 @[json: 'filterWidth']
}

// Timescale configures playback speed, pitch, and rate multipliers.
pub struct Timescale {
pub mut:
	speed ?f64
	pitch ?f64
	rate  ?f64
}

// Tremolo configures rhythmic volume oscillation.
pub struct Tremolo {
pub mut:
	frequency ?f64
	depth     ?f64
}

// Vibrato configures rhythmic pitch oscillation.
pub struct Vibrato {
pub mut:
	frequency ?f64
	depth     ?f64
}

// Rotation configures 8D audio panning rotation speed in Hz.
pub struct Rotation {
pub mut:
	rotation_hz ?f64 @[json: 'rotationHz']
}

// Distortion configures audio distortion parameters.
pub struct Distortion {
pub mut:
	sin_offset ?f64 @[json: 'sinOffset']
	sin_scale  ?f64 @[json: 'sinScale']
	cos_offset ?f64 @[json: 'cosOffset']
	cos_scale  ?f64 @[json: 'cosScale']
	tan_offset ?f64 @[json: 'tanOffset']
	tan_scale  ?f64 @[json: 'tanScale']
	offset     ?f64
	scale      ?f64
}

// ChannelMix mixes left and right stereo audio channels.
pub struct ChannelMix {
pub mut:
	left_to_left   ?f64 @[json: 'leftToLeft']
	left_to_right  ?f64 @[json: 'leftToRight']
	right_to_left  ?f64 @[json: 'rightToLeft']
	right_to_right ?f64 @[json: 'rightToRight']
}

// LowPass configures a low-pass smoothing filter.
pub struct LowPass {
pub mut:
	smoothing ?f64
}

// Filters holds Lavalink v4 audio filters applied to a player.
pub struct Filters {
pub mut:
	volume      ?f64
	equalizer   ?[]EqualizerBand
	karaoke     ?Karaoke
	timescale   ?Timescale
	tremolo     ?Tremolo
	vibrato     ?Vibrato
	rotation    ?Rotation
	distortion  ?Distortion
	channel_mix ?ChannelMix @[json: 'channelMix']
	low_pass    ?LowPass    @[json: 'lowPass']
}

// Player represents the current state of a guild player returned by Lavalink v4.
pub struct Player {
pub:
	guild_id string @[json: 'guildId']
	track    ?Track
	volume   int
	paused   bool
	state    PlayerState
	voice    VoiceState
	filters  Filters
}

// UpdateTrackParams specifies the track update payload for update_player.
// When stop is true, encoded is serialized as JSON null to stop playback.
pub struct UpdateTrackParams {
pub mut:
	encoded    ?string
	identifier ?string
	stop       bool
}

// UpdatePlayerParams configures a PATCH /v4/sessions/{sessionId}/players/{guildId} request.
pub struct UpdatePlayerParams {
pub mut:
	track      ?UpdateTrackParams
	position   ?i64
	end_time   ?i64
	volume     ?int
	paused     ?bool
	filters    ?Filters
	voice      ?VoiceState
	no_replace bool
}

// PlayOptions configures optional parameters when starting track playback.
@[params]
pub struct PlayOptions {
pub:
	position   ?i64
	end_time   ?i64
	volume     ?int
	paused     ?bool
	no_replace bool
}

// Session represents a Lavalink v4 WebSocket session configuration.
pub struct Session {
pub:
	resuming bool
	timeout  int
}

// UpdateSessionParams configures session resuming via PATCH /v4/sessions/{sessionId}/session.
pub struct UpdateSessionParams {
pub mut:
	resuming ?bool
	timeout  ?int
}

// MemoryStats reports JVM memory usage metrics from Lavalink.
pub struct MemoryStats {
pub:
	free       i64
	used       i64
	allocated  i64
	reservable i64
}

// CpuStats reports host and process CPU load metrics from Lavalink.
pub struct CpuStats {
pub:
	cores         int
	system_load   f64 @[json: 'systemLoad']
	lavalink_load f64 @[json: 'lavalinkLoad']
}

// FrameStats reports audio frame delivery statistics per minute.
pub struct FrameStats {
pub:
	sent    int
	nulled  int
	deficit int
}

// StatsEvent represents periodic node telemetry received over WebSocket or GET /v4/stats.
pub struct StatsEvent {
pub:
	players         int
	playing_players int @[json: 'playingPlayers']
	uptime          i64
	memory          MemoryStats
	cpu             CpuStats
	frame_stats     ?FrameStats @[json: 'frameStats']
}

// VersionInfo holds semantic version components from GET /v4/info.
pub struct VersionInfo {
pub:
	semver      string
	major       int
	minor       int
	patch       int
	pre_release ?string @[json: 'preRelease']
	build       ?string
}

// GitInfo holds build commit metadata from GET /v4/info.
pub struct GitInfo {
pub:
	branch      string
	commit      string
	commit_time i64 @[json: 'commitTime']
}

// PluginInfo describes an installed Lavalink server plugin.
pub struct PluginInfo {
pub:
	name    string
	version string
}

// Info represents server version, runtime, and source metadata from GET /v4/info.
pub struct Info {
pub:
	version         VersionInfo
	build_time      i64 @[json: 'buildTime']
	git             GitInfo
	jvm             string
	lavaplayer      string
	source_managers []string @[json: 'sourceManagers']
	filters         []string
	plugins         []PluginInfo
}

// ReadyEvent is emitted when Lavalink finishes initializing the WebSocket session.
pub struct ReadyEvent {
pub:
	resumed    bool
	session_id string @[json: 'sessionId']
}

// PlayerUpdateEvent is emitted periodically with updated playback position and voice state.
pub struct PlayerUpdateEvent {
pub:
	guild_id string @[json: 'guildId']
	state    PlayerState
}

// TrackEndReason enumerates why a track stopped playing in Lavalink v4.
pub enum TrackEndReason {
	finished
	load_failed
	stopped
	replaced
	cleanup
	unknown
}

// may_start_next reports whether a queue should advance after this end reason.
pub fn (r TrackEndReason) may_start_next() bool {
	return r in [.finished, .load_failed]
}

// parse_track_end_reason converts Lavalink's wire string into a TrackEndReason value.
pub fn parse_track_end_reason(raw string) TrackEndReason {
	return match raw {
		'finished' { .finished }
		'loadFailed' { .load_failed }
		'stopped' { .stopped }
		'replaced' { .replaced }
		'cleanup' { .cleanup }
		else { .unknown }
	}
}

// Exception describes an error thrown while playing a track.
pub struct Exception {
pub:
	message  ?string
	severity string
	cause    string
}

// TrackStartEvent is emitted when a track begins playing on a guild player.
pub struct TrackStartEvent {
pub:
	guild_id string @[json: 'guildId']
	track    Track
}

// TrackEndEvent is emitted when a track finishes, fails, is replaced, or is stopped.
pub struct TrackEndEvent {
pub:
	guild_id   string @[json: 'guildId']
	track      Track
	reason     TrackEndReason
	raw_reason string
}

// TrackExceptionEvent is emitted when Lavalink encounters an error playing a track.
pub struct TrackExceptionEvent {
pub:
	guild_id  string @[json: 'guildId']
	track     Track
	exception Exception
}

// TrackStuckEvent is emitted when no audio frames have been sent for the configured threshold.
pub struct TrackStuckEvent {
pub:
	guild_id     string @[json: 'guildId']
	track        Track
	threshold_ms i64 @[json: 'thresholdMs']
}

// WebSocketClosedEvent is emitted when Discord closes the voice WebSocket connection.
pub struct WebSocketClosedEvent {
pub:
	guild_id  string @[json: 'guildId']
	code      int
	reason    string
	by_remote bool @[json: 'byRemote']
}

// DisconnectEvent is emitted when the Lavalink WebSocket connection closes.
pub struct DisconnectEvent {
pub:
	code   int
	reason string
}

// ClosedEvent is emitted when a node stops reconnecting after exhausting all reconnect attempts.
pub struct ClosedEvent {
pub:
	reason   string
	attempts int
}

// ErrorEvent is emitted on WebSocket, decoding, or reconnect errors.
pub struct ErrorEvent {
pub:
	message string
}
