# discord/dave

V C bindings and prebuilt static libraries for **libdave** (Discord Audio & Video End-to-End Encryption).

## Supported Platforms & Architectures

All targets link statically (`libdave`, `mlspp`, `OpenSSL`) with zero external runtime shared-library dependencies.

| OS | Architectures | Prebuilt Directory |
| :--- | :--- | :--- |
| **Linux** | `i386` (32-bit), `amd64` (64-bit), `arm64` | `c/lib/linux_x86`, `c/lib/linux_x86_64`, `c/lib/linux_arm64` |
| **Windows** | `i386` (32-bit), `amd64` (64-bit), `arm64` | `c/lib/windows_x86`, `c/lib/windows_x86_64`, `c/lib/windows_arm64` |

## Usage

```v
module main

import libs.discord.dave // or `import dave` when installed globally

fn main() {
	ver := C.daveMaxSupportedProtocolVersion()

	mut session := dave.new_session()!
	defer {
		session.destroy()
	}
	session.init(ver, 123456789012345678, '987654321098765432')

	key_package := session.get_marshalled_key_package()
	println('Generated MLS KeyPackage (${key_package.len} bytes)')

	mut enc := dave.new_encryptor()
	mut dec := dave.new_decryptor()
	defer {
		enc.destroy()
		dec.destroy()
	}
}
```

## Testing & Cross-Compilation

Because `libdave` links C++ static archives (`-lstdc++`), pass a C compiler (`-cc gcc`) rather than `tcc`:

```bash
# Native unit tests
v -cc gcc test dave_test.v

# Cross-compile from Linux
v -os linux   -arch i386  -cc i686-linux-gnu-gcc     .
v -os linux   -arch arm64 -cc aarch64-linux-gnu-gcc  .
v -os windows -arch i386  -cc i686-w64-mingw32-gcc   .
v -os windows -arch amd64 -cc x86_64-w64-mingw32-gcc .
v -os windows -arch arm64 -cc aarch64-w64-mingw32-gcc .
```

## Custom Build Override

To link against a local or custom `libdave` build instead of the bundled archives in `c/lib/`, pass `-d custom_dave` with `DAVE_INCLUDE_DIR` and `DAVE_LIB_DIR`:

```bash
DAVE_INCLUDE_DIR=/path/to/include DAVE_LIB_DIR=/path/to/lib v -cc gcc -d custom_dave .
```

## License

* **V bindings & build scripts:** Licensed under the [Apache License 2.0](LICENSE).
* **Bundled static libraries (`c/lib/`):** Upstream components include [discord/libdave](https://github.com/discord/libdave) (Apache-2.0 / MIT), [cisco/mlspp](https://github.com/cisco/mlspp) (BSD-2-Clause), and [OpenSSL](https://github.com/openssl/openssl) (Apache-2.0).