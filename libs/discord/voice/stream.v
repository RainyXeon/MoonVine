module voice

import sync

struct StreamControl {
mut:
	mtx     sync.Mutex
	stopped bool
	paused  bool
}

fn new_stream_control() &StreamControl {
	return &StreamControl{}
}

fn (mut ctrl StreamControl) stop() {
	ctrl.mtx.@lock()
	defer { ctrl.mtx.unlock() }
	ctrl.stopped = true
	ctrl.paused = false
}

fn (mut ctrl StreamControl) is_stopped() bool {
	ctrl.mtx.@lock()
	defer { ctrl.mtx.unlock() }
	return ctrl.stopped
}

fn (mut ctrl StreamControl) set_paused(p bool) {
	ctrl.mtx.@lock()
	defer { ctrl.mtx.unlock() }
	if !ctrl.stopped {
		ctrl.paused = p
	}
}

fn (mut ctrl StreamControl) is_paused() bool {
	ctrl.mtx.@lock()
	defer { ctrl.mtx.unlock() }
	return ctrl.paused
}
