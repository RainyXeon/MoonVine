# libs/ffmpeg

Lightweight, statically linked FFmpeg C bindings and idiomatic V wrappers for MoonVine, covering audio demuxing, decoding, DSP filtering, resampling, and Opus encoding.

## Features

- **Zero runtime shared-library dependencies:** Links prebuilt static archives (`libavutil`, `libswresample`, `libavcodec`, `libavformat`, `libavfilter`, and `libopus`) directly into the final V binary.
- **ABI-stable C helper layer (`c/include/vhelpers/`):** Isolates struct layout offsets, channel layout initialization, and `AVOption` configuration inside `static inline` C helpers to avoid V-to-C struct alignment mismatches across FFmpeg versions.
- **Complete audio pipeline:**
  - `libavformat`: Container demuxing (WAV, Ogg, WebM, MP3, FLAC, M4A), stream discovery, millisecond seeking, and custom `AVIOContext` read/seek callbacks.
  - `libavcodec`: Audio decoding and `libopus` encoding (`48 kHz`, stereo, `s16`, 20 ms / 960-sample frames).
  - `libavfilter`: `abuffer` / `abuffersink` audio filter graphs (`volume`, `equalizer`, `atempo`, `aresample`) with runtime command support.
  - `libswresample`: Sample rate, channel layout, and sample format conversion (`SwrContext`).
  - `libavutil`: Frame allocation, `AudioFifo` sample buffering, `AVRational` math, and FFmpeg error translation.

## Enabled FFmpeg Components

| Category | Enabled Components |
| :--- | :--- |
| **Protocols** | `file`, `pipe`, `data`, `http`, `https`, `tls`, `tcp`, `crypto`, `hls` |
| **Demuxers** | `mov` (includes MP4/M4A), `mp3`, `flac`, `wav`, `ogg`, `matroska` (includes WebM), `aac`, `hls`, `mpegts` |
| **Muxers** | `pcm_s16le`, `opus`, `ogg` |
| **Decoders** | `alac`, `mp3`, `mp3float`, `flac`, `vorbis`, `opus`, `aac`, `aac_latm`, `pcm_s16le`, `pcm_s24le`, `pcm_f32le`, `pcm_u8` |
| **Encoders** | `pcm_s16le`, `libopus` |
| **Parsers** | `mp3`, `aac`, `aac_latm`, `flac`, `opus`, `vorbis`, `mpegaudio` |
| **Filters** | `aformat`, `aresample`, `volume`, `asetrate`, `atempo`, `equalizer`, `bass`, `treble` |
| **Bitstream Filters (BSFs)** | `aac_adtstoasc`, `mp3decomp` |
| **External Libraries** | `libopus` |

## Directory Layout

```text
libs/ffmpeg/
├── c/
│   ├── include/
│   │   ├── libavcodec/        # FFmpeg C headers
│   │   ├── libavfilter/
│   │   ├── libavformat/
│   │   ├── libavutil/
│   │   ├── libswresample/
│   │   ├── opus/              # libopus headers
│   │   └── vhelpers/          # Inline C ABI-isolation helpers
│   └── lib/
│       ├── linux_x86_64/      # Static .a archives per target platform
│       ├── linux_x86/
│       ├── linux_arm64/
│       ├── windows_x86_64/
│       ├── windows_x86/
│       └── windows_arm64/
├── libavutil/
├── libswresample/
├── libavcodec/
├── libavformat/
├── libavfilter/
├── tests/                     # Unit tests & end-to-end smoke test
├── smoke.v                    # Callable end-to-end pipeline verification
├── test_cross.sh              # Native test + 6-target cross-compile check
├── LICENSE
└── THIRD_PARTY_NOTICES.md
```

## Usage

```v
import libs.ffmpeg

fn main() {
	// Verify all 5 static libraries and run an in-memory WAV -> DSP -> Opus pipeline
	report := ffmpeg.smoke() or {
		eprintln('FFmpeg smoke check failed: ${err}')
		exit(1)
	}
	println('FFmpeg ready (${report.opus_packets_encoded} Opus packets in ${report.elapsed_ms}ms)')
}
```

## Building & Testing

Compile with `-cc gcc` on Linux so GNU `ld` applies `-Wl,--no-relax` cleanly with static `libopus.a`:

```bash
# Run all 6 unit & smoke test suites
v -g -cc gcc test ./tests/

# Validate native tests + cross-compilation across all 6 target platforms
./test_cross.sh
```

## License

The V wrapper code and C inline helpers in `libs/ffmpeg` are licensed under the **GNU Affero General Public License v3.0 (AGPL-3.0)** (or **LGPL-2.1-or-later** if extracted standalone—see [`LICENSE`](LICENSE)). Bundled third-party headers and static libraries are governed by their respective licenses; see [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md).