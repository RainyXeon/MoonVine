V := v
CC := gcc
GC := boehm_incr_opt
CFLAGS := -O3 -flto -DNDEBUG -fomit-frame-pointer -fno-plt
LDFLAGS := -s
SRC := .

.PHONY: all build run check format exp exp_run demo 

all: format check build

build:
	$(V) -prod -gc $(GC) -v -cc $(CC) -showcc -cflags "$(CFLAGS)" -ldflags "$(LDFLAGS)" $(SRC)

run:
	$(V) -gc $(GC) -v -showcc run $(SRC)

exp:
	$(V) -prod -autofree -gc $(GC) -v -cc $(CC) -showcc -cflags "$(CFLAGS)" -ldflags "$(LDFLAGS)" $(SRC)

exp_run:
	$(V) -autofree -gc $(GC) -v -showcc run $(SRC)

check:
	$(V) -check $(SRC)

format:
	$(V) fmt -w $(SRC)

demo_beep:
	$(V) -gc $(GC) -v -showcc run ./demo/beep

demo_song:
	$(V) -gc $(GC) -v -g -showcc run ./demo/song