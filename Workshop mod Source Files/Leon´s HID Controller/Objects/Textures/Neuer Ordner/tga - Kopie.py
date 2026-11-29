from pathlib import Path
from PIL import Image, ImageDraw

# Zielordner anpassen (z. B. Path(r"...\DeinModOrdner\Objects\Textures"))
OUT_DIR = Path("C:\\Users\\leonn\\AppData\\Roaming\\Axolot Games\\Scrap Mechanic\\User\\User_76561198298965432\Mods\\Leon´s HID Controller\\Objects\\Textures\\Neuer Ordner\\")

GRID = 8
TILE = 256          # 256x256 px pro Frame -> 2048x2048 Gesamtbild
SS = 2              # 2x Supersampling für glatte Kanten (Anti-Aliasing)
T = TILE * SS       # 512x512 Arbeitsfläche pro Kachel
ASPECT_X = 0.53     # Gleicht die 1.9:1-Streckung des 3D-Displays aus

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

# ASG-Werte: R = Specular, G = Gloss, B = Emissive (Leuchtkraft im Spiel)
ASG_BASE = (22, 170, 0)
ASG_GLOW_SOFT = (28, 190, 110)
ASG_GLOW_BRIGHT = (35, 210, 245)


def make_tile_canvases() -> tuple[Image.Image, Image.Image, ImageDraw.ImageDraw, ImageDraw.ImageDraw]:
    t_dif = Image.new("RGB", (T, T), COL_BG)
    t_asg = Image.new("RGB", (T, T), ASG_BASE)
    d_dif = ImageDraw.Draw(t_dif)
    d_asg = ImageDraw.Draw(t_asg)

    # Dezenter HUD-Rahmen + Eck-Markierungen
    m = 14
    d_dif.rounded_rectangle([m, m, T - m, T - m], radius=18, outline=COL_BEZEL, width=3)
    b_len = 26
    for x0, y0, dx, dy in [
        (m, m, 1, 1),
        (T - m, m, -1, 1),
        (m, T - m, 1, -1),
        (T - m, T - m, -1, -1),
    ]:
        d_dif.line([(x0, y0), (x0 + dx * b_len, y0)], fill=COL_CORNER, width=4)
        d_dif.line([(x0, y0), (x0, y0 + dy * b_len)], fill=COL_CORNER, width=4)

    return t_dif, t_asg, d_dif, d_asg


