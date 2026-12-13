#!/usr/bin/env bash
# Kept so tools/blendini/blendini.sh still works: the workshop itself lives in tools/gametools/blendini.
exec "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../gametools/blendini/blendini.sh" "$@"
