module main

import net
import net.openssl
import net.urllib

pub struct HttpStreamReader {
pub mut:
	host    string
	port    int
	path    string
	is_tls  bool
	tcp     ?net.TcpConn
	tls     ?&openssl.SSLConn
	buf     []u8
	buf_pos int
	buf_end int
	eof     bool
	closed  bool
}

pub fn new_http_stream_reader(raw_url string) !&HttpStreamReader {
	u := urllib.parse(raw_url)!
	is_tls := u.scheme == 'https'
	host := u.hostname()
	mut port := u.port().int()
	if port == 0 {
		port = if is_tls { 443 } else { 80 }
	}
	mut path := u.escaped_path()
	if path == '' {
		path = '/'
	}
	if u.raw_query != '' {
		path = '${path}?${u.raw_query}'
	}
	return &HttpStreamReader{
		host:   host
		port:   port
		path:   path
		is_tls: is_tls
		buf:    []u8{len: 65536}
	}
}

pub fn (mut r HttpStreamReader) open(range_start i64) ! {
	mut tcp := net.dial_tcp('${r.host}:${r.port}')!
	r.tcp = tcp

	mut req := 'GET ${r.path} HTTP/1.1\r\nHost: ${r.host}\r\nConnection: close\r\n'
	if range_start > 0 {
		req += 'Range: bytes=${range_start}-\r\n'
	}
	req += '\r\n'

	if r.is_tls {
		mut ssl := openssl.new_ssl_conn(openssl.SSLConnectConfig{
			verify: ''
		})!
		ssl.connect(mut tcp, r.host)!
		r.tls = ssl
		_ = ssl.write(req.bytes())!
	} else {
		_ = tcp.write(req.bytes())!
	}

	r.skip_http_headers()!
}

fn (mut r HttpStreamReader) raw_read(mut dst []u8) !int {
	if r.closed {
		return 0
	}
	if r.is_tls {
		if mut ssl := r.tls {
			return ssl.read(mut dst)
		}
		return error('TLS connection not initialized')
	}
	if mut tcp := r.tcp {
		return tcp.read(mut dst)
	}
	return error('TCP connection not initialized')
}

fn (mut r HttpStreamReader) skip_http_headers() ! {
	mut header_buf := []u8{}
	mut tmp := []u8{len: 1024}
	for {
		n := r.raw_read(mut tmp) or {
			if header_buf.len == 0 {
				return err
			}
			break
		}
		if n <= 0 {
			break
		}
		header_buf << tmp[..n]
		raw := header_buf.bytestr()
		if idx := raw.index('\r\n\r\n') {
			body_start := idx + 4
			rem := header_buf[body_start..]
			if rem.len > 0 {
				copy_len := if rem.len < r.buf.len { rem.len } else { r.buf.len }
				for i in 0 .. copy_len {
					r.buf[i] = rem[i]
				}
				r.buf_pos = 0
				r.buf_end = copy_len
			}
			return
		}
	}
	return error('incomplete HTTP response headers')
}

// read_some pulls up to dst.len body bytes; returns 0 on EOF.
pub fn (mut r HttpStreamReader) read_some(mut dst []u8) !int {
	if r.closed || dst.len == 0 {
		return 0
	}
	if r.buf_pos < r.buf_end {
		avail := r.buf_end - r.buf_pos
		n := if dst.len < avail { dst.len } else { avail }
		for i in 0 .. n {
			dst[i] = r.buf[r.buf_pos + i]
		}
		r.buf_pos += n
		return n
	}
	if r.eof {
		return 0
	}
	n := r.raw_read(mut dst) or {
		r.eof = true
		return 0
	}
	if n <= 0 {
		r.eof = true
		return 0
	}
	return n
}

pub fn (mut r HttpStreamReader) close() {
	r.closed = true
	if mut ssl := r.tls {
		ssl.shutdown() or {}
		ssl.close() or {}
		r.tls = none
	}
	if mut tcp := r.tcp {
		tcp.close() or {}
		r.tcp = none
	}
}
