#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
"${BLENDER:-/Applications/Blender.app/Contents/MacOS/Blender}" --background --factory-startup --python-exit-code 1 --python art/blender/journal.py -- "$@"
