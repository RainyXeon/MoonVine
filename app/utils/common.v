module utils

import time

pub fn set_timeout(callback fn (), delay time.Duration) {
	spawn run_timeout(callback, delay)
}

fn run_timeout(callback fn (), delay time.Duration) {
	time.sleep(delay)
	callback()
}

pub fn snowflake_timestamp_ms(id string) i64 {
	return i64((id.u64() >> 22) + 1420070400000)
}
