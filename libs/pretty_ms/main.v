module pretty_ms

import math
import math.big
import strconv

pub type Input = big.Integer | f64 | i64 | int

@[params]
pub struct Options {
pub mut:
	seconds_decimal_digits         ?int
	milliseconds_decimal_digits    ?int
	keep_decimals_on_whole_seconds bool
	compact                        bool
	unit_count                     ?int
	verbose                        bool
	separate_milliseconds          bool
	format_sub_milliseconds        bool
	colon_notation                 bool
	hide_year                      bool
	hide_year_and_days             bool
	hide_seconds                   bool
	sub_seconds_as_decimals        bool
}

struct ExactFraction {
	value big.Integer
	scale big.Integer
}

const one_second_in_ms = big.integer_from_i64(1000)
const one_minute_in_ms = big.integer_from_i64(60_000)
const one_hour_in_ms = big.integer_from_i64(3_600_000)
const one_day_in_ms = big.integer_from_i64(86_400_000)
const big_zero = big.integer_from_int(0)
const big_one = big.integer_from_int(1)
const big_two = big.integer_from_int(2)
const big_ten = big.integer_from_int(10)
const big_24 = big.integer_from_int(24)
const big_365 = big.integer_from_int(365)
const big_1000 = big.integer_from_int(1000)
const big_1_000_000 = big.integer_from_int(1_000_000)
const max_decimal_digits = 100

fn is_zero(val big.Integer) bool {
	return val == big_zero
}

fn pluralize(word string, is_one bool) string {
	return if is_one { word } else { '${word}s' }
}

fn clamp_decimal_digits(val ?int, default_val int) int {
	if v := val {
		return math.min(math.max(v, 0), max_decimal_digits)
	}
	return default_val
}

fn pow10(exp int) big.Integer {
	if exp <= 0 {
		return big_one
	}
	return big_ten.pow(u32(exp))
}

fn pow10_u64(exp int) u64 {
	mut r := u64(1)
	for _ in 0 .. exp {
		r *= u64(10)
	}
	return r
}

fn to_exact_milliseconds(ms Input) !ExactFraction {
	match ms {
		int {
			return ExactFraction{
				value: big.integer_from_int(ms)
				scale: big_one
			}
		}
		i64 {
			return ExactFraction{
				value: big.integer_from_i64(ms)
				scale: big_one
			}
		}
		big.Integer {
			return ExactFraction{
				value: ms
				scale: big_one
			}
		}
		f64 {
			if math.is_nan(ms) || math.is_inf(ms, 0) {
				return error('Expected a finite number or big.Integer')
			}
			// Check if f64 holds an exact integer value
			if math.trunc(ms) == ms {
				int_str := strconv.f64_to_str_lnd1(ms, 0)
				defer {
					unsafe { int_str.free() }
				}
				return ExactFraction{
					value: big.integer_from_string(int_str)!
					scale: big_one
				}
			}

			// Emulate JS `milliseconds.toPrecision(15)`
			prec_str := format_precision_15(ms)
			mut parts := prec_str.split('e')
			significand := parts[0]
			exponent := if parts.len > 1 { parts[1].int() } else { 0 }

			mut sig_parts := significand.split('.')
			whole := sig_parts[0]
			fraction := if sig_parts.len > 1 { sig_parts[1] } else { '' }

			joined_digits := whole + fraction
			digits := big.integer_from_string(joined_digits)!
			decimals := fraction.len - exponent
			unsafe {
				prec_str.free()
				parts.free()
				sig_parts.free()
				joined_digits.free()
			}

			if decimals < 0 {
				return ExactFraction{
					value: digits * pow10(-decimals)
					scale: big_one
				}
			}
			return ExactFraction{
				value: digits
				scale: pow10(decimals)
			}
		}
	}
}

