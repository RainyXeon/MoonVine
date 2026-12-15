V := v
CC := gcc
GC := -gc none
CFLAGS := -O3 -march=native -mtune=native
SRC := .

.PHONY: all build run check format

all: format check build

build:
	$(V) $(GC) -prod -v -cc $(CC) -showcc -cflags "$(CFLAGS)" $(SRC)

run:
	$(V) $(GC) -v -showcc run $(SRC)

check:
	$(V) $(GC) -check $(SRC)

format:
	$(V) fmt -w $(SRC)