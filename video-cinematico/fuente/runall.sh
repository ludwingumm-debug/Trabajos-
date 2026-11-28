#!/bin/bash
cd "$(dirname "$0")"
echo "start $(date +%s%3N)" > out/meta.txt
seq 0 11 | xargs -P4 -I{} sh -c 'f0=$(({}*90)); f1=$((({}+1)*90)); node render.js video $f0 $f1 out/part$(printf %02d {}).mp4 > out/log{}.txt 2>&1 || echo "chunk {} FAILED" >> out/meta.txt'
echo "done $(date +%s%3N)" >> out/meta.txt
