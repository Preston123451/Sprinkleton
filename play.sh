#!/bin/sh
# Launch Sprinkleton
cd "$(dirname "$0")" && exec godot --path . "$@"
