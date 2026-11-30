#!/usr/bin/env bash
# Turns a clean voice recording into a 911 phone call (SuspiciousChestStudios).
# Narrow phone band, 8 kHz with log 8-bit crush (like mu-law telephony), heavy compression,
# light clipping and faint line hiss. Run from the project folder:
#   bash tools/phone.sh audio-src/Call2.mp3 media/call-2.ogg
# Strength knobs: band edges (400/3000), crush bits (8; lower is grittier), hiss amplitude (0.004).
set -euo pipefail
in="$1"; out="$2"
ffmpeg -v error -y -i "$in" -filter_complex "
[0:a]highpass=f=400,lowpass=f=3000,aresample=8000,
acrusher=bits=8:mode=log:aa=1:samples=1,
acompressor=threshold=-26dB:ratio=6:attack=3:release=60:makeup=4,
asoftclip=type=tanh,highpass=f=350,lowpass=f=3200,aresample=44100[v];
anoisesrc=color=pink:amplitude=0.004:sample_rate=44100,highpass=f=400,lowpass=f=3000[n];
[v][n]amix=inputs=2:duration=first:normalize=0,loudnorm=I=-16:TP=-1.5:LRA=7" \
	-ar 44100 -ac 1 -c:a libvorbis -q:a 5 "$out"
