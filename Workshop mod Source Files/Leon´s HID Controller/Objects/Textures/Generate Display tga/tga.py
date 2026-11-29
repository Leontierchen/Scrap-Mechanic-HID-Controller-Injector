from pathlib import Path
from PIL import Image, ImageDraw

OUT_DIR = Path(
    r"C:\Users\leonn\AppData\Roaming\Axolot Games\Scrap Mechanic\User\User_76561198298965432\Mods\Leon´s HID Controller\Objects\Textures\Neuer Ordner"
)

COLS = 8            # 8 Frames nebeneinander (X) -> 8 * 256 = 2048 px
ROWS = 8            # 8 Frames untereinander (Y) -> 8 * 128 = 1024 px
TILE_W = 256        # Breite pro Frame in px
TILE_H = 128        # Höhe pro Frame in px -> Format 128:256 (Höhe:Breite)
SS = 2              # 2x Supersampling für glatte Kanten
TW = TILE_W * SS    # 512 Arbeitsbreite pro Kachel
TH = TILE_H * SS    # 256 Arbeitshöhe pro Kachel
ASPECT_X = 0.53     # Gleicht die 3D-Display-Streckung aus

# Farbpalette (RGB)
COL_BG = (14, 17, 23)
COL_BEZEL = (34, 40, 52)
COL_CORNER = (62, 74, 96)
COL_TRACK_BG = (22, 27, 37)
COL_TRACK_BORDER = (46, 55, 72)

COL_TICK_MINOR = (74, 86, 110)
COL_TICK_MAJOR = (145, 162, 192)
COL_ZERO_LINE = (225, 235, 250)

COL_CYAN_MAIN = (0, 185, 255)
COL_CYAN_LIGHT = (110, 228, 255)
COL_CYAN_TIP = (220, 248, 255)

COL_BTN_OFF_RING = (85, 94, 112)
COL_BTN_OFF_CAP = (52, 58, 70)
COL_BTN_OFF_ICON = (120, 130, 150)

COL_BTN_ON_GLOW = (0, 110, 220)
COL_BTN_ON_RING = (60, 205, 255)
COL_BTN_ON_CAP = (0, 155, 255)
COL_BTN_ON_ICON = (225, 248, 255)

# Mattes ASG: R = Specular (niedrig = matt), G = Gloss (gedämpft), B = Emissive
ASG_BASE = (8, 115, 0)
ASG_GLOW_SOFT = (12, 130, 110)
ASG_GLOW_BRIGHT = (16, 145, 245)


def make_tile_canvases() -> tuple[Image.Image, Image.Image, ImageDraw.ImageDraw, ImageDraw.ImageDraw]:
    t_dif = Image.new("RGB", (TW, TH), COL_BG)
    t_asg = Image.new("RGB", (TW, TH), ASG_BASE)
    d_dif = ImageDraw.Draw(t_dif)
    d_asg = ImageDraw.Draw(t_asg)

    m = 8
    d_dif.rounded_rectangle([m, m, TW - m, TH - m], radius=12, outline=COL_BEZEL, width=3)
    b_len = 18
    for x0, y0, dx, dy in [
        (m, m, 1, 1),
        (TW - m, m, -1, 1),
        (m, TH - m, 1, -1),
        (TW - m, TH - m, -1, -1),
    ]:
        d_dif.line([(x0, y0), (x0 + dx * b_len, y0)], fill=COL_CORNER, width=3)
        d_dif.line([(x0, y0), (x0, y0 + dy * b_len)], fill=COL_CORNER, width=3)

    return t_dif, t_asg, d_dif, d_asg


