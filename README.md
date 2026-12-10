# kodi-s905

Debian's Kodi 21.2 (`kodi-bin`, arm64) rebuilt with three small patches for
Amlogic S905 (GXL) TV boxes, where video goes straight to a display plane
(DRM PRIME, `videoplayer.useprimerenderer=0`) and the GPU is a Mali-450 with
the vendor libmali.

- `0001-drmprime-keep-gem-handles`: keep the GEM handles of the decoder's
  PRIME buffers across frames. Decoders recycle a fixed pool; re-importing
  every frame redid the IOMMU mapping and cache maintenance of the whole frame.
- `0002-limitguisize-any-mode`: `videoscreen.limitguisize` acts at any mode
  larger than the limit (upstream: only above 1080p), so the GPU draws a
  720p GUI that the display plane scales while video stays at 1080p.
- `0003-subtitle-redraw-only-on-change`: with video on its own plane, redraw
  the GUI layer only when the subtitle changes (upstream redrew it on every
  frame while a subtitle was on screen).
- `0004-v4l2m2m-reopen-instead-of-flush` (S905 only): on a seek, reopen
  `*_v4l2m2m` decoders instead of draining and flushing them. With Amlogic's
  vendor V4L2 decoder (`aml-vcodec-dec`) the flush left the decoder stalled:
  the picture froze after any seek (also reproduced with `ffmpeg -stream_loop`).

The same patches are used for RK322x (`kodi-rk322x`). Video decoding
(`libavcodec` with v4l2m2m DRM PRIME) comes from the `tvbox-gxl-kodi` package.

Build: Actions → `kodi.yml` (`check` compiles only the patched files, `deb`
the whole package), native arm64 runner with ccache. Output: `kodi-bin`
`.deb`; install it over Debian's and hold it (`apt-mark hold kodi-bin`).
