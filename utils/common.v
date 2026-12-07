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