def draw_button_frame(is_on: bool) -> tuple[Image.Image, Image.Image]:
    t_dif, t_asg, d_dif, d_asg = make_tile_canvases()
    cx, cy = TW // 2, TH // 2

    def oval_box(ry: int) -> list[int]:
        rx = int(round(ry * ASPECT_X * 1.45))
        return [cx - rx, cy - ry, cx + rx, cy + ry]

    if is_on:
        d_dif.ellipse(oval_box(92), fill=COL_BTN_ON_GLOW)
        d_asg.ellipse(oval_box(92), fill=ASG_GLOW_SOFT)

    ring_col = COL_BTN_ON_RING if is_on else COL_BTN_OFF_RING
    d_dif.ellipse(oval_box(78), fill=ring_col)
    if is_on:
        d_asg.ellipse(oval_box(78), fill=ASG_GLOW_BRIGHT)

    d_dif.ellipse(oval_box(67), fill=COL_BG)
    d_asg.ellipse(oval_box(67), fill=ASG_BASE)

    cap_col = COL_BTN_ON_CAP if is_on else COL_BTN_OFF_CAP
    d_dif.ellipse(oval_box(58), fill=cap_col)
    if is_on:
        d_asg.ellipse(oval_box(58), fill=ASG_GLOW_BRIGHT)

    icon_col = COL_BTN_ON_ICON if is_on else COL_BTN_OFF_ICON
    sym_ry = 26
    sym_rx = int(round(sym_ry * ASPECT_X * 1.45))
    arc_box = [cx - sym_rx, cy - sym_ry, cx + sym_rx, cy + sym_ry]
    d_dif.arc(arc_box, start=-60, end=240, fill=icon_col, width=7)
    d_dif.line([(cx, cy - sym_ry - 4), (cx, cy - 4)], fill=icon_col, width=7)

    if is_on:
        d_asg.arc(arc_box, start=-60, end=240, fill=(20, 155, 255), width=7)
        d_asg.line([(cx, cy - sym_ry - 4), (cx, cy - 4)], fill=(20, 155, 255), width=7)

    return t_dif, t_asg


