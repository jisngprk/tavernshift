# Rebuild the local slideshow

Screenshots were captured with cached headless Chromium from the real local
gnodev Content/Actions pages and `frontend/index.html`. The local chain used
an isolated temporary home and unused loopback ports. No startup output was
saved. Capture exited 0, Content/Actions HTTP 200, temporary-home count after
cleanup 0. Simulator final state: 1 agent, 1 done, 3000 earned, 700 tipped,
score 200; these values describe browser state only.

With Python/Pillow and ffmpeg installed, from the repository root:

```bash
python3 demo/build_slides.py
ffmpeg -hide_banner -loglevel error -y -f concat -safe 0 \
  -i demo/slideshow.txt -vf fps=1,tpad=stop_mode=clone:stop_duration=2 -frames:v 72 -c:v libx264 -threads 1 \
  -preset ultrafast -crf 22 -pix_fmt yuv420p -movflags +faststart \
  demo/tavernshift-demo.mp4
ffprobe -v error -show_entries stream=codec_name,width,height,r_frame_rate \
  -show_entries format=duration -of json demo/tavernshift-demo.mp4
```

The captions and persistent classification labels are rasterized into each
slide, so they are burned into the MP4. Six shots × 12 seconds = 72 seconds.
No audio track is included. See NARRATION.md for the exact script and limits.

The fps filter and final-frame padding supply exactly 72 frames at 1 fps.
This avoids the concat/output-rate conversion ending one frame short.
