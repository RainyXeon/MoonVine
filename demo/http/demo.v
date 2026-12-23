module main

import os
import time

fn format_hex_and_ascii(data []u8, max_bytes int) (string, string) {
	n := if data.len < max_bytes { data.len } else { max_bytes }
	mut hex_parts := []string{cap: n}
	mut ascii := []u8{cap: n}
	for i in 0 .. n {
		b := data[i]
		hex_parts << '${b:02x}'
		ascii << if b >= 0x20 && b <= 0x7e { b } else { `.` }
	}
	return hex_parts.join(' '), ascii.bytestr()
}

fn main() {
	url := if os.args.len > 1 {
		os.args[1]
	} else {
		'https://example.com/audio.bin'
	}

	mut reader := new_http_stream_reader(url) or {
		eprintln('failed to parse url: ${err}')
		return
	}
	defer { reader.close() }

	reader.open(0) or {
		eprintln('failed to open stream: ${err}')
		return
	}

	mut pull_buf := []u8{len: 4096}
	mut tick := i64(0)
	mut total_bytes := i64(0)

	for {
		n := reader.read_some(mut pull_buf) or {
			eprintln('tick=${tick} read error: ${err}')
			break
		}
		if n == 0 {
			println('EOF after tick=${tick} total_bytes=${total_bytes}')
			break
		}

		tick++
		total_bytes += n
		chunk := pull_buf[..n]
		hex_50, ascii_50 := format_hex_and_ascii(chunk, 50)
		preview_len := if n < 50 { n } else { 50 }

		println('tick=${tick} len=${n} total=${total_bytes} first_${preview_len}_hex=[${hex_50}] ascii="${ascii_50}"')

		time.sleep(20 * time.millisecond)
	}
}