def draw_rounded_bar_fill(
    t_dif: Image.Image,
    t_asg: Image.Image,
    track_box: tuple[int, int, int, int],
    fill_x0: int,
    fill_x1: int,
    radius: int,
    tip_x: int | None = None,
):
    if fill_x1 <= fill_x0:
        return

    x0, y0, x1, y1 = track_box
    mask = Image.new("L", (TW, TH), 0)
    m_draw = ImageDraw.Draw(mask)
    m_draw.rounded_rectangle([x0, y0, x1, y1], radius=radius, fill=255)

    bar_dif = Image.new("RGB", (TW, TH), COL_BG)
    b_draw = ImageDraw.Draw(bar_dif)
    r_fill = min(radius, max(2, (fill_x1 - fill_x0) // 2))
    b_draw.rounded_rectangle([fill_x0, y0, fill_x1, y1], radius=r_fill, fill=COL_CYAN_MAIN)

    gloss_h = max(4, (y1 - y0) // 4)
    b_draw.rounded_rectangle(
        [fill_x0 + 2, y0 + 3, fill_x1 - 2, y0 + 3 + gloss_h],
        radius=max(2, r_fill // 2),
        fill=COL_CYAN_LIGHT,
    )

    if tip_x is not None:
        b_draw.rectangle([tip_x - 2, y0 + 2, tip_x + 2, y1 - 2], fill=COL_CYAN_TIP)

    clip_mask = Image.new("L", (TW, TH), 0)
    c_draw = ImageDraw.Draw(clip_mask)
    c_draw.rectangle([fill_x0, y0, fill_x1, y1], fill=255)

    final_mask = Image.composite(mask, Image.new("L", (TW, TH), 0), clip_mask)
    t_dif.paste(bar_dif, (0, 0), final_mask)

    glow_layer = Image.new("RGB", (TW, TH), ASG_GLOW_BRIGHT)
    t_asg.paste(glow_layer, (0, 0), final_mask)


def draw_unipolar_frame(ratio: float) -> tuple[Image.Image, Image.Image]:
    """Achse 0.0 -> 1.0 (füllt sich von links nach rechts)."""
    t_dif, t_asg, d_dif, d_asg = make_tile_canvases()

    bar_l, bar_r = 38, TW - 38
    bar_t, bar_b = 92, TH - 92
    radius = 16

    steps = 16
    for i in range(steps + 1):
        tx = int(round(bar_l + (bar_r - bar_l) * (i / steps)))
        is_major = (i % 4 == 0)
        is_mid = (i % 2 == 0)
        tick_len = 16 if is_major else (11 if is_mid else 7)
        tick_w = 3 if is_major else 2
        col = COL_TICK_MAJOR if is_major else COL_TICK_MINOR

        d_dif.line([(tx, bar_t - 7 - tick_len), (tx, bar_t - 7)], fill=col, width=tick_w)
        d_dif.line([(tx, bar_b + 7), (tx, bar_b + 7 + tick_len)], fill=col, width=tick_w)
        if is_major:
            d_asg.line([(tx, bar_t - 7 - tick_len), (tx, bar_t - 7)], fill=ASG_GLOW_SOFT, width=tick_w)
            d_asg.line([(tx, bar_b + 7), (tx, bar_b + 7 + tick_len)], fill=ASG_GLOW_SOFT, width=tick_w)

    d_dif.rounded_rectangle(
        [bar_l, bar_t, bar_r, bar_b],
        radius=radius,
        fill=COL_TRACK_BG,
        outline=COL_TRACK_BORDER,
        width=3,
    )

    inner_l, inner_r = bar_l + 3, bar_r - 3
    inner_t, inner_b = bar_t + 3, bar_b - 3
    fill_w = int(round((inner_r - inner_l) * max(0.0, min(1.0, ratio))))
    if fill_w > 0:
        end_x = inner_l + fill_w
        draw_rounded_bar_fill(
            t_dif,
            t_asg,
            (inner_l, inner_t, inner_r, inner_b),
            inner_l,
            end_x,
            radius=max(2, radius - 3),
            tip_x=end_x - 2 if fill_w > 8 else None,
        )

    d_dif.line([(bar_l, bar_t - 10), (bar_l, bar_b + 10)], fill=COL_ZERO_LINE, width=3)
    d_asg.line([(bar_l, bar_t - 10), (bar_l, bar_b + 10)], fill=ASG_GLOW_SOFT, width=3)

    return t_dif, t_asg


def draw_bipolar_frame(val: float) -> tuple[Image.Image, Image.Image]:
    """Achse -1.0 .. 0.0 .. +1.0 (wächst aus der Mitte nach links oder rechts)."""
    t_dif, t_asg, d_dif, d_asg = make_tile_canvases()

    bar_l, bar_r = 38, TW - 38
    bar_t, bar_b = 92, TH - 92
    mid_x = TW // 2
    radius = 16

    steps = 16
    for i in range(steps + 1):
        if i == steps // 2:
            continue
        tx = int(round(bar_l + (bar_r - bar_l) * (i / steps)))
        is_major = (i % 4 == 0)
        is_mid = (i % 2 == 0)
        tick_len = 16 if is_major else (11 if is_mid else 7)
        tick_w = 3 if is_major else 2
        col = COL_TICK_MAJOR if is_major else COL_TICK_MINOR

        d_dif.line([(tx, bar_t - 7 - tick_len), (tx, bar_t - 7)], fill=col, width=tick_w)
        d_dif.line([(tx, bar_b + 7), (tx, bar_b + 7 + tick_len)], fill=col, width=tick_w)
        if is_major:
            d_asg.line([(tx, bar_t - 7 - tick_len), (tx, bar_t - 7)], fill=ASG_GLOW_SOFT, width=tick_w)
            d_asg.line([(tx, bar_b + 7), (tx, bar_b + 7 + tick_len)], fill=ASG_GLOW_SOFT, width=tick_w)

    d_dif.rounded_rectangle(
        [bar_l, bar_t, bar_r, bar_b],
        radius=radius,
        fill=COL_TRACK_BG,
        outline=COL_TRACK_BORDER,
        width=3,
    )

    inner_l, inner_r = bar_l + 3, bar_r - 3
    inner_t, inner_b = bar_t + 3, bar_b - 3
    half_span = (inner_r - inner_l) // 2

    if val > 0.001:
        w = int(round(half_span * min(1.0, val)))
        if w > 0:
            draw_rounded_bar_fill(
                t_dif,
                t_asg,
                (inner_l, inner_t, inner_r, inner_b),
                mid_x,
                mid_x + w,
                radius=max(2, radius - 3),
                tip_x=mid_x + w - 2 if w > 8 else None,
            )
    elif val < -0.001:
        w = int(round(half_span * min(1.0, abs(val))))
        if w > 0:
            draw_rounded_bar_fill(
                t_dif,
                t_asg,
                (inner_l, inner_t, inner_r, inner_b),
                mid_x - w,
                mid_x,
                radius=max(2, radius - 3),
                tip_x=mid_x - w + 2 if w > 8 else None,
            )

    d_dif.line([(mid_x, bar_t - 18), (mid_x, bar_b + 18)], fill=COL_ZERO_LINE, width=4)
    d_asg.line([(mid_x, bar_t - 18), (mid_x, bar_b + 18)], fill=ASG_GLOW_BRIGHT, width=4)

    if abs(val) <= 0.001:
        cy = TH // 2
        rx = int(round(11 * ASPECT_X * 1.35))
        ry = 11
        diamond = [(mid_x, cy - ry), (mid_x + rx, cy), (mid_x, cy + ry), (mid_x - rx, cy)]
        d_dif.polygon(diamond, fill=COL_CYAN_LIGHT)
        d_asg.polygon(diamond, fill=ASG_GLOW_BRIGHT)

    return t_dif, t_asg


def draw_idle_frame() -> tuple[Image.Image, Image.Image]:
    """Frame 0: Standby-Ansicht."""
    t_dif, t_asg, d_dif, _ = make_tile_canvases()
    cx, cy = TW // 2, TH // 2
    for offset in (-36, 0, 36):
        rx = int(round(7 * ASPECT_X * 1.4))
        ry = 7
        d_dif.ellipse([cx + offset - rx, cy - ry, cx + offset + rx, cy + ry], fill=COL_CORNER)
    return t_dif, t_asg


def build_atlas():
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    total_w = COLS * TILE_W
    total_h = ROWS * TILE_H
    max_frames = COLS * ROWS  # 64 Frames (0..63)

    atlas_dif = Image.new("RGB", (total_w, total_h), COL_BG)
    atlas_asg = Image.new("RGB", (total_w, total_h), ASG_BASE)
    atlas_nor = Image.new("RGB", (total_w, total_h), (128, 128, 255))

    frames: list[tuple[Image.Image, Image.Image]] = []

    # Frame 0: Standby
    frames.append(draw_idle_frame())
    # Frames 1..2: Button OFF / ON
    frames.append(draw_button_frame(False))
    frames.append(draw_button_frame(True))
    # Frames 3..32: Unipolare Achse (0.0 .. 1.0, 30 Schritte)
    for step in range(30):
        frames.append(draw_unipolar_frame(step / 29.0))
    # Frames 33..63: Bipolare Achse (-1.0 .. 0.0 .. +1.0, 31 Schritte -> Frame 48 ist 0.0)
    for step in range(31):
        frames.append(draw_bipolar_frame((step - 15) / 15.0))

    for idx, (hi_dif, hi_asg) in enumerate(frames[:max_frames]):
        lo_dif = hi_dif.resize((TILE_W, TILE_H), Image.Resampling.LANCZOS)
        lo_asg = hi_asg.resize((TILE_W, TILE_H), Image.Resampling.LANCZOS)

        ox = (idx % COLS) * TILE_W
        oy = (idx // COLS) * TILE_H
        atlas_dif.paste(lo_dif, (ox, oy))
        atlas_asg.paste(lo_asg, (ox, oy))

    atlas_dif.save(OUT_DIR / "controller_display_atlas_dif.tga")
    atlas_asg.save(OUT_DIR / "controller_display_atlas_asg.tga")
    atlas_nor.save(OUT_DIR / "controller_display_atlas_nor.tga")
    atlas_dif.save(OUT_DIR / "controller_display_atlas_preview.png")
    print(f"Fertig! {min(len(frames), max_frames)} Frames ({total_w}x{total_h} px, Raster {COLS}x{ROWS}) gespeichert in: {OUT_DIR.resolve()}")


if __name__ == "__main__":
    build_atlas()