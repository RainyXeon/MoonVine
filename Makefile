V := v
VROOT := $(shell dirname $$(readlink -f $$(which $(V))))
CC := gcc
STATIC_CC := ./scripts/static-gcc.sh
GC := boehm_incr_opt
SRC := .
OUT_DIR := bin
DOCKERFILE := docker/Dockerfile.build

# Optional: override with ENV_IMAGE=ghcr.io/rainyxeon/moonvine-build-env:latest to pull prebuilt GHCR sysroots
ENV_IMAGE ?= env-setup-local

# Host architecture token for local lib/linux_<arch>/include
HOST_ARCH := $(shell uname -m)
ifeq ($(HOST_ARCH),x86_64)
  LOCAL_ARCH_DIR := linux_x86_64
else ifeq ($(HOST_ARCH),aarch64)
  LOCAL_ARCH_DIR := linux_arm64
else
  LOCAL_ARCH_DIR := linux_x86
endif

# Compiler & linker flags
LINUX_CFLAGS := -O3 -DNDEBUG -fomit-frame-pointer -fno-plt -Ilib/$(LOCAL_ARCH_DIR)/include -I/usr/include/mariadb -Ilibs/ffmpeg/c/include
LDFLAGS      := -s
VFLAGS_BASE  := -prod -gc $(GC) -v -showcc
VFLAGS       := $(VFLAGS_BASE) -cflags "$(LINUX_CFLAGS)" -ldflags "$(LDFLAGS)"

TARGETS := linux-x86_64 linux-arm64 linux-x86 windows-x86_64 windows-arm64 windows-x86
TARGET_RULES := $(addprefix build-,$(TARGETS))

DOCKER_BUILD_BASE := docker buildx build \
	--platform linux/amd64 \
	--build-context v-src=$(VROOT) \
	--build-arg ENV_IMAGE=$(ENV_IMAGE) \
	-f $(DOCKERFILE)

.PHONY: all build build-all build-linux build-windows $(TARGET_RULES) \
        docker-setup setup setup-local clean-env clean \
        run exp exp_run check format demo_beep demo_song

all: format check build

# ==============================================================================
# 1. Local Setup & Fast Native Development / Standalone Build
# ==============================================================================

setup-local:
	chmod +x scripts/setup_env.sh $(STATIC_CC)
	./scripts/setup_env.sh --linux-only

build: | $(OUT_DIR)
	chmod +x $(STATIC_CC)
	$(V) $(VFLAGS) -cc $(STATIC_CC) -o $(OUT_DIR)/moonvine $(SRC)

run:
	$(V) -gc $(GC) -v -showcc run $(SRC)

exp: | $(OUT_DIR)
	$(V) $(VFLAGS) -autofree -cc $(CC) -o $(OUT_DIR)/moonvine-exp $(SRC)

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

# ==============================================================================
# 2. Docker Cross-Compilation Targets (All 6 Platforms, Zero QEMU)
# ==============================================================================

docker-setup:
	docker buildx create --name moonvine-builder --driver docker-container --driver-opt network=host --use || docker buildx use moonvine-builder

setup:
	$(DOCKER_BUILD_BASE) --target env-setup .

build-all: | $(OUT_DIR)
	$(DOCKER_BUILD_BASE) --target export --output type=local,dest=$(OUT_DIR) .

build-linux: | $(OUT_DIR)
	$(DOCKER_BUILD_BASE) --target export-linux --output type=local,dest=$(OUT_DIR) .

build-windows: | $(OUT_DIR)
	$(DOCKER_BUILD_BASE) --target export-windows --output type=local,dest=$(OUT_DIR) .

$(TARGET_RULES): build-%: | $(OUT_DIR)
	$(DOCKER_BUILD_BASE) --target export-$* --output type=local,dest=$(OUT_DIR) .

$(OUT_DIR):
	mkdir -p $(OUT_DIR)

# ==============================================================================
# 3. Cleanup
# ==============================================================================

clean:
	rm -rf $(OUT_DIR)

clean-env:
	chmod +x scripts/setup_env.sh
	./scripts/setup_env.sh --clean
