# MoonVine

A rewrite from scratch challenge for my iconic discord music bot ByteBlaze

THIS DISCORD MUSIC BOT IS UNDER VERY HEAVY DEVELOPMENT!!

## Requirements

- V Compiler, see <https://vlang.io/>
- System dependencies
  - **Linux**
    - Debian / Ubuntu (apt): `sudo apt update && sudo apt install -y build-essential libpq-dev libsqlite3-dev libmariadb-dev-compat libssl-dev`
    - Fedora / RHEL / CentOS Stream / AlmaLinux / Rocky Linux (dnf): `sudo dnf install -y gcc make libpq-devel sqlite-devel mariadb-connector-c-devel openssl-devel`
    - Arch Linux / Manjaro / EndeavourOS (pacman): `sudo pacman -Syu --needed base-devel postgresql-libs sqlite mariadb-libs openssl`
    - openSUSE (zypper): `sudo zypper install -y gcc make postgresql-devel sqlite3-devel libmariadb-devel libopenssl-devel`
    - Alpine Linux (apk): `apk add --no-cache build-base libpq-dev sqlite-dev mariadb-connector-c-dev openssl-dev`
  - **macOS (Homebrew)**
    - Install Xcode Command Line Tools and libraries:
      ```bash
      xcode-select --install
      brew install libpq sqlite mariadb-connector-c openssl@3
      ```
    - Note: Because `libpq` and `openssl@3` are keg-only in Homebrew, export their compiler flags before building:
      ```bash
      export CFLAGS="-I$(brew --prefix libpq)/include -I$(brew --prefix openssl@3)/include"
      export LDFLAGS="-L$(brew --prefix libpq)/lib -L$(brew --prefix openssl@3)/lib"
      ```
  - **Windows**
    - **Option 1: MSYS2 (Recommended — matches Linux GCC workflow)**
      Install [MSYS2](https://www.msys2.org/), open the **MSYS2 UCRT64** terminal, and run:
      ```bash
      pacman -Syu --needed mingw-w64-ucrt-x86_64-gcc mingw-w64-ucrt-x86_64-postgresql mingw-w64-ucrt-x86_64-sqlite3 mingw-w64-ucrt-x86_64-libmariadbclient mingw-w64-ucrt-x86_64-openssl
      ```
    - **Option 2: Native Windows (MSVC / TCC)**
      - **SQLite:** Run `v <path-to-v>/vlib/db/sqlite/install_thirdparty_sqlite.vsh` to download the SQLite amalgamation directly into V's `thirdparty/sqlite` folder.
      - **PostgreSQL & MySQL/MariaDB:** Download the official Windows ZIP/MSI packages for PostgreSQL (`libpq`) and [MariaDB Connector/C](https://mariadb.com/downloads/connectors/connectors-data-access/c-connector/), then copy their `include`, `lib`, and `bin` folders into `<path-to-v>\thirdparty\pg\` and `<path-to-v>\thirdparty\mysql\`.
      - **OpenSSL:** Install via `winget install ShiningLight.OpenSSL.Dev` (or `vcpkg install openssl:x64-windows`).

## How to

### Compile

```sh
v -prod -v -cc gcc -showcc -prod -cflags "-O3 -march=native -mtune=native" .
```

### Test run

```sh
v run .
```

## Todo

### Experimental parse

- [ ] Discord Internal SDK
- [ ] Simple working bot
- More and more...

### 0.x

Comming soon after finish the library

## License

This project is licensed under the **GNU Affero General Public License v3.0 (AGPL-3.0)** — see the [LICENSE](./LICENSE) file for details.

### Sub-Libraries & Modules
The `libs/` directory contains standalone libraries, each governed by its own respective license located within its directory:

- `libs/discord/` — See [libs/discord/LICENSE](./libs/discord/LICENSE)
- `libs/i18n/` — See [libs/i18n/LICENSE](./libs/i18n/LICENSE)
- `libs/pretty_ms/` — See [libs/pretty_ms/LICENSE](./libs/pretty_ms/LICENSE)
- `libs/lru_cache/` — See [libs/lru_cache/LICENSE](./libs/lru_cache/LICENSE)
- `libs/ratelimits/` — See [libs/ratelimits/LICENSE.md](./libs/ratelimits/LICENSE.md)