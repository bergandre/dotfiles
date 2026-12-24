"""4x photo upscale. usage: up.py model.safetensors out_dir in1 [in2 ...]  ->  out_dir/<stem>.png"""
import sys
from pathlib import Path

import numpy as np
import torch
from PIL import Image, ImageOps
from spandrel import ImageModelDescriptor, ModelLoader

TILE, OVERLAP = 256, 32  # tiles keep VRAM bounded, the overlap hides the seams

model = ModelLoader().load_from_file(sys.argv[1])
assert isinstance(model, ImageModelDescriptor)
model.cuda().eval()


@torch.no_grad()
def upscale(img):
    x = torch.from_numpy(np.array(img)).permute(2, 0, 1).float().div(255)[None].cuda()
    _, _, h, w = x.shape
    s = model.scale
    out = torch.zeros(1, 3, h * s, w * s, device="cuda")
    weight = torch.zeros_like(out)
    for y in range(0, h, TILE - OVERLAP):
        for z in range(0, w, TILE - OVERLAP):
            y0, x0 = min(y, max(h - TILE, 0)), min(z, max(w - TILE, 0))
            tile = x[:, :, y0 : y0 + TILE, x0 : x0 + TILE]
            box = (
                ...,
                slice(y0 * s, (y0 + tile.shape[2]) * s),
                slice(x0 * s, (x0 + tile.shape[3]) * s),
            )
            out[box] += model(tile)
            weight[box] += 1
    out = (out / weight).clamp(0, 1)[0].permute(1, 2, 0).mul(255).round().byte()
    return Image.fromarray(out.cpu().numpy())


out_dir = Path(sys.argv[2])
for f in map(Path, sys.argv[3:]):
    # some phone/camera photos are stored sideways with a rotation tag
    img = ImageOps.exif_transpose(Image.open(f)).convert("RGB")
    part = out_dir / f"{f.stem}.part"
    upscale(img).save(part, format="PNG")
    part.rename(out_dir / f"{f.stem}.png")  # only finished files count as cached
    print("done", f.stem, flush=True)