// Formats a non-negative float to 15 significant digits matching JS `Number.prototype.toPrecision(15)`
fn format_precision_15(x f64) string {
	if x == 0.0 {
		return '0'
	}
	// Scientific notation with 14 digits after the decimal point (15 significant digits total)
	sci := '${x:.14e}'
	mut parts := sci.split('e')
	exp := if parts.len > 1 { parts[1].int() } else { 0 }
	defer {
		unsafe {
			sci.free()
			parts.free()
		}
	}

	// JS `toPrecision(15)` uses fixed notation when -6 <= exponent < 15, otherwise exponential
	if exp >= -6 && exp < 15 {
		dec_places := math.max(0, 14 - exp)
		fixed := strconv.f64_to_str_lnd1(x, dec_places)
		if fixed.contains('.') {
			t1 := fixed.trim_right('0')
			t2 := t1.trim_right('.')
			unsafe {
				fixed.free()
				t1.free()
			}
			return t2
		}
		return fixed
	}

	// Trim trailing zeros from the significand in exponential form
	has_dot := parts[0].contains('.')
	sig := if has_dot {
		t1 := parts[0].trim_right('0')
		t2 := t1.trim_right('.')
		unsafe { t1.free() }
		t2
	} else {
		parts[0]
	}
	if parts.len > 1 {
		res := '${sig}e${parts[1]}'
		if has_dot {
			unsafe { sig.free() }
		}
		return res
	}
	return if has_dot { sig } else { sig.clone() }
}

fn format_steps_str(s string, digits int) string {
	if digits == 0 {
		return s
	}
	needs_pad := s.len < digits + 1
	padded := if needs_pad {
		zeros := '0'.repeat(digits + 1 - s.len)
		combined := zeros + s
		unsafe {
			zeros.free()
			s.free()
		}
		combined
	} else {
		s
	}
	split_idx := padded.len - digits
	left := padded[..split_idx]
	right := padded[split_idx..]
	res := '${left}.${right}'
	unsafe {
		left.free()
		right.free()
		padded.free()
	}
	return res
}

fn format_steps(steps big.Integer, digits int) string {
	return format_steps_str(steps.str(), digits)
}

fn has_non_zero_digit(s string) bool {
	for ch in s {
		if ch >= `1` && ch <= `9` {
			return true
		}
	}
	return false
}

fn append_formatted_unit(mut res []string, is_zero_val bool, is_one_val bool, raw_val_str string, long string, short string, options Options) {
	is_always_shown := options.colon_notation
		&& (short == 'm' || (short == 'h' && options.hide_seconds))

	if !is_always_shown && (res.len == 0 || !options.colon_notation) && is_zero_val {
		unsafe { raw_val_str.free() }
		return
	}

	mut value_str := raw_val_str
	if options.colon_notation {
		whole_digits := if dot_idx := value_str.index('.') {
			dot_idx
		} else {
			value_str.len
		}
		mut min_length := 1
		if res.len > 0 {
			min_length = if short == 'd' { 3 } else { 2 }
		}
		if min_length > whole_digits {
			zeros := '0'.repeat(min_length - whole_digits)
			combined := zeros + value_str
			unsafe {
				zeros.free()
				value_str.free()
			}
			value_str = combined
		}
	} else {
		if options.verbose {
			word := pluralize(long, is_one_val)
			combined := '${value_str} ${word}'
			unsafe {
				word.free()
				value_str.free()
			}
			value_str = combined
		} else {
			combined := value_str + short
			unsafe { value_str.free() }
			value_str = combined
		}
	}

	res << value_str
}

fn finalize_result(mut result []string, is_negative bool, options Options) string {
	separator := if options.colon_notation { ':' } else { ' ' }
	if uc := options.unit_count {
		count := math.max(uc, 1)
		if count < result.len {
			for i in count .. result.len {
				unsafe { result[i].free() }
			}
			result.trim(count)
		}
	}

	output := if result.len == 0 {
		if options.verbose { '0 milliseconds' } else { '0ms' }
	} else {
		result.join(separator)
	}

	if is_negative && has_non_zero_digit(output) {
		signed := '-' + output
		unsafe { output.free() }
		return signed
	}
	return output
}

