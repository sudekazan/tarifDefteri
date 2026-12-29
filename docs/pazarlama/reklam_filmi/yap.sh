#!/bin/bash
# Reklam filmlerini üretir: ./yap.sh          (hepsi)
#                          ./yap.sh defter   (yalnızca biri)
cd "$(dirname "$0")" && exec node --experimental-websocket yap.mjs "$@"
