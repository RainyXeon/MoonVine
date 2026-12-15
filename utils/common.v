module utils

import time

pub fn set_timeout(callback fn (), delay time.Duration) &time.Timer {
	mut timer := time.new_timer(delay)
	spawn fn [mut timer, callback] () {
		if _ := <-timer.c {
			callback()
		}
	}()
	return timer
}

// set_timeout_detached schedules a fire-and-forget delayed callback without allocating a Timer handle.
pub fn set_timeout_detached(callback fn (), delay time.Duration) {
	spawn fn [callback, delay] () {
		time.sleep(delay)
		callback()
	}()
}

pub fn snowflake_timestamp_ms(id string) i64 {
	return i64((id.u64() >> 22) + 1420070400000)
}
