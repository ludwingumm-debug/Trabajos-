#!/bin/bash
# Join the 12 chunks losslessly, then make the delivery file (H.264, yuv420p, faststart).
set -e
cd "$(dirname "$0")/out"
for i in $(seq -w 0 11); do echo "file 'part$i.mp4'"; done > list.txt
ffmpeg -y -loglevel error -f concat -safe 0 -i list.txt -c copy master.mp4
ffmpeg -y -loglevel error -i master.mp4 -c:v libx264 -preset slow -crf 20 -tune grain -pix_fmt yuv420p -movflags +faststart -r 24 final.mp4
ffprobe -v error -show_entries format=duration,size:stream=width,height,r_frame_rate,nb_frames -of compact final.mp4
