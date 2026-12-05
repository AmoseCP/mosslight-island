#!/bin/sh
set -eu
cd "$(dirname "$0")"
exec ./MosslightIsland.x86_64 "$@"
