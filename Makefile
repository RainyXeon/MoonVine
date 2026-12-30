V := v
VROOT := $(shell dirname $$(readlink -f $$(which $(V))))
CC := gcc
GC := boehm_incr_opt
SRC := .
OUT_DIR := bin

# Platform-specific compiler and linker flags
LINUX_CFLAGS := -O3 -flto -DNDEBUG -fomit-frame-pointer -fno-plt
WIN_CFLAGS   := -O3 -flto -DNDEBUG -fomit-frame-pointer
LDFLAGS      := -s

# Base V flags (without -cflags/-ldflags so targets don't collide)
VFLAGS_BASE := -prod -gc $(GC) -v -showcc
VFLAGS      := $(VFLAGS_BASE) -cflags "$(LINUX_CFLAGS)" -ldflags "$(LDFLAGS)"

WIN_COMMON_LIBS := -Wl,--start-group \
	-lpq -lpgcommon -lpgport \
	-lmariadb -lsqlite3 \
	-lva -lva_win32 \
	-lssl -lcrypto -lz -lpthread \
	-Wl,--end-group \
	-lncrypt -lbcrypt -lwldap32 -lws2_32 -lcrypt32 -lsecur32 -lgdi32 -lshlwapi -ladvapi32 -luser32 -lkernel32

WIN_MSYS2_LIBS := -Wl,--start-group \
	-lpq -lpgcommon -lpgport \
	-lmariadb -lsqlite3 \
	-lva -lva_win32 \
	-lssl -lcrypto -lz -lzstd -llz4 -lintl -liconv -lpthread \
	-Wl,--end-group \
	-lncrypt -lbcrypt -lwldap32 -lws2_32 -lcrypt32 -lsecur32 -lgdi32 -lshlwapi -ladvapi32 -luser32 -lkernel32

.PHONY: all build build-all run check format exp exp_run demo_beep demo_song clean setup clean-env \
        linux-arm64 linux-x86 linux-x86_64 windows-arm64 windows-x86 windows-x86_64

all: format check build

# Standard local build
build:
	$(V) $(VFLAGS) -cc $(CC) $(SRC)

# Cross-compile all targets into $(OUT_DIR)/
build-all: linux-arm64 linux-x86 linux-x86_64 windows-arm64 windows-x86 windows-x86_64

$(OUT_DIR):
	mkdir -p $(OUT_DIR)

# --- Linux Targets ---
linux-arm64: | $(OUT_DIR)
	LIBRARY_PATH="$(CURDIR)/lib/linux_arm64:/usr/lib/aarch64-linux-gnu" \
	$(V) $(VFLAGS_BASE) -os linux -arch arm64 -cc aarch64-linux-gnu-gcc \
		-cflags "$(LINUX_CFLAGS) -I/usr/include/postgresql -I/usr/include/mariadb -L$(CURDIR)/lib/linux_arm64 -L/usr/lib/aarch64-linux-gnu" \
		-ldflags "$(LDFLAGS) -L$(CURDIR)/lib/linux_arm64 -L/usr/lib/aarch64-linux-gnu -Wl,-rpath-link,/usr/lib/aarch64-linux-gnu" \
		-o $(OUT_DIR)/moonvine-linux-arm64 $(SRC)

linux-x86: | $(OUT_DIR)
	LIBRARY_PATH="$(CURDIR)/lib/linux_x86:/usr/lib/i386-linux-gnu" \
	$(V) $(VFLAGS_BASE) -os linux -arch x86 -cc i686-linux-gnu-gcc \
		-cflags "$(LINUX_CFLAGS) -I/usr/include/postgresql -I/usr/include/mariadb -L$(CURDIR)/lib/linux_x86 -L/usr/lib/i386-linux-gnu" \
		-ldflags "$(LDFLAGS) -L$(CURDIR)/lib/linux_x86 -L/usr/lib/i386-linux-gnu -Wl,-rpath-link,/usr/lib/i386-linux-gnu" \
		-o $(OUT_DIR)/moonvine-linux-x86 $(SRC)