// pretty_milliseconds_u64 formats integer millisecond durations using stack u64 math
// to avoid math.big.Integer heap allocations under -gc none.
fn pretty_milliseconds_u64(value u64, is_negative bool, options Options) string {
	mut result := []string{}
	defer {
		unsafe { result.free() }
	}

	second := u64(1000)
	minute := u64(60_000)
	hour := u64(3_600_000)
	day := u64(86_400_000)

	days := value / day
	hours_within_day := (value % day) / hour
	minutes_within_hour := (value % hour) / minute

	if options.hide_year_and_days {
		h := (days * u64(24)) + hours_within_day
		append_formatted_unit(mut result, h == 0, h == 1, h.str(), 'hour', 'h', options)
	} else {
		if options.hide_year {
			append_formatted_unit(mut result, days == 0, days == 1, days.str(), 'day', 'd', options)
		} else {
			y := days / u64(365)
			d := days % u64(365)
			append_formatted_unit(mut result, y == 0, y == 1, y.str(), 'year', 'y', options)
			append_formatted_unit(mut result, d == 0, d == 1, d.str(), 'day', 'd', options)
		}
		append_formatted_unit(mut result, hours_within_day == 0, hours_within_day == 1, hours_within_day.str(), 'hour', 'h', options)
	}

	append_formatted_unit(mut result, minutes_within_hour == 0, minutes_within_hour == 1, minutes_within_hour.str(), 'minute', 'm', options)

	seconds_decimal_digits := clamp_decimal_digits(options.seconds_decimal_digits, 1)
	seconds_steps_per_second := pow10_u64(seconds_decimal_digits)
	hide_seconds := options.hide_seconds && value >= minute
	can_show_as_decimal_seconds := options.sub_seconds_as_decimals && !hide_seconds
		&& (value * seconds_steps_per_second) >= second

	if !hide_seconds {
		within_minute := value % minute

		if options.separate_milliseconds || options.format_sub_milliseconds
			|| (!can_show_as_decimal_seconds && !options.colon_notation && value < second) {
			sec := within_minute / second
			append_formatted_unit(mut result, sec == 0, sec == 1, sec.str(), 'second', 's', options)

			if options.format_sub_milliseconds {
				ms_part := value % second
				append_formatted_unit(mut result, ms_part == 0, ms_part == 1, ms_part.str(), 'millisecond', 'ms', options)
			} else {
				ms_decimal_digits := clamp_decimal_digits(options.milliseconds_decimal_digits, 0)
				steps_per_ms := pow10_u64(ms_decimal_digits)

				mut steps := ((u64(2) * (value % second) * steps_per_ms) + u64(1)) / u64(2)
				if steps == 0 && value > 0 && value < second {
					steps = 1
				}
				max_steps := (u64(1000) * steps_per_ms) - u64(1)
				if steps > max_steps {
					steps = max_steps
				}

				ms_str := format_steps_str(steps.str(), ms_decimal_digits)
				is_one_ms := steps == steps_per_ms
				append_formatted_unit(mut result, steps == 0, is_one_ms, ms_str, 'millisecond', 'ms', options)
			}
		} else {
			sec_steps := (within_minute * seconds_steps_per_second) / second
			seconds_fixed := format_steps_str(sec_steps.str(), seconds_decimal_digits)
			seconds_str := if options.keep_decimals_on_whole_seconds {
				seconds_fixed
			} else if seconds_fixed.contains('.') {
				t1 := seconds_fixed.trim_right('0')
				t2 := t1.trim_right('.')
				unsafe {
					seconds_fixed.free()
					t1.free()
				}
				t2
			} else {
				seconds_fixed
			}
			is_one_sec := sec_steps == seconds_steps_per_second
			append_formatted_unit(mut result, sec_steps == 0, is_one_sec, seconds_str, 'second', 's', options)
		}
	}

	return finalize_result(mut result, is_negative, options)
}

