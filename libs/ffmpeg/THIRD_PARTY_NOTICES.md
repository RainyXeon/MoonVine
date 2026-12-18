# Third-Party Notices

The V wrapper code (`*.v`) and inline C helper headers (`c/include/vhelpers/*.h`) in `libs/ffmpeg` are original works licensed under the license specified in [`LICENSE`](LICENSE).

The prebuilt static libraries (`c/lib/`) and upstream C headers (`c/include/`) bundled in this directory are third-party open-source software governed by their respective licenses below.

---

## 1. FFmpeg (`libavutil`, `libswresample`, `libavcodec`, `libavformat`, `libavfilter`)

- **Website:** https://ffmpeg.org/
- **Source Repository:** https://git.ffmpeg.org/ffmpeg.git
- **Copyright:** Copyright (c) 2000–2026 the FFmpeg developers
- **License:** GNU Lesser General Public License v2.1 or later (**LGPL-2.1-or-later**)
  *(If built with `--enable-version3`, GNU Lesser General Public License v3.0 or later applies; if built with `--enable-gpl`, GNU General Public License v2.0 or later applies.)*

### License Notice

FFmpeg is free software; you can redistribute it and/or modify it under the terms of the GNU Lesser General Public License as published by the Free Software Foundation; either version 2.1 of the License, or (at your option) any later version.

FFmpeg is distributed in the hope that it will be useful, but WITHOUT ANY WARRANTY; without even the implied warranty of MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the GNU Lesser General Public License for more details.

You should have received a copy of the GNU Lesser General Public License along with FFmpeg; if not, see <https://www.gnu.org/licenses/old-licenses/lgpl-2.1.html>.

### Source & Relinking Compliance

In accordance with Section 4 and Section 6 of the GNU Lesser General Public License v2.1:
1. Corresponding upstream FFmpeg source code is available at https://git.ffmpeg.org/ffmpeg.git. Exact version numbers and `./configure` build flags are embedded in the archives and queryable at runtime via `libavutil.version()` and `libavutil.configuration()`.
2. Downstream users who statically link these archives into an application may replace or relink modified versions of the FFmpeg libraries against the application's object files or source code.

---

## 2. Opus (`libopus`)

- **Website:** https://opus-codec.org/
- **Source Repository:** https://gitlab.xiph.org/xiph/opus (v1.5.2)
- **Copyright:** Copyright (c) 2001–2024 Xiph.Org, Skype Limited, Octasic, Jean-Marc Valin, Timothy B. Terriberry, CSIRO, Gregory Maxwell, Mark Borgerding, Erik de Castro Lopo
- **License:** 3-Clause BSD License (**BSD-3-Clause**)

### License Text

Redistribution and use in source and binary forms, with or without modification, are permitted provided that the following conditions are met:

1. Redistributions of source code must retain the above copyright notice, this list of conditions and the following disclaimer.
2. Redistributions in binary form must reproduce the above copyright notice, this list of conditions and the following disclaimer in the documentation and/or other materials provided with the distribution.
3. Neither the name of Internet Society, IETF or IETF Trust, nor the names of specific contributors, may be used to endorse or promote products derived from this software without specific prior written permission.

THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS" AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE ARE DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT OWNER OR CONTRIBUTORS BE LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES; LOSS OF USE, DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE OF THIS SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.

---

## 3. Optional External Libraries Linked at Build Time

Depending on target operating system and build flags, final binary linking may also reference:

- **OpenSSL (`libssl`, `libcrypto`)** — Apache License 2.0 (https://www.openssl.org/)
- **zlib (`libz`)** — zlib License (
