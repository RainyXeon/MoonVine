module utils

import libs.lunalink

// PresetName lists all available built-in Lavalink filter presets.
pub const filter_names = [
	'clear',
	'eightD',
	'soft',
	'speed',
	'karaoke',
	'nightcore',
	'pop',
	'vaporwave',
	'bass',
	'party',
	'earrape',
	'equalizer',
	'electronic',
	'radio',
	'tremolo',
	'treblebass',
	'vibrato',
	'china',
	'chimpunk',
	'darthvader',
	'daycore',
	'doubletime',
	'pitch',
	'rate',
	'slow',
]

// get_filter returns a pre-configured Filters struct by filter name (case-insensitive).
// Returns none if the preset name does not exist.
pub fn get_filter(name string) ?lunalink.Filters {
	match name.to_lower() {
		'clear' {
			return lunalink.Filters{}
		}
		'eightd', '8d' {
			return lunalink.Filters{
				rotation: lunalink.Rotation{
					rotation_hz: 0.2
				}
			}
		}
		'soft' {
			return lunalink.Filters{
				low_pass: lunalink.LowPass{
					smoothing: 20.0
				}
			}
		}
		'speed' {
			return lunalink.Filters{
				timescale: lunalink.Timescale{
					speed: 1.501
					pitch: 1.245
					rate:  1.921
				}
			}
		}
		'karaoke' {
			return lunalink.Filters{
				karaoke: lunalink.Karaoke{
					level:        1.0
					mono_level:   1.0
					filter_band:  220.0
					filter_width: 100.0
				}
			}
		}
		'nightcore' {
			return lunalink.Filters{
				timescale: lunalink.Timescale{
					speed: 1.05
					pitch: 1.125
					rate:  1.05
				}
			}
		}
		'pop' {
			return lunalink.Filters{
				equalizer: [
					lunalink.EqualizerBand{ band: 0, gain: -0.25 },
					lunalink.EqualizerBand{ band: 1, gain: 0.48 },
					lunalink.EqualizerBand{ band: 2, gain: 0.59 },
					lunalink.EqualizerBand{ band: 3, gain: 0.72 },
					lunalink.EqualizerBand{ band: 4, gain: 0.56 },
					lunalink.EqualizerBand{ band: 6, gain: -0.24 },
					lunalink.EqualizerBand{ band: 8, gain: -0.16 },
				]
			}
		}
		'vaporwave' {
			return lunalink.Filters{
				equalizer: [
					lunalink.EqualizerBand{ band: 1, gain: 0.3 },
					lunalink.EqualizerBand{ band: 0, gain: 0.3 },
				]
				timescale: lunalink.Timescale{
					pitch: 0.5
				}
				tremolo:   lunalink.Tremolo{
					depth:     0.3
					frequency: 14.0
				}
			}
		}
		'bass' {
			return lunalink.Filters{
				equalizer: [
					lunalink.EqualizerBand{ band: 0, gain: 0.1 },
					lunalink.EqualizerBand{ band: 1, gain: 0.1 },
					lunalink.EqualizerBand{ band: 2, gain: 0.05 },
					lunalink.EqualizerBand{ band: 3, gain: 0.05 },
					lunalink.EqualizerBand{ band: 4, gain: -0.05 },
					lunalink.EqualizerBand{ band: 5, gain: -0.05 },
					lunalink.EqualizerBand{ band: 6, gain: 0.0 },
					lunalink.EqualizerBand{ band: 7, gain: -0.05 },
					lunalink.EqualizerBand{ band: 8, gain: -0.05 },
					lunalink.EqualizerBand{ band: 9, gain: 0.0 },
					lunalink.EqualizerBand{ band: 10, gain: 0.05 },
					lunalink.EqualizerBand{ band: 11, gain: 0.05 },
					lunalink.EqualizerBand{ band: 12, gain: 0.1 },
					lunalink.EqualizerBand{ band: 13, gain: 0.1 },
				]
			}
		}
		'party' {
			return lunalink.Filters{
				equalizer: [
					lunalink.EqualizerBand{ band: 0, gain: -1.16 },
					lunalink.EqualizerBand{ band: 1, gain: 0.28 },
					lunalink.EqualizerBand{ band: 2, gain: 0.42 },
					lunalink.EqualizerBand{ band: 3, gain: 0.5 },
					lunalink.EqualizerBand{ band: 4, gain: 0.36 },
					lunalink.EqualizerBand{ band: 5, gain: 0.0 },
					lunalink.EqualizerBand{ band: 6, gain: -0.3 },
					lunalink.EqualizerBand{ band: 7, gain: -0.21 },
					lunalink.EqualizerBand{ band: 8, gain: -0.21 },
				]
			}
		}
		'earrape' {
			return lunalink.Filters{
				equalizer: [
					lunalink.EqualizerBand{ band: 0, gain: 0.25 },
					lunalink.EqualizerBand{ band: 1, gain: 0.5 },
					lunalink.EqualizerBand{ band: 2, gain: -0.5 },
					lunalink.EqualizerBand{ band: 3, gain: -0.25 },
					lunalink.EqualizerBand{ band: 4, gain: 0.0 },
					lunalink.EqualizerBand{ band: 6, gain: -0.025 },
					lunalink.EqualizerBand{ band: 7, gain: -0.0175 },
					lunalink.EqualizerBand{ band: 8, gain: 0.0 },
					lunalink.EqualizerBand{ band: 9, gain: 0.0 },
					lunalink.EqualizerBand{ band: 10, gain: 0.0125 },
					lunalink.EqualizerBand{ band: 11, gain: 0.025 },
					lunalink.EqualizerBand{ band: 12, gain: 0.375 },
					lunalink.EqualizerBand{ band: 13, gain: 0.125 },
					lunalink.EqualizerBand{ band: 14, gain: 0.125 },
				]
			}
		}
		'equalizer', 'electronic' {
			return lunalink.Filters{
				equalizer: [
					lunalink.EqualizerBand{ band: 0, gain: 0.375 },
					lunalink.EqualizerBand{ band: 1, gain: 0.35 },
					lunalink.EqualizerBand{ band: 2, gain: 0.125 },
					lunalink.EqualizerBand{ band: 5, gain: -0.125 },
					lunalink.EqualizerBand{ band: 6, gain: -0.125 },
					lunalink.EqualizerBand{ band: 8, gain: 0.25 },
					lunalink.EqualizerBand{ band: 9, gain: 0.125 },
					lunalink.EqualizerBand{ band: 10, gain: 0.15 },
					lunalink.EqualizerBand{ band: 11, gain: 0.2 },
					lunalink.EqualizerBand{ band: 12, gain: 0.25 },
					lunalink.EqualizerBand{ band: 13, gain: 0.35 },
					lunalink.EqualizerBand{ band: 14, gain: 0.4 },
				]
			}
		}
		'radio' {
			return lunalink.Filters{
				equalizer: [
					lunalink.EqualizerBand{ band: 0, gain: -0.25 },
					lunalink.EqualizerBand{ band: 1, gain: 0.48 },
					lunalink.EqualizerBand{ band: 2, gain: 0.59 },
					lunalink.EqualizerBand{ band: 3, gain: 0.72 },
					lunalink.EqualizerBand{ band: 4, gain: 0.56 },
					lunalink.EqualizerBand{ band: 6, gain: -0.24 },
					lunalink.EqualizerBand{ band: 8, gain: -0.16 },
				]
			}
		}
		'tremolo' {
			return lunalink.Filters{
				tremolo: lunalink.Tremolo{
					depth:     0.3
					frequency: 14.0
				}
			}
		}
		'treblebass' {
			return lunalink.Filters{
				equalizer: [
					lunalink.EqualizerBand{ band: 0, gain: 0.6 },
					lunalink.EqualizerBand{ band: 1, gain: 0.67 },
					lunalink.EqualizerBand{ band: 2, gain: 0.67 },
					lunalink.EqualizerBand{ band: 3, gain: 0.0 },
					lunalink.EqualizerBand{ band: 4, gain: -0.5 },
					lunalink.EqualizerBand{ band: 5, gain: 0.15 },
					lunalink.EqualizerBand{ band: 6, gain: -0.45 },
					lunalink.EqualizerBand{ band: 7, gain: 0.23 },
					lunalink.EqualizerBand{ band: 8, gain: 0.35 },
					lunalink.EqualizerBand{ band: 9, gain: 0.45 },
					lunalink.EqualizerBand{ band: 10, gain: 0.55 },
					lunalink.EqualizerBand{ band: 11, gain: 0.6 },
					lunalink.EqualizerBand{ band: 12, gain: 0.55 },
				]
			}
		}
		'vibrato' {
			return lunalink.Filters{
				vibrato: lunalink.Vibrato{
					depth:     0.3
					frequency: 14.0
				}
			}
		}
		'china' {
			return lunalink.Filters{
				timescale: lunalink.Timescale{
					speed: 0.75
					pitch: 1.25
					rate:  1.25
				}
			}
		}
		'chimpunk', 'chipmunk' {
			return lunalink.Filters{
				timescale: lunalink.Timescale{
					speed: 1.05
					pitch: 1.35
					rate:  1.25
				}
			}
		}
		'darthvader' {
			return lunalink.Filters{
				timescale: lunalink.Timescale{
					speed: 0.975
					pitch: 0.5
					rate:  0.8
				}
			}
		}
		'daycore' {
			return lunalink.Filters{
				equalizer: [
					lunalink.EqualizerBand{ band: 0, gain: 0.0 },
					lunalink.EqualizerBand{ band: 1, gain: 0.0 },
					lunalink.EqualizerBand{ band: 2, gain: 0.0 },
					lunalink.EqualizerBand{ band: 3, gain: 0.0 },
					lunalink.EqualizerBand{ band: 4, gain: 0.0 },
					lunalink.EqualizerBand{ band: 5, gain: 0.0 },
					lunalink.EqualizerBand{ band: 6, gain: 0.0 },
					lunalink.EqualizerBand{ band: 7, gain: 0.0 },
					lunalink.EqualizerBand{ band: 8, gain: -0.25 },
					lunalink.EqualizerBand{ band: 9, gain: -0.25 },
					lunalink.EqualizerBand{ band: 10, gain: -0.25 },
					lunalink.EqualizerBand{ band: 11, gain: -0.25 },
					lunalink.EqualizerBand{ band: 12, gain: -0.25 },
					lunalink.EqualizerBand{ band: 13, gain: -0.25 },
				]
				timescale: lunalink.Timescale{
					pitch: 0.63
					rate:  1.05
				}
			}
		}
		'doubletime' {
			return lunalink.Filters{
				timescale: lunalink.Timescale{
					speed: 1.165
				}
			}
		}
		'pitch' {
			return lunalink.Filters{
				timescale: lunalink.Timescale{
					pitch: 3.0
				}
			}
		}
		'rate' {
			return lunalink.Filters{
				timescale: lunalink.Timescale{
					rate: 2.0
				}
			}
		}
		'slow' {
			return lunalink.Filters{
				timescale: lunalink.Timescale{
					speed: 0.5
					pitch: 1.0
					rate:  0.8
				}
			}
		}
		else {
			return none
		}
	}
}
