# MoonVine

A rewrite from scratch challenge for my iconic Discord music bot [ByteBlaze](https://github.com/RainyXeon/ByteBlaze) in [V](https://vlang.io/).

> **Warning:** THIS DISCORD MUSIC BOT IS UNDER VERY HEAVY DEVELOPMENT!!

## Requirements

### Option 1: Docker Cross-Compilation (Recommended — Builds All 6 Standalone Binaries)

Produces zero-dependency static executables for Linux (`x86_64`, `arm64`, `x86`) and Windows (`x86_64`, `arm64`, `x86`) with no QEMU emulation:

- **Docker Engine** with **Docker Buildx** (`docker buildx version`)
- **Make** (`make`)
- **V Compiler source tree** (default: `~/toolchains/v`, or override with `V_SRC=/path/to/v`)

### Option 2: Native Local Development

If you want to run `v run .` directly on your host without Docker:

- **V Compiler** (latest nightly / `0.5.3+`), see <https://vlang.io/>
- **System dependencies**
  - **Linux**
    - Debian / Ubuntu (`apt`): `sudo apt update && sudo apt install -y build-essential libpq-dev libsqlite3-dev libmariadb-dev-compat libssl-dev zlib1g-dev libzstd-dev`
    - Fedora / RHEL / CentOS Stream / AlmaLinux / Rocky Linux (`dnf`): `sudo dnf install -y gcc make libpq-devel sqlite-devel mariadb-connector-c-devel openssl-devel zlib-devel libzstd-devel`
    - Arch Linux / Manjaro / EndeavourOS (`pacman`): `sudo pacman -Syu --needed base-devel postgresql-libs sqlite mariadb-libs openssl zlib zstd`
    - openSUSE (`zypper`): `sudo zypper install -y gcc make postgresql-devel sqlite3-devel libmariadb-devel libopenssl-devel zlib-devel libzstd-devel`
    - Alpine Linux (`apk`): `apk add --no-cache build-base libpq-dev sqlite-dev mariadb-connector-c-dev openssl-dev zlib-dev zstd-dev`
  - **Windows (MSYS2 UCRT64)**
    ```bash
    pacman -Syu --needed mingw-w64-ucrt-x86_64-gcc mingw-w64-ucrt-x86_64-postgresql mingw-w64-ucrt-x86_64-sqlite3 mingw-w64-ucrt-x86_64-libmariadbclient mingw-w64-ucrt-x86_64-openssl mingw-w64-ucrt-x86_64-zstd
    ```

## How to Build & Run

### Docker Build (All Targets)

Run from the repository root (`MoonVine/`). Compiled standalone binaries are exported to `bin/`:

```bash
# Build all 6 targets (Linux & Windows: x86_64, arm64, x86)
make build-all

# Or build per platform
make build-linux
make build-windows

# Optional: specify a custom V source path
make build-all V_SRC=/path/to/v
```

### Local Test Run

```bash
make
```

## Todo

### Experimental Phase

- [x] Discord Internal SDK (`libs/discord` + `dave` E2EE)
- [x] Simple working bot
- [ ] Porting ByteBlaze features & commands (~30%)
- More and more...

### 0.x

Coming soon after finishing the ByteBlaze feature port.

## License

This project is licensed under the **Apache 2.0 License (Apache-2.0)** — see the [LICENSE](./LICENSE) file for details.

### Sub-Libraries & Modules

The `libs/` directory contains standalone libraries, each governed by its own respective license located within its directory:

- `libs/discord/` — See [libs/discord/LICENSE](./libs/discord/LICENSE)
- `libs/ffmpeg/` — See [libs/ffmpeg/LICENSE](./libs/ffmpeg/LICENSE)
- `libs/lunalink/` — See [libs/lunalink/LICENSE](./libs/lunalink/LICENSE)
- `libs/i18n/` — See [libs/i18n/LICENSE](./libs/i18n/LICENSE)
- `libs/pretty_ms/` — See [libs/pretty_ms/LICENSE](./libs/pretty_ms/LICENSE)
- `libs/lru_cache/` — See [libs/lru_cache/LICENSE](./libs/lru_cache/LICENSE)
- `libs/ratelimits/` — See [libs/ratelimits/LICENSE.md](./libs/ratelimits/LICENSE.md)