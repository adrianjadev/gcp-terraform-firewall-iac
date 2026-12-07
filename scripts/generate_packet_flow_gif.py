#!/usr/bin/env python3
"""Generate a looping multi-frame animated GIF (docs/packet-flow.gif) showing
GCP VPC Firewall Change Management with Terraform (Control & Data Plane)."""

from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

WIDTH, HEIGHT = 1040, 600
BG = "#0d1117"
PANEL = "#161b22"
CARD = "#1c2128"
BORDER = "#30363d"
BLUE = "#58a6ff"
AMBER = "#f59e0b"
GREEN = "#3fb950"
RED = "#f85149"
PURPLE = "#bc8cff"
TEXT = "#f0f6fc"
MUTED = "#8b949e"


def load_font(size: int, bold: bool = False):
    candidates = [
        "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf" if bold else "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf",
        "/System/Library/Fonts/Supplemental/Arial Bold.ttf" if bold else "/System/Library/Fonts/Supplemental/Arial.ttf",
        "/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf" if bold else "/usr/share/fonts/truetype/liberation/LiberationSans-Regular.ttf",
    ]
    for path in candidates:
        if Path(path).exists():
            return ImageFont.truetype(path, size)
    return ImageFont.load_default()


def lerp_path(points, t: float):
    """Interpolate a point along a polyline for t in [0, 1]."""
    segs = []
    total = 0.0
    for i in range(len(points) - 1):
        x0, y0 = points[i]
        x1, y1 = points[i + 1]
        d = ((x1 - x0) ** 2 + (y1 - y0) ** 2) ** 0.5
        segs.append((points[i], points[i + 1], d))
        total += d
    if total == 0:
        return points[0]
    target = max(0.0, min(1.0, t)) * total
    acc = 0.0
    for (x0, y0), (x1, y1), d in segs:
        if acc + d >= target and d > 0:
            local_t = (target - acc) / d
            return (x0 + (x1 - x0) * local_t, y0 + (y1 - y0) * local_t)
        acc += d
    return points[-1]


def draw_packet(draw: ImageDraw.ImageDraw, x: float, y: float, color: str, radius: int = 7):
    draw.ellipse((x - radius - 3, y - radius - 3, x + radius + 3, y + radius + 3), outline=color, width=2)
    draw.ellipse((x - radius, y - radius, x + radius, y + radius), fill=color)


def draw_card(draw, box, title, lines, outline=BORDER, fill=CARD, title_font=None, sub_font=None):
    draw.rounded_rectangle(box, radius=10, fill=fill, outline=outline, width=2)
    x0, y0, _, _ = box
    draw.text((x0 + 14, y0 + 12), title, fill=TEXT, font=title_font)
    for idx, line in enumerate(lines):
        draw.text((x0 + 14, y0 + 36 + idx * 18), line, fill=MUTED, font=sub_font)


def main():
    repo_root = Path(__file__).resolve().parent.parent
    out_path = repo_root / "docs" / "packet-flow.gif"
    out_path.parent.mkdir(parents=True, exist_ok=True)

    f_title = load_font(19, bold=True)
    f_sub = load_font(12, bold=False)
    f_banner = load_font(13, bold=True)
    f_card = load_font(13, bold=True)
    f_mono = load_font(11, bold=False)

    phases = [
        ("PHASE 1 / 4  |  Terraform Provisioning: Enable compute.googleapis.com & Create VPC + Baseline Firewall", BLUE),
        ("PHASE 2 / 4  |  Baseline Lab Traffic: source_tags=[\"web\"] Allowed on ICMP + TCP 80, 8080, 1000-2000", AMBER),
        ("PHASE 3 / 4  |  Declarative Change (terraform apply): In-Place Update -> TCP 443 + target_tags=[\"app-tier\"]", GREEN),
        ("PHASE 4 / 4  |  Enforcement & Audit: Untagged/Legacy Ports Dropped (65535) & Logged to Cloud Logging", PURPLE),
    ]

    frames_per_phase = 16
    frames = []

    p_cli_api = [(133, 228), (133, 372)]
    p_api_fw = [(224, 412), (468, 412), (468, 260), (496, 260)]
    p_base_in = [(444, 180), (496, 180)]
    p_base_out = [(746, 180), (808, 180)]
    p_hard_in = [(444, 216), (496, 216)]
    p_hard_out = [(746, 216), (808, 216)]
    p_deny_in = [(444, 336), (468, 336), (468, 316), (496, 316)]
    p_deny_out = [(746, 316), (808, 316)]
    p_log = [(620, 358), (620, 414)]

    for p_idx, (banner_text, banner_color) in enumerate(phases):
        for step in range(frames_per_phase):
            t = step / float(frames_per_phase - 1)
            img = Image.new("RGB", (WIDTH, HEIGHT), BG)
            draw = ImageDraw.Draw(img)

            # Header
            draw.text((26, 18), "GCP VPC Firewall Change Management — Terraform IaC", fill=TEXT, font=f_title)
            draw.text((26, 44), "Automated Control Plane Provisioning, In-Place Policy Hardening & Firewall Audit Logging", fill=MUTED, font=f_sub)

            # Phase indicator banner
            draw.rounded_rectangle((26, 68, WIDTH - 26, 102), radius=8, fill=PANEL, outline=banner_color, width=2)
            draw.text((40, 78), banner_text, fill=banner_color, font=f_banner)

            # Zones
            draw.rounded_rectangle((26, 118, 240, 520), radius=12, fill=PANEL, outline=BORDER, width=1)
            draw.text((40, 128), "IAC CONTROL PLANE", fill=BLUE, font=f_mono)

            draw.rounded_rectangle((264, 118, WIDTH - 26, 520), radius=12, fill="#121821", outline=BLUE, width=1)
            draw.text((280, 128), "GOOGLE CLOUD VPC: test-network-<suffix>", fill=BLUE, font=f_mono)

            # Static connectors (drawn underneath cards)
            draw.line(p_cli_api, fill="#264b73", width=2)
            draw.line(p_api_fw, fill="#264b73", width=2)
            draw.line(p_base_in, fill="#6e4b12", width=2)
            draw.line(p_base_out, fill="#6e4b12", width=2)
            draw.line(p_hard_in, fill="#1d5b2e", width=2)
            draw.line(p_hard_out, fill="#1d5b2e", width=2)
            draw.line(p_deny_in, fill="#6e2323", width=2)
            draw.line(p_deny_out, fill="#6e2323", width=2)
            draw.line(p_log, fill="#563b7a", width=2)

            # Control plane cards
            draw_card(draw, (42, 152, 224, 228), "Terraform CLI", ["init • plan • apply", "State Diff Engine"],
                      outline=BLUE if p_idx in (0, 2) else BORDER, fill="#132238", title_font=f_card, sub_font=f_mono)
            draw_card(draw, (42, 372, 224, 452), "Compute Engine API", ["compute.googleapis.com", "In-Place Firewall PATCH"],
                      outline=BLUE if p_idx in (0, 2) else BORDER, fill="#132238", title_font=f_card, sub_font=f_mono)

            # VPC source cards
            draw_card(draw, (282, 152, 444, 244), "Source VMs", ["source_tags: [\"web\"]", "Intra-VPC Workloads", "ICMP / HTTP / HTTPS"],
                      outline=AMBER if p_idx == 1 else (GREEN if p_idx == 2 else BORDER), title_font=f_card, sub_font=f_mono)
            draw_card(draw, (282, 290, 444, 382), "Untagged / Legacy", ["No \"web\" tag or", "Legacy TCP 80/8080", "Blocked after Change"],
                      outline=RED if p_idx == 3 else BORDER, fill="#261518", title_font=f_card, sub_font=f_mono)

            # Center Firewall Engine card
            fw_outline = GREEN if p_idx >= 2 else (AMBER if p_idx == 1 else BLUE)
            fw_lines = (
                ["test-firewall-<suffix>", "Priority: 1000 | INGRESS", "Phase 1: ICMP + 80,8080", "         + TCP 1000-2000"]
                if p_idx < 2
                else ["test-firewall-<suffix>", "Priority: 900 | INGRESS", "Phase 2: TCP 443 ONLY", "target_tags: [\"app-tier\"]"]
            )
            draw_card(draw, (496, 152, 746, 358), "VPC Firewall Policy Engine", fw_lines,
                      outline=fw_outline, fill="#14231d", title_font=f_card, sub_font=f_mono)

            # Target & Drop cards
            draw_card(draw, (808, 152, 996, 244), "Target Workloads", ["Tag: [\"app-tier\"]", "Stateful Return OK", "Least-Privilege Scope"],
                      outline=GREEN if p_idx == 2 else (AMBER if p_idx == 1 else BORDER), title_font=f_card, sub_font=f_mono)
            draw_card(draw, (808, 276, 996, 362), "Implicit Deny (65535)", ["Dropped at vSwitch", "Blocked before VM NIC"],
                      outline=RED if p_idx == 3 else BORDER, fill="#2c1619", title_font=f_card, sub_font=f_mono)

            # Cloud Logging card
            draw_card(draw, (496, 414, 996, 496), "Cloud Logging — Firewall Rules Logging",
                      ["compute.googleapis.com/firewall • INCLUDE_ALL_METADATA", "Captures rule_details & ALLOWED / DENIED dispositions"],
                      outline=PURPLE if p_idx >= 2 else BORDER, fill="#231934", title_font=f_card, sub_font=f_mono)

            # Phase-specific active paths & packets
            if p_idx == 0:
                draw.line(p_cli_api, fill=BLUE, width=3)
                draw.line(p_api_fw, fill=BLUE, width=3)
                x1, y1 = lerp_path(p_cli_api, t)
                x2, y2 = lerp_path(p_api_fw, (t + 0.25) % 1.0)
                draw_packet(draw, x1, y1, BLUE)
                draw_packet(draw, x2, y2, BLUE)
            elif p_idx == 1:
                draw.line(p_base_in, fill=AMBER, width=3)
                draw.line(p_base_out, fill=AMBER, width=3)
                x1, y1 = lerp_path(p_base_in, t)
                x2, y2 = lerp_path(p_base_out, (t + 0.35) % 1.0)
                draw_packet(draw, x1, y1, AMBER)
                draw_packet(draw, x2, y2, AMBER)
            elif p_idx == 2:
                draw.line(p_api_fw, fill=BLUE, width=2)
                draw.line(p_hard_in, fill=GREEN, width=3)
                draw.line(p_hard_out, fill=GREEN, width=3)
                draw.line(p_log, fill=PURPLE, width=2)
                xc, yc = lerp_path(p_api_fw, t)
                xh1, yh1 = lerp_path(p_hard_in, t)
                xh2, yh2 = lerp_path(p_hard_out, (t + 0.3) % 1.0)
                xl, yl = lerp_path(p_log, t)
                draw_packet(draw, xc, yc, BLUE, 6)
                draw_packet(draw, xh1, yh1, GREEN)
                draw_packet(draw, xh2, yh2, GREEN)
                draw_packet(draw, xl, yl, PURPLE, 6)
            else:
                draw.line(p_hard_in, fill=GREEN, width=2)
                draw.line(p_hard_out, fill=GREEN, width=2)
                draw.line(p_deny_in, fill=RED, width=3)
                draw.line(p_deny_out, fill=RED, width=3)
                draw.line(p_log, fill=PURPLE, width=3)
                xd1, yd1 = lerp_path(p_deny_in, t)
                xd2, yd2 = lerp_path(p_deny_out, (t + 0.35) % 1.0)
                xl, yl = lerp_path(p_log, t)
                xh, yh = lerp_path(p_hard_out, t)
                draw_packet(draw, xd1, yd1, RED)
                draw_packet(draw, xd2, yd2, RED)
                draw_packet(draw, xl, yl, PURPLE)
                draw_packet(draw, xh, yh, GREEN, 6)

            # Footer Legend
            draw.rounded_rectangle((26, 536, WIDTH - 26, 582), radius=8, fill=PANEL, outline=BORDER, width=1)
            legend = [
                (44, BLUE, "Terraform API"),
                (190, AMBER, "Baseline (ICMP/80/8080/1000-2000)"),
                (445, GREEN, "Hardened (TCP/443)"),
                (635, RED, "Implicit Deny Drop"),
                (815, PURPLE, "Firewall Audit Logs"),
            ]
            for lx, col, label in legend:
                draw.ellipse((lx, 553, lx + 12, 565), fill=col)
                draw.text((lx + 18, 552), label, fill=TEXT, font=f_mono)

            frames.append(img.convert("P", palette=Image.Palette.ADAPTIVE, colors=128))

    frames[0].save(
        out_path,
        save_all=True,
        append_images=frames[1:],
        duration=95,
        loop=0,
        optimize=True,
    )
    print(f"Generated animated GIF: {out_path} ({len(frames)} frames)")


if __name__ == "__main__":
    main()
