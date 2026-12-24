#!/bin/bash
# One-time install of the photo upscaler: python env (~6 GB, torch) + HAT-L model (165 MB).
# Lives outside the repo and outside /tmp, so it survives reboots. Safe to re-run.
set -e
D="${XDG_DATA_HOME:-$HOME/.local/share}/wallpaper-upscale"
M=4xNomos8kHAT-L_otf
mkdir -p "$D"
[ -x "$D/venv/bin/python" ] || uv venv -q "$D/venv"
uv pip install -q -p "$D/venv" torch torchvision spandrel pillow numpy
if [ ! -s "$D/$M.safetensors" ]; then
  # download under a temporary name: an interrupted download must not look finished
  curl -sfL -o "$D/$M.part" "https://github.com/Phhofm/models/releases/download/$M/$M.safetensors"
  mv "$D/$M.part" "$D/$M.safetensors"
fi
"$D/venv/bin/python" -c 'import torch, spandrel; assert torch.cuda.is_available(), "no CUDA"; print("ready:", torch.__version__, torch.cuda.get_device_name())'