def draw_button_frame(is_on: bool) -> tuple[Image.Image, Image.Image]:
    t_dif, t_asg, d_dif, d_asg = make_tile_canvases()
    cx, cy = T // 2, T // 2

    def oval_box(ry: int) -> list[int]:
        rx = int(round(ry * ASPECT_X))
        return [cx - rx, cy - ry, cx + rx, cy + ry]

    if is_on:
        # Weicher äußerer Leuchtring
        d_dif.ellipse(oval_box(168), fill=COL_BTN_ON_GLOW)
        d_asg.ellipse(oval_box(168), fill=ASG_GLOW_SOFT)

    # Äußerer Metall-/Leuchtring
    ring_col = COL_BTN_ON_RING if is_on else COL_BTN_OFF_RING
    d_dif.ellipse(oval_box(144), fill=ring_col)
    if is_on:
        d_asg.ellipse(oval_box(144), fill=ASG_GLOW_BRIGHT)

    # Dunkler Trennspalt
    d_dif.ellipse(oval_box(126), fill=COL_BG)
    d_asg.ellipse(oval_box(126), fill=ASG_BASE)

    # Innere Button-Kappe
    cap_col = COL_BTN_ON_CAP if is_on else COL_BTN_OFF_CAP
    d_dif.ellipse(oval_box(112), fill=cap_col)
    if is_on:
        d_asg.ellipse(oval_box(112), fill=ASG_GLOW_BRIGHT)

    # Modernes Power-/Trigger-Symbol in der Mitte
    icon_col = COL_BTN_ON_ICON if is_on else COL_BTN_OFF_ICON
    sym_ry = 52
    sym_rx = int(round(sym_ry * ASPECT_X))
    arc_box = [cx - sym_rx, cy - sym_ry, cx + sym_rx, cy + sym_ry]
    d_dif.arc(arc_box, start=-60, end=240, fill=icon_col, width=10)
    d_dif.line([(cx, cy - sym_ry - 8), (cx, cy - 8)], fill=icon_col, width=10)

    if is_on:
        d_asg.arc(arc_box, start=-60, end=240, fill=(40, 220, 255), width=10)
        d_asg.line([(cx, cy - sym_ry - 8), (cx, cy - 8)], fill=(40, 220, 255), width=10)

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
    """Zeichnet einen abgerundeten Balken sauber innerhalb der Track-Form ohne Artefakte."""
    if fill_x1 <= fill_x0:
        return

    x0, y0, x1, y1 = track_box
    mask = Image.new("L", (T, T), 0)
    m_draw = ImageDraw.Draw(mask)
    m_draw.rounded_rectangle([x0, y0, x1, y1], radius=radius, fill=255)

    # Balken-Layer mit oberer Glanzkante
    bar_dif = Image.new("RGB", (T, T), COL_BG)
    b_draw = ImageDraw.Draw(bar_dif)
    r_fill = min(radius, max(2, (fill_x1 - fill_x0) // 2))
    b_draw.rounded_rectangle([fill_x0, y0, fill_x1, y1], radius=r_fill, fill=COL_CYAN_MAIN)

    # Helle Glanzlinie im oberen Drittel des Balkens
    gloss_h = max(6, (y1 - y0) // 4)
    b_draw.rounded_rectangle(
        [fill_x0 + 2, y0 + 4, fill_x1 - 2, y0 + 4 + gloss_h],
        radius=max(2, r_fill // 2),
        fill=COL_CYAN_LIGHT,
    )

    if tip_x is not None:
        b_draw.rectangle([tip_x - 2, y0 + 2, tip_x + 2, y1 - 2], fill=COL_CYAN_TIP)

    # Clip-Maske auf aktiven X-Bereich begrenzen
    clip_mask = Image.new("L", (T, T), 0)
    c_draw = ImageDraw.Draw(clip_mask)
    c_draw.rectangle([fill_x0, y0, fill_x1, y1], fill=255)

    final_mask = Image.composite(mask, Image.new("L", (T, T), 0), clip_mask)
    t_dif.paste(bar_dif, (0, 0), final_mask)

    glow_layer = Image.new("RGB", (T, T), ASG_GLOW_BRIGHT)
    t_asg.paste(glow_layer, (0, 0), final_mask)


def draw_unipolar_frame(ratio: float) -> tuple[Image.Image, Image.Image]:
    """Achse 0.0 -> 1.0 (füllt sich von links nach rechts)."""
    t_dif, t_asg, d_dif, d_asg = make_tile_canvases()

    bar_l, bar_r = 46, T - 46
    bar_t, bar_b = 196, T - 196
    radius = 22

    # Skalenstriche oben und unten (0%, 25%, 50%, 75%, 100% + Zwischenstriche)
    steps = 8
    for i in range(steps + 1):
        tx = int(round(bar_l + (bar_r - bar_l) * (i / steps)))
        is_major = (i % 2 == 0)
        tick_len = 22 if is_major else 12
        tick_w = 4 if is_major else 3
        col = COL_TICK_MAJOR if is_major else COL_TICK_MINOR

        d_dif.line([(tx, bar_t - 10 - tick_len), (tx, bar_t - 10)], fill=col, width=tick_w)
        d_dif.line([(tx, bar_b + 10), (tx, bar_b + 10 + tick_len)], fill=col, width=tick_w)
        if is_major:
            d_asg.line([(tx, bar_t - 10 - tick_len), (tx, bar_t - 10)], fill=ASG_GLOW_SOFT, width=tick_w)
            d_asg.line([(tx, bar_b + 10), (tx, bar_b + 10 + tick_len)], fill=ASG_GLOW_SOFT, width=tick_w)

    # Track-Hintergrund
    d_dif.rounded_rectangle(
        [bar_l, bar_t, bar_r, bar_b],
        radius=radius,
        fill=COL_TRACK_BG,
        outline=COL_TRACK_BORDER,
        width=4,
    )

    # Füllung von links nach rechts
    inner_l, inner_r = bar_l + 4, bar_r - 4
    inner_t, inner_b = bar_t + 4, bar_b - 4
    fill_w = int(round((inner_r - inner_l) * max(0.0, min(1.0, ratio))))
    if fill_w > 0:
        end_x = inner_l + fill_w
        draw_rounded_bar_fill(
            t_dif,
            t_asg,
            (inner_l, inner_t, inner_r, inner_b),
            inner_l,
            end_x,
            radius=radius - 4,
            tip_x=end_x - 2 if fill_w > 8 else None,
        )

    # Start-Kante links hervorheben
    d_dif.line([(bar_l, bar_t - 14), (bar_l, bar_b + 14)], fill=COL_ZERO_LINE, width=4)
    d_asg.line([(bar_l, bar_t - 14), (bar_l, bar_b + 14)], fill=ASG_GLOW_SOFT, width=4)

    return t_dif, t_asg


def draw_bipolar_frame(val: float) -> tuple[Image.Image, Image.Image]:
    """Achse -1.0 .. 0.0 .. +1.0 (wächst aus der Mitte nach links oder rechts)."""
    t_dif, t_asg, d_dif, d_asg = make_tile_canvases()

    bar_l, bar_r = 46, T - 46
    bar_t, bar_b = 196, T - 196
    mid_x = T // 2
    radius = 22

    # Symmetrische Skalenstriche (-100% bis +100%)
    steps = 8
    for i in range(steps + 1):
        if i == steps // 2:
            continue  # Mitte bekommt eigene Null-Linie
        tx = int(round(bar_l + (bar_r - bar_l) * (i / steps)))
        is_major = (i % 2 == 0)
        tick_len = 22 if is_major else 12
        tick_w = 4 if is_major else 3
        col = COL_TICK_MAJOR if is_major else COL_TICK_MINOR

        d_dif.line([(tx, bar_t - 10 - tick_len), (tx, bar_t - 10)], fill=col, width=tick_w)
        d_dif.line([(tx, bar_b + 10), (tx, bar_b + 10 + tick_len)], fill=col, width=tick_w)
        if is_major:
            d_asg.line([(tx, bar_t - 10 - tick_len), (tx, bar_t - 10)], fill=ASG_GLOW_SOFT, width=tick_w)
            d_asg.line([(tx, bar_b + 10), (tx, bar_b + 10 + tick_len)], fill=ASG_GLOW_SOFT, width=tick_w)

    # Track-Hintergrund
    d_dif.rounded_rectangle(
        [bar_l, bar_t, bar_r, bar_b],
        radius=radius,
        fill=COL_TRACK_BG,
        outline=COL_TRACK_BORDER,
        width=4,
    )

    inner_l, inner_r = bar_l + 4, bar_r - 4
    inner_t, inner_b = bar_t + 4, bar_b - 4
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
                radius=radius - 4,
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
                radius=radius - 4,
                tip_x=mid_x - w + 2 if w > 8 else None,
            )

    # Prominente Nullpunkt-Linie in der Mitte
    d_dif.line([(mid_x, bar_t - 26), (mid_x, bar_b + 26)], fill=COL_ZERO_LINE, width=5)
    d_asg.line([(mid_x, bar_t - 26), (mid_x, bar_b + 26)], fill=ASG_GLOW_BRIGHT, width=5)

    # Bei exakter Mittelstellung (0.0) kleines Leucht-Rautensymbol auf der Null-Linie
    if abs(val) <= 0.001:
        cy = T // 2
        rx = int(round(16 * ASPECT_X))
        ry = 16
        diamond = [(mid_x, cy - ry), (mid_x + rx, cy), (mid_x, cy + ry), (mid_x - rx, cy)]
        d_dif.polygon(diamond, fill=COL_CYAN_LIGHT)
        d_asg.polygon(diamond, fill=ASG_GLOW_BRIGHT)

    return t_dif, t_asg


def draw_idle_frame() -> tuple[Image.Image, Image.Image]:
    """Frame 0: Standby-Ansicht."""
    t_dif, t_asg, d_dif, d_asg = make_tile_canvases()
    cx, cy = T // 2, T // 2
    for offset in (-42, 0, 42):
        rx = int(round(10 * ASPECT_X))
        ry = 10
        d_dif.ellipse([cx + offset - rx, cy - ry, cx + offset + rx, cy + ry], fill=COL_CORNER)
    return t_dif, t_asg


def build_atlas():
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    size = GRID * TILE

    atlas_dif = Image.new("RGB", (size, size), COL_BG)
    atlas_asg = Image.new("RGB", (size, size), ASG_BASE)
    atlas_nor = Image.new("RGB", (size, size), (128, 128, 255))

    frames: list[tuple[Image.Image, Image.Image]] = []

    # Frame 0: Standby
    frames.append(draw_idle_frame())
    # Frame 1 & 2: Button 0 (Grau) & Button 1 (Blau)
    frames.append(draw_button_frame(False))
    frames.append(draw_button_frame(True))
    # Frames 3..32: Unipolare Achse (0.0 .. 1.0)
    for step in range(30):
        frames.append(draw_unipolar_frame(step / 29.0))
    # Frames 33..63: Bipolare Achse (-1.0 .. 0.0 .. +1.0, Frame 48 = 0.0)
    for step in range(31):
        frames.append(draw_bipolar_frame((step - 15) / 15.0))

    for idx, (hi_dif, hi_asg) in enumerate(frames):
        lo_dif = hi_dif.resize((TILE, TILE), Image.Resampling.LANCZOS)
        lo_asg = hi_asg.resize((TILE, TILE), Image.Resampling.LANCZOS)

        ox = (idx % GRID) * TILE
        oy = (idx // GRID) * TILE
        atlas_dif.paste(lo_dif, (ox, oy))
        atlas_asg.paste(lo_asg, (ox, oy))

    atlas_dif.save(OUT_DIR / "controller_display_atlas_dif.tga")
    atlas_asg.save(OUT_DIR / "controller_display_atlas_asg.tga")
    atlas_nor.save(OUT_DIR / "controller_display_atlas_nor.tga")
    atlas_dif.save(OUT_DIR / "controller_display_atlas_preview.png")
    print(f"Fertig! 64 Frames ({size}x{size} px) gespeichert in: {OUT_DIR.resolve()}")


if __name__ == "__main__":
    build_atlas()