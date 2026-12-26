#!/bin/bash
# Retain the original Sound sessions locally. Only compressed in-game audio and
# the small effect clips are needed to run Pilgrims or rebuild it with Bob.
set -eu
cd "$(dirname "$0")/.."
src=${1:-.tools/audio}
dst=assets/sound
mkdir -p "$dst"
music() {
    ffmpeg -loglevel error -y -i "$src/$1.wav" -af "$2" -ar 44100 "$src/$1-mix.wav"
    oggenc -Q -q 4 -s 11 -o "$dst/$1.ogg" "$src/$1-mix.wav"
}
ambience() {
    # Overlap the head with the tail. The join wraps into the very next sample.
    local end=$(($2+3))
    local fx=${3:-volume=32dB,highpass=f=70}
    ffmpeg -loglevel error -y -ss "${4:-0}" -i "$src/$1.wav" -filter_complex \
    "[0:a]${fx},asplit=2[a][b];[a]atrim=3:$end,asetpts=PTS-STARTPTS[c];[b]atrim=0:3,asetpts=PTS-STARTPTS[d];[c][d]acrossfade=d=3:c1=qsin:c2=qsin[m]" \
    -map '[m]' -ar 32000 "$src/$1-mix.wav"
    oggenc -Q -q 3 -s 17 -o "$dst/$1.ogg" "$src/$1-mix.wav"
}
effect(){
    ffmpeg -loglevel error -y -ss "$2" -i "$src/$1.wav" -t "$3" -ac 1 -ar 32000 -af "volume=${4}dB" "$dst/$1.wav"
}
music pilgrims 'afade=t=out:st=91:d=9'
music snow 'volume=-1dB'
music thaw 'volume=2dB,afade=t=out:st=113:d=9'
music kiln 'volume=1.5dB,afade=t=out:st=121:d=8'
music ferry 'volume=2dB'
music vigil 'volume=10dB,afade=t=out:st=103:d=8'
ambience grove 36
ambience wind 38
limit='alimiter=limit=0.27:attack=6:release=115:level=0:latency=1'
ambience river 42 'highpass=f=86,volume=6dB'
ambience rainfall 40 "highpass=f=80,volume=18dB,$limit"
ambience hearth 35 "highpass=f=74,volume=22dB,$limit"
ambience carpenter 43 "highpass=f=90,volume=15dB,$limit"
ambience hooves 26 "highpass=f=60,volume=11dB,$limit" 3
effect tick 0.037 0.12 -4
effect mallet 0.045 1.1 -2
effect turn 0.17 0.59 0
effect chime 0 4.2 18
effect purse 0.515 0.76 6
for name in pilgrims snow thaw kiln ferry vigil grove wind river rainfall hearth carpenter hooves tick mallet turn chime purse; do
    case $name in
        pilgrims|snow|thaw|kiln|ferry|vigil) type=ogg; loop=0;;
        grove|wind|river|rainfall|hearth|carpenter|hooves) type=ogg; loop=1;;
        *) type=wav; loop=0;;
    esac
    printf 'sound: "/assets/sound/%s.%s"\nlooping: %s\nloopcount: 0\ngain: 1.0\n' "$name" "$type" "$loop" > "$dst/$name.sound"
done