linux-x86_64: | $(OUT_DIR)
	$(V) $(VFLAGS_BASE) -os linux -arch x86_64 -cc gcc \
		-cflags "$(LINUX_CFLAGS) -I/usr/include/postgresql -I/usr/include/mariadb -L$(CURDIR)/lib/linux_x86_64" \
		-ldflags "$(LDFLAGS) -L$(CURDIR)/lib/linux_x86_64" \
		-o $(OUT_DIR)/moonvine-linux-x86_64 $(SRC)

# --- Windows Targets ---
windows-arm64: | $(OUT_DIR)
	mkdir -p $(VROOT)/thirdparty/mysql/lib
	ln -sf $(CURDIR)/lib/windows_arm64/libmariadb.a $(VROOT)/thirdparty/mysql/lib/libmysql.lib
	LIBRARY_PATH="$(CURDIR)/lib/windows_arm64" \
	$(V) $(VFLAGS_BASE) -os windows -arch arm64 -cc $(CURDIR)/thirdparty/cross/llvm-mingw/bin/aarch64-w64-mingw32-clang \
		-cflags "$(WIN_CFLAGS) -Wno-typedef-redefinition -I$(CURDIR)/lib/windows_arm64/include -L$(CURDIR)/lib/windows_arm64" \
		-ldflags "$(LDFLAGS) -static -L$(CURDIR)/lib/windows_arm64 $(CURDIR)/lib/windows_arm64/libwinpthread.a $(WIN_MSYS2_LIBS)" \
		-o $(OUT_DIR)/moonvine-windows-arm64.exe $(SRC)

windows-x86: | $(OUT_DIR)
	mkdir -p $(VROOT)/thirdparty/mysql/lib
	ln -sf $(CURDIR)/lib/windows_x86/libmariadb.a $(VROOT)/thirdparty/mysql/lib/libmysql.lib
	LIBRARY_PATH="$(CURDIR)/lib/windows_x86" \
	$(V) $(VFLAGS_BASE) -os windows -arch x86 -cc i686-w64-mingw32-gcc \
		-cflags "$(WIN_CFLAGS) -Wno-typedef-redefinition -I$(CURDIR)/lib/windows_x86/include -L$(CURDIR)/lib/windows_x86" \
		-ldflags "$(LDFLAGS) -static -L$(CURDIR)/lib/windows_x86 $(CURDIR)/lib/windows_x86/libwinpthread.a $(WIN_COMMON_LIBS)" \
		-o $(OUT_DIR)/moonvine-windows-x86.exe $(SRC)

windows-x86_64: | $(OUT_DIR)
	mkdir -p $(VROOT)/thirdparty/mysql/lib
	ln -sf $(CURDIR)/lib/windows_x86_64/libmariadb.a $(VROOT)/thirdparty/mysql/lib/libmysql.lib
	LIBRARY_PATH="$(CURDIR)/lib/windows_x86_64" \
	$(V) $(VFLAGS_BASE) -os windows -arch x86_64 -cc x86_64-w64-mingw32-gcc \
		-cflags "$(WIN_CFLAGS) -Wno-typedef-redefinition -I$(CURDIR)/lib/windows_x86_64/include -L$(CURDIR)/lib/windows_x86_64" \
		-ldflags "$(LDFLAGS) -static -L$(CURDIR)/lib/windows_x86_64 $(CURDIR)/lib/windows_x86_64/libwinpthread.a $(WIN_MSYS2_LIBS)" \
		-o $(OUT_DIR)/moonvine-windows-x86_64.exe $(SRC)

# --- Development & Demo Targets ---
run:
	$(V) -gc $(GC) -v -showcc run $(SRC)

exp:
	$(V) $(VFLAGS) -autofree -cc $(CC) $(SRC)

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

clean:
	rm -rf $(OUT_DIR)

setup:
	chmod +x scripts/setup_env.sh
	./scripts/setup_env.sh

clean-env:
	chmod +x scripts/setup_env.sh
	./scripts/setup_env.sh --clean
