V := v
CC := gcc
CFLAGS := -O3 -march=native -mtune=native
SRC := .

.PHONY: all build run check

all: build

build:
	$(V) -prod -v -cc $(CC) -showcc -cflags "$(CFLAGS)" $(SRC)

run:
	$(V) -v -showcc run $(SRC)

check:
	$(V) -check $(SRC)