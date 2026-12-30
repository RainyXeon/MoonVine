module utils

import libs.lunalink

pub fn convert_time(duration u64) string {
	seconds := (duration / 1000) % 60
	minutes := (duration / (1000 * 60)) % 60
	hours := (duration / (1000 * 60 * 60)) % 24

	if duration < 3_600_000 {
		return '${minutes:02}:${seconds:02}'
	}
	return '${hours:02}:${minutes:02}:${seconds:02}'
}

pub fn format_duration(duration ?u64) string {
	d := duration or { return '00:00' }
	if d > 3_600_000_000 {
		return 'Live'
	}
	return convert_time(d)
}

pub fn total_duration(track_list []lunalink.Track) u64 {
	mut total := i64(0)
	for track in track_list {
		if track.info.length <= 3_600_000_000 {
			total += track.info.length
		}
	}
	return total
}