pub fn pretty_milliseconds(milliseconds Input, opts Options) !string {
	mut options := opts
	if options.colon_notation {
		options.compact = false
		options.format_sub_milliseconds = false
		options.separate_milliseconds = false
		options.verbose = false
		options.unit_count = none
	}

	if options.compact {
		options.unit_count = 1
		options.seconds_decimal_digits = 0
		options.milliseconds_decimal_digits = 0
	}

	sec_digits := clamp_decimal_digits(options.seconds_decimal_digits, 1)
	ms_digits := clamp_decimal_digits(options.milliseconds_decimal_digits, 0)
	if sec_digits <= 12 && ms_digits <= 12 {
		match milliseconds {
			int {
				is_neg := milliseconds < 0
				abs_val := if is_neg { u64(-i64(milliseconds)) } else { u64(milliseconds) }
				return pretty_milliseconds_u64(abs_val, is_neg, options)
			}
			i64 {
				if milliseconds != min_i64 {
					is_neg := milliseconds < 0
					abs_val := if is_neg { u64(-milliseconds) } else { u64(milliseconds) }
					return pretty_milliseconds_u64(abs_val, is_neg, options)
				}
			}
			else {}
		}
	}

	mut is_negative := false
	mut abs_input := milliseconds

	match milliseconds {
		int {
			if milliseconds < 0 {
				is_negative = true
				abs_input = -i64(milliseconds)
			}
		}
		i64 {
			if milliseconds < 0 {
				is_negative = true
				if milliseconds == min_i64 {
					abs_input = big.integer_from_i64(milliseconds).abs()
				} else {
					abs_input = -milliseconds
				}
			}
		}
		big.Integer {
			if milliseconds < big_zero {
				is_negative = true
				abs_input = milliseconds.abs()
			}
		}
		f64 {
			if math.is_nan(milliseconds) || math.is_inf(milliseconds, 0) {
				return error('Expected a finite number or big.Integer')
			}
			if milliseconds < 0.0 {
				is_negative = true
				abs_input = -milliseconds
			}
		}
	}

	mut result := []string{}
	defer {
		unsafe { result.free() }
	}

	add := fn [options] (mut res []string, val big.Integer, long string, short string, raw_value_str ?string, is_singular_override ?bool) {
		val_str := if raw := raw_value_str { raw } else { val.str() }
		is_sing := is_singular_override or { val == big_one }
		append_formatted_unit(mut res, is_zero(val), is_sing, val_str, long, short, options)
	}

	exact := to_exact_milliseconds(abs_input)!
	value := exact.value
	scale := exact.scale

	second := one_second_in_ms * scale
	minute := one_minute_in_ms * scale
	hour := one_hour_in_ms * scale
	day := one_day_in_ms * scale

	days := value / day
	hours_within_day := (value % day) / hour
	minutes_within_hour := (value % hour) / minute

	if options.hide_year_and_days {
		add(mut result, (days * big_24) + hours_within_day, 'hour', 'h', none, none)
	} else {
		if options.hide_year {
			add(mut result, days, 'day', 'd', none, none)
		} else {
			add(mut result, days / big_365, 'year', 'y', none, none)
			add(mut result, days % big_365, 'day', 'd', none, none)
		}
		add(mut result, hours_within_day, 'hour', 'h', none, none)
	}

	add(mut result, minutes_within_hour, 'minute', 'm', none, none)

	seconds_decimal_digits := clamp_decimal_digits(options.seconds_decimal_digits, 1)
	seconds_steps_per_second := pow10(seconds_decimal_digits)

	hide_seconds := options.hide_seconds && value >= minute

	can_show_as_decimal_seconds := options.sub_seconds_as_decimals && !hide_seconds
		&& (value * seconds_steps_per_second) >= second

	if !hide_seconds {
		within_minute := value % minute

		if options.separate_milliseconds || options.format_sub_milliseconds
			|| (!can_show_as_decimal_seconds && !options.colon_notation && value < second) {
			add(mut result, within_minute / second, 'second', 's', none, none)

			if options.format_sub_milliseconds {
				sub_ms_ns := ((value % scale) * big_1_000_000) / scale

				add(mut result, (value % second) / scale, 'millisecond', 'ms', none, none)
				add(mut result, sub_ms_ns / big_1000, 'microsecond', 'µs', none, none)
				add(mut result, sub_ms_ns % big_1000, 'nanosecond', 'ns', none, none)
			} else {
				ms_decimal_digits := clamp_decimal_digits(options.milliseconds_decimal_digits, 0)
				steps_per_ms := pow10(ms_decimal_digits)

				mut steps := ((big_two * (value % second) * steps_per_ms) + scale) / (big_two * scale)

				if steps == big_zero && value > big_zero && value < second {
					steps = big_one
				}

				max_steps := (big_1000 * steps_per_ms) - big_one
				if steps > max_steps {
					steps = max_steps
				}

				ms_str := format_steps(steps, ms_decimal_digits)
				is_one_ms := steps == steps_per_ms
				add(mut result, steps, 'millisecond', 'ms', ms_str, is_one_ms)
			}
		} else {
			sec_steps := (within_minute * seconds_steps_per_second) / second
			seconds_fixed := format_steps(sec_steps, seconds_decimal_digits)
			seconds_str := if options.keep_decimals_on_whole_seconds {
				seconds_fixed
			} else if seconds_fixed.contains('.') {
				t1 := seconds_fixed.trim_right('0')
				t2 := t1.trim_right('.')
				unsafe {
					seconds_fixed.free()
					t1.free()
				}
				t2
			} else {
				seconds_fixed
			}
			is_one_sec := sec_steps == seconds_steps_per_second
			add(mut result, sec_steps, 'second', 's', seconds_str, is_one_sec)
		}
	}

	return finalize_result(mut result, is_negative, options)
}
