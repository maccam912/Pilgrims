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
    ffmpeg -loglevel error -y -i "$src/$1.wav" -filter_complex \
    "[0:a]volume=32dB,highpass=f=70,asplit=2[a][b];[a]atrim=3:$end,asetpts=PTS-STARTPTS[c];[b]atrim=0:3,asetpts=PTS-STARTPTS[d];[c][d]acrossfade=d=3:c1=qsin:c2=qsin[m]" \
    -map '[m]' -ar 32000 "$src/$1-mix.wav"
    oggenc -Q -q 3 -s 17 -o "$dst/$1.ogg" "$src/$1-mix.wav"
}
effect(){
    ffmpeg -loglevel error -y -ss "$2" -i "$src/$1.wav" -t "$3" -ac 1 -ar 32000 -af "volume=${4}dB" "$dst/$1.wav"
}
music pilgrims 'afade=t=out:st=91:d=9'
music snow 'volume=-1dB'
ambience grove 36
ambience wind 38
effect tick 0.037 0.12 -4
effect mallet 0.045 1.1 -2
effect turn 0.17 0.59 0
effect chime 0 4.2 18
effect purse 0.515 0.76 6
for name in pilgrims snow grove wind tick mallet turn chime purse; do
    case $name in
        pilgrims|snow) type=ogg; loop=0;;
        grove|wind) type=ogg; loop=1;;
        *) type=wav; loop=0;;
    esac
    printf 'sound: "/assets/sound/%s.%s"\nlooping: %s\nloopcount: 0\ngain: 1.0\n' "$name" "$type" "$loop" > "$dst/$name.sound"
done
