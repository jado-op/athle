#!/usr/bin/env python3
"""Cut each raw recording to its flow (the flow writes when its taps start and end) without
re-encoding the picture at a lower size: the master is ProRes 422 HQ at the simulator's native
1320 × 2868, constant 60 fps; the raw simctl file is kept next to it.

    python3 marketing/trim.py <ATHLE-Marketing-Assets> v01
"""
import datetime, json, pathlib, shutil, subprocess, sys

out = pathlib.Path(sys.argv[1]); version = sys.argv[2]
if not shutil.which("ffmpeg"):
    sys.exit("ffmpeg not found (brew install ffmpeg) — raw recordings kept as they are")
# Target lengths from the brief; a flow may run a little longer and is cut to this. The simulator writes a frame only
# when the screen changes, so a still ending would come out short: tpad holds the last real frame to the end.
LENGTH = {"WHY": 8.0, "TWIN": 5.0, "HOWTO": 12.0, "CAMPUS": 22.0}
for raw in sorted((out / "recordings").glob("REC-*_alex_*.raw.mov")):
    name = raw.name.split("_")[0][4:]
    flow = {"WHY": "Why", "TWIN": "Twin", "HOWTO": "HowTo", "CAMPUS": "Campus"}[name]
    times = out / "_source" / f"rec-{flow}.json"
    if not times.exists():
        print(f"  ! {raw.name}: no flow times, left untrimmed"); continue
    t = json.loads(times.read_text())
    tag = subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format_tags=creation_time", "-of", "csv=p=0", str(raw)],
                         capture_output=True, text=True).stdout.strip()
    if not tag:
        print(f"  ! {raw.name}: no creation time, left untrimmed"); continue
    zero = datetime.datetime.fromisoformat(tag.replace("Z", "+00:00")).timestamp()
    begin = max(0.0, t["start"] - zero - 0.2)
    length = min(LENGTH[name], t["end"] - t["start"] + 0.4)
    master = out / "recordings" / f"REC-{name}_alex_{version}.mov"
    # Cut inside the filter graph, not with -ss: the simulator's h264 has out-of-order timestamps and an input seek
    # drops frames there (the cut came out seconds short).
    cut = (f"trim=start={begin:.3f},setpts=PTS-STARTPTS,fps=60,tpad=stop_mode=clone:stop_duration=6,"
           f"trim=duration={length:.3f},setpts=PTS-STARTPTS")
    subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", str(raw),
                    "-an", "-vf", cut, "-c:v", "prores_ks", "-profile:v", "3", "-pix_fmt", "yuv422p10le",
                    "-vendor", "apl0", str(master)], check=True)
    print(f"  {master.name}  {length:.1f} s  60 fps ProRes 422 HQ")
