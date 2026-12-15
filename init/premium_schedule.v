module init

import time
import database
import database.models

pub struct PremiumSchedule {
pub mut:
	db         &database.Database
	is_running shared bool
}

pub fn new_premium_schedule(mut db database.Database) &PremiumSchedule {
	return &PremiumSchedule{
		db: db
	}
}

pub fn (mut s PremiumSchedule) start() {
	spawn s.check_expired()

	spawn fn [mut s] () {
		for {
			now := time.now()
			secs_until_next_min := 60 - now.second
			sleep_duration := (secs_until_next_min * time.second) - (now.nanosecond * time.nanosecond)

			time.sleep(sleep_duration)
			spawn s.check_expired()
		}
	}()
}

pub fn (mut s PremiumSchedule) check_expired() {
	lock s.is_running {
		if s.is_running {
			return
		}
		s.is_running = true
	}
	defer {
		lock s.is_running {
			s.is_running = false
		}
	}

	now := time.now().unix_milli()

	s.db.mutex.@lock()
	defer {
		s.db.mutex.unlock()
	}

	models.new_user_premium_model(s.db.conn).delete_expired(now) or {
		msg := '[PremiumSchedule] Failed to delete expired users: ${err}'
		eprintln(msg)
		unsafe { msg.free() }
	}

	models.new_guild_premium_model(s.db.conn).delete_expired(now) or {
		msg := '[PremiumSchedule] Failed to delete expired guilds: ${err}'
		eprintln(msg)
		unsafe { msg.free() }
	}
}
