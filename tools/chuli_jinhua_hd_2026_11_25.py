# -*- coding: utf-8 -*-
"""图鉴进化静态图替换（2026-11-25 HD 包）：jinhua_hd → assets/sucai/jinhua/<id>.png。

背景：图鉴「进化」分类卡 / 进化三选一弹窗 / 进化兜底单帧读 JinHua.tie_tu
（assets/sucai/jinhua/<id>.png，旧画风格）。用户要求把图鉴里的进化图换成新 HD 交付图；
进化「6 帧游动动画」由另一侧按 rig 管线制作中，本脚本不动 _6zhen 横条与 tres。

处理：源图为真透明 PNG、全部朝右（已逐张目检确认，无需镜像）——
裁 alpha>8 包围盒 → 内容高缩到 108（与旧静态约定一致）→ alpha≤8 归零（对齐
Godot get_used_rect 口径）→ 紧画布保存；sucai 与 sucai_classic 字节一致。
跳过：e3_3 三张（铜眼鱼系，鱼种已删，data/jinhua 无对应槽位）。
用法：python -I tools/chuli_jinhua_hd_2026_11_25.py   （幂等可重跑）
"""

from __future__ import annotations

import io
import re
import sys
from pathlib import Path

import numpy as np
from PIL import Image

try:
    sys.stdout.reconfigure(encoding="utf-8", errors="replace")
except Exception:
    pass

GEN = Path(__file__).resolve().parents[1]
YUAN = GEN / "assets" / "sucai" / "shenhai_yu" / "jinhua_hd"
SUCAI = GEN / "assets" / "sucai" / "jinhua"
JINGDIAN = GEN / "assets" / "sucai_classic" / "jinhua"
DU_TIAN = GEN / "data" / "jinhua"

NEI_RONG_GAO = 108
ALPHA_BBOX = 8


def load_rgba(path: Path) -> np.ndarray:
    return np.asarray(Image.open(path).convert("RGBA")).copy()


def save_png(rgba: np.ndarray, path: Path, same_bytes: Path | None = None) -> None:
    out = rgba.copy()
    out[..., 3][out[..., 3] <= ALPHA_BBOX] = 0
    buf = io.BytesIO()
    Image.fromarray(out, "RGBA").save(buf, format="PNG", optimize=True, compress_level=9)
    data = buf.getvalue()
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(data)
    if same_bytes is not None:
        same_bytes.parent.mkdir(parents=True, exist_ok=True)
        same_bytes.write_bytes(data)


def main() -> None:
    shu, tiao_guo = 0, []
    for p in sorted(YUAN.glob("*.png")):
        m = re.match(r"^e\d_\d_(.+)\.png$", p.name)
        assert m, f"文件名不合约定：{p.name}"
        fid = m.group(1)
        if not (DU_TIAN / f"{fid}.tres").exists():
            tiao_guo.append(fid)
            continue
        rgba = load_rgba(p)
        al = rgba[..., 3]
        ys, xs = np.where(al > ALPHA_BBOX)
        assert len(xs) > 0, f"{fid}: 无内容"
        crop = rgba[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
        nw = max(1, round(crop.shape[1] * NEI_RONG_GAO / crop.shape[0]))
        small = crop
        if (nw, NEI_RONG_GAO) != (crop.shape[1], crop.shape[0]):
            f = rgba.astype(np.float32)
            a = f[..., 3:4] / 255.0
            pre = f.copy()
            pre[..., :3] *= a
            im = Image.fromarray(pre.round().clip(0, 255).astype(np.uint8), "RGBA")
            im = im.resize((nw, NEI_RONG_GAO), Image.LANCZOS)
            arr = np.asarray(im).astype(np.float32)
            a2 = arr[..., 3:4] / 255.0
            rgb = np.clip(arr[..., :3] / np.maximum(a2, 1.0 / 255.0), 0.0, 255.0)
            small = np.dstack([rgb, arr[..., 3]]).round().clip(0, 255).astype(np.uint8)
        save_png(small, SUCAI / f"{fid}.png", JINGDIAN / f"{fid}.png")
        # 验收：RGBA、有透明有不透明、尺寸正确、双画风字节一致
        for base in (SUCAI, JINGDIAN):
            with Image.open(base / f"{fid}.png") as im:
                assert im.mode == "RGBA" and im.size == (nw, NEI_RONG_GAO), f"{fid} 验收失败"
                aa = np.asarray(im.convert("RGBA"))[..., 3]
                assert aa.min() == 0 and aa.max() == 255 and (aa > 0).any(), f"{fid} alpha 异常"
        shu += 1
        print(f"  {fid}: {nw}x{NEI_RONG_GAO}")
    print(f"\n替换 {shu} 张进化静态（双画风字节一致）；跳过 {len(tiao_guo)} 张无槽位：{tiao_guo}")
    print("注：进化 6 帧游动（_6zhen）与 tres 未动，等另一侧 rig 动画接管。")


if __name__ == "__main__":
    main()
