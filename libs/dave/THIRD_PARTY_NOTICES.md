# Third-Party Notices

The V wrapper code (`*.v`) and any local C helper headers in `libs/dave` are original works licensed under the license specified in [`LICENSE`](LICENSE).

The prebuilt static libraries and upstream C/C++ headers (`dave.h`) bundled in this directory are third-party open-source software governed by their respective licenses below.

---

## 1. Discord `libdave`

- **Website / Protocol Specification:** https://daveprotocol.com/
- **Source Repository:** https://github.com/discord/libdave
- **Copyright:** Copyright (c) 2024–2026 Discord
- **License:** MIT License (**MIT**)

### License Text (MIT)

Permission is hereby granted, free of charge, to any person obtaining a copy of this software and associated documentation files (the "Software"), to deal in the Software without restriction, including without limitation the rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of the Software, and to permit persons to whom the Software is furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.

---

## 2. Transitive Dependencies of `libdave` (C++)

Depending on how `libdave` was compiled (static vs. system-linked), the native library relies on the following upstream components:

- **Cisco `mlspp` (Messaging Layer Security C++ implementation)**
  - **Source Repository:** https://github.com/cisco/mlspp
  - **License:** BSD 2-Clause License (**BSD-2-Clause**)
- **OpenSSL (`libssl`, `libcrypto`)** (if compiled with the OpenSSL cryptographic backend)
  - **Website:** https://www.openssl.org/
  - **License:** Apache License 2.0 (**Apache-2.0**)
- **BoringSSL** (if compiled with the BoringSSL cryptographic backend)
  - **Source Repository:** https://boringssl.googlesource.com/boringssl/
  - **License:** OpenSSL / SSLeay & ISC Licenses
- **nlohmann/json** (used internally by `mlspp` / `libdave` test & serialization utilities)
  - **Source Repository:** https://github.com/nlohmann/json
  - **License:** MIT License (**MIT**)
