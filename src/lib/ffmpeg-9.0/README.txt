Windows x64 FFmpeg bindings and runtime

The Pascal bindings in this directory target FFmpeg 9.1 and are adapted
from UltraStar Deluxe. The Windows build uses the shared LGPL runtime
listed below. Other platform configurations still select their existing
FFmpeg bindings, but the updated media code has not been validated against
them and may not compile or work until those platforms are updated.

Runtime source:
https://github.com/FFmpeg-Builds/FFmpeg-Builds/releases/tag/autobuild-2026-11-30-12-45
Package: ffmpeg-n9.1-7-gb19b76de55-win64-lgpl-shared-9.1.zip
FFmpeg version: n9.1-7-gb19b76de55-20261130
Package SHA-256: 6A8AF335105D39A89A4314B03D913E5E2D37A54301BA3C88E9D4A02B04FDCED7
FFmpeg source: https://github.com/FFmpeg/FFmpeg/commit/b19b76de55
Note: this is a month-end build, which the project keeps for two years. If the
package is no longer available, build it from the FFmpeg commit above.
License: LGPL-3.0-or-later; see game/licenses/LICENSE.ffmpeg.txt.

The game uses avcodec-63.dll, avformat-63.dll, avutil-61.dll,
swresample-7.dll, and swscale-10.dll from the package. The avdevice and
avfilter DLLs are not used by the game.
