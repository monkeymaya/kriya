#!/usr/bin/env python3
"""Generate the KiCad schematic of the kriya mainboard.

Writes, next to this script:
  kriya_mainboard.kicad_sch   the schematic (KiCad 7 format; opens in 7, 8 and 9)
  kriya_mainboard.kicad_pro   project file, so KiCad opens it as a project
  kriya.kicad_sym             custom symbols: ESP32 DevKit (30-pin) and GY-521
  sym-lib-table               makes the "kriya" library available to the project

The circuit matches the Kriya Mainboard Build Guide: four AO3400 low-side
motor channels (10k gate pulldown, 1N4007 across each motor), a 470 uF bulk
capacitor on the bench supply input, the ESP32 on USB power and the MPU-6050
on I2C. Standard parts are copied from KiCad's own libraries
(/usr/share/kicad/symbols), so the schematic doesn't depend on them later.

Run:  python3 gen_mainboard.py
Check: Inspect > Electrical Rules Checker in KiCad (or `kicad-cli sch erc` in KiCad 8+)
"""

import json
import math
import os
import re
import uuid

HERE = os.path.dirname(os.path.abspath(__file__))
KICAD_SYMBOLS = "/usr/share/kicad/symbols"
NAME = "kriya_mainboard"
ROOT_UUID = str(uuid.uuid5(uuid.NAMESPACE_URL, "kriya/mainboard/root"))

# ---- S-expressions -----------------------------------------------------------

def tokenize(text):
    return re.findall(r'"(?:[^"\\]|\\.)*"|\(|\)|[^\s()"]+', text)


def parse(tokens, i=0):
    out = []
    while i < len(tokens):
        t = tokens[i]
        if t == "(":
            sub, i = parse(tokens, i + 1)
            out.append(sub)
        elif t == ")":
            return out, i + 1
        else:
            out.append(t)
            i += 1
    return out, i


def dump(x, indent=0):
    if not isinstance(x, list):
        return x
    pad = "  " * indent
    if all(not isinstance(e, list) for e in x) or len(str(x)) < 70:
        return "(" + " ".join(dump(e, 0) if isinstance(e, list) else e for e in x) + ")"
    head = []
    rest = []
    for e in x:
        (rest if rest or isinstance(e, list) else head).append(e)
    lines = ["(" + " ".join(head)]
    for e in rest:
        lines.append(pad + "  " + (dump(e, indent + 1) if isinstance(e, list) else e))
    return "\n".join(lines) + "\n" + pad + ")"


def q(s):
    return '"' + str(s).replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n") + '"'


def library_symbol(lib, name):
    """A symbol from KiCad's library, renamed "lib:name" for embedding."""
    with open(os.path.join(KICAD_SYMBOLS, lib + ".kicad_sym")) as f:
        tree, _ = parse(tokenize(f.read()))
    for node in tree[0]:
        if isinstance(node, list) and node[:2] == ["symbol", q(name)]:
            assert not any(isinstance(e, list) and e[0] == "extends" for e in node), name
            node = list(node)
            node[1] = q(f"{lib}:{name}")
            return node
    raise KeyError(f"{lib}:{name}")

# ---- Custom symbols ------------------------------------------------------------

FONT = "(effects (font (size 1.27 1.27)))"
HIDE = "(effects (font (size 1.27 1.27)) hide)"

# ELEGOO ESP32 DevKit, 30-pin, antenna up. Pin numbers follow the header
# rows: left column 1-15 (board column B, rows 16-30), right 16-30 (column L).
ESP32_LEFT = ["EN", "GPIO36/VP", "GPIO39/VN", "GPIO34", "GPIO35", "GPIO32", "GPIO33",
              "GPIO25", "GPIO26", "GPIO27", "GPIO14", "GPIO12", "GPIO13", "GND", "VIN"]
ESP32_RIGHT = ["GPIO23", "GPIO22", "TX0/GPIO1", "RX0/GPIO3", "GPIO21", "GPIO19",
               "GPIO18", "GPIO5", "TX2/GPIO17", "RX2/GPIO16", "GPIO4", "GPIO2",
               "GPIO15", "GND", "3V3"]
GY521 = ["VCC", "GND", "SCL", "SDA", "XDA", "XCL", "AD0", "INT"]


def pin_type(name):
    if name == "3V3":
        return "power_out"  # the DevKit's regulator output (board on USB)
    if name in ("GND", "VIN", "VCC"):
        return "passive"
    return "bidirectional"


def custom_symbol(name, ref, value, desc, footprint, rect, pins):
    """pins: list of (number, name, x, y, angle, length)."""
    body = [f'(rectangle (start {rect[0]} {rect[1]}) (end {rect[2]} {rect[3]}) '
            f'(stroke (width 0.254) (type default)) (fill (type background)))']
    pin_s = [f'(pin {pin_type(n)} line (at {x} {y} {a}) (length {l}) '
             f'(name {q(n)} {FONT}) (number {q(num)} {FONT}))'
             for num, n, x, y, a, l in pins]
    top = rect[1] + 1.27
    text = (f'(symbol {q(name)} (pin_names (offset 1.016)) (in_bom yes) (on_board yes)\n'
            f'  (property "Reference" {q(ref)} (at 0 {top + 1.27:.2f} 0) {FONT})\n'
            f'  (property "Value" {q(value)} (at 0 {top:.2f} 0) {FONT})\n'
            f'  (property "Footprint" {q(footprint)} (at 0 0 0) {HIDE})\n'
            f'  (property "Datasheet" "" (at 0 0 0) {HIDE})\n'
            f'  (property "ki_description" {q(desc)} (at 0 0 0) {HIDE})\n'
            f'  (symbol {q(name + "_0_1")} {" ".join(body)})\n'
            f'  (symbol {q(name + "_1_1")} {" ".join(pin_s)})\n)')
    return text


def esp32_symbol():
    pins = []
    for k, n in enumerate(ESP32_LEFT):
        pins.append((k + 1, n, -19.05, 17.78 - 2.54 * k, 0, 3.81))
    for k, n in enumerate(ESP32_RIGHT):
        pins.append((k + 16, n, 19.05, 17.78 - 2.54 * k, 180, 3.81))
    return custom_symbol(
        "ESP32_DevKit_30pin", "U", "ESP32 DevKit (30-pin)",
        "ESP32-WROOM-32 DevKit, 30-pin (ELEGOO); pins in header order",
        "Connector_PinSocket_2.54mm:PinSocket_1x15_P2.54mm_Vertical",
        (-15.24, 20.32, 15.24, -20.32), pins)


def gy521_symbol():
    pins = [(k + 1, n, -7.62, 8.89 - 2.54 * k, 0, 2.54) for k, n in enumerate(GY521)]
    return custom_symbol(
        "GY-521_MPU6050", "U", "GY-521 (MPU-6050)",
        "GY-521 breakout: MPU-6050 6-axis IMU, onboard 3.3 V regulator and I2C pull-ups",
        "Connector_PinHeader_2.54mm:PinHeader_1x08_P2.54mm_Vertical",
        (-5.08, 11.43, 7.62, -11.43), pins)

# ---- Schematic building --------------------------------------------------------

def uid(*parts):
    return str(uuid.uuid5(uuid.NAMESPACE_URL, "kriya/mainboard/" + "/".join(map(str, parts))))


def r2(v):
    return round(v + 0.0, 2)


class Sheet:
    def __init__(self):
        self.lib = {}       # lib_id -> sexp text
        self.pins = {}      # lib_id -> {number: (x, y)}
        self.items = []
        self.counts = {}
        self.n = 0

    def add_lib(self, lib_id, text):
        self.lib[lib_id] = text
        tree, _ = parse(tokenize(text))
        pins = {}

        def walk(node):
            for e in node:
                if isinstance(e, list):
                    if e and e[0] == "pin":
                        at = next(s for s in e if isinstance(s, list) and s[0] == "at")
                        num = next(s for s in e if isinstance(s, list) and s[0] == "number")
                        pins[num[1].strip('"')] = (float(at[1]), float(at[2]))
                    else:
                        walk(e)
        walk(tree[0])
        self.pins[lib_id] = pins

    def pin_at(self, lib_id, x, y, rot, number):
        px, py = self.pins[lib_id][str(number)]
        a = math.radians(rot)
        rx = px * math.cos(a) - py * math.sin(a)
        ry = px * math.sin(a) + py * math.cos(a)
        return (r2(x + rx), r2(y - ry))

    def symbol(self, lib_id, ref, value, x, y, rot=0, footprint="", ref_at=None,
               val_at=None, hide_ref=False, hide_val=False, justify="left", field_angle=0):
        self.n += 1
        u = uid("sym", ref, self.n)
        rx, ry = ref_at if ref_at else (x + 2.54, y - 1.27)
        vx, vy = val_at if val_at else (x + 2.54, y + 1.27)
        j = f" (justify {justify})" if justify else ""
        eff = lambda hide: f"(effects (font (size 1.27 1.27)){j}{' hide' if hide else ''})"
        pin_lines = " ".join(f'(pin {q(n)} (uuid {uid("pin", ref, self.n, n)}))'
                             for n in self.pins[lib_id])
        self.items.append(
            f'(symbol (lib_id {q(lib_id)}) (at {x} {y} {rot}) (unit 1)\n'
            f'  (in_bom yes) (on_board yes) (dnp no)\n'
            f'  (uuid {u})\n'
            f'  (property "Reference" {q(ref)} (at {r2(rx)} {r2(ry)} {field_angle}) {eff(hide_ref)})\n'
            f'  (property "Value" {q(value)} (at {r2(vx)} {r2(vy)} {field_angle}) {eff(hide_val)})\n'
            f'  (property "Footprint" {q(footprint)} (at {x} {y} 0) {HIDE})\n'
            f'  (property "Datasheet" "" (at {x} {y} 0) {HIDE})\n'
            f'  {pin_lines}\n'
            f'  (instances (project {q(NAME)} (path "/{ROOT_UUID}" (reference {q(ref)}) (unit 1))))\n)')

    def power(self, lib_id, x, y, rot=0, val_at=None):
        c = self.counts["pwr"] = self.counts.get("pwr", 0) + 1
        value = lib_id.split(":")[1]
        if val_at:
            pass
        elif value == "GND":
            val_at = (x, y + 3.81)
        elif value == "PWR_FLAG":
            val_at = (x, y - 3.81)
        else:
            val_at = (x, y - 3.56)
        self.symbol(lib_id, f"#PWR{c:02d}" if value != "PWR_FLAG" else f"#FLG{c:02d}",
                    value, x, y, rot, ref_at=(x, y + 6.35), val_at=val_at,
                    hide_ref=True, justify=None)

    def wire(self, *pts):
        for (x1, y1), (x2, y2) in zip(pts, pts[1:]):
            self.n += 1
            self.items.append(f'(wire (pts (xy {r2(x1)} {r2(y1)}) (xy {r2(x2)} {r2(y2)})) '
                              f'(stroke (width 0) (type default)) (uuid {uid("w", self.n)}))')

    def junction(self, x, y):
        self.n += 1
        self.items.append(f'(junction (at {r2(x)} {r2(y)}) (diameter 0) (color 0 0 0 0) '
                          f'(uuid {uid("j", self.n)}))')

    def label(self, name, x, y, angle=0):
        self.n += 1
        just = "right" if angle == 180 else "left"
        self.items.append(f'(label {q(name)} (at {r2(x)} {r2(y)} {angle}) (fields_autoplaced) '
                          f'(effects (font (size 1.27 1.27)) (justify {just} bottom)) '
                          f'(uuid {uid("l", self.n)}))')

    def no_connect(self, x, y):
        self.n += 1
        self.items.append(f'(no_connect (at {r2(x)} {r2(y)}) (uuid {uid("nc", self.n)}))')

    def text(self, s, x, y, size=1.27):
        self.n += 1
        self.items.append(f'(text {q(s)} (at {x} {y} 0) '
                          f'(effects (font (size {size} {size})) (justify left top)) '
                          f'(uuid {uid("t", self.n)}))')

    def write(self, path, title_block):
        libs = "\n".join("    " + t.replace("\n", "\n    ") for t in self.lib.values())
        body = "\n".join("  " + t.replace("\n", "\n  ") for t in self.items)
        with open(path, "w") as f:
            f.write(f'(kicad_sch (version 20230121) (generator eeschema)\n'
                    f'  (uuid {ROOT_UUID})\n  (paper "A4")\n{title_block}\n'
                    f'  (lib_symbols\n{libs}\n  )\n{body}\n'
                    f'  (sheet_instances (path "/" (page "1")))\n)\n')


def build():
    s = Sheet()
    for lib, name in [("Device", "R"), ("Device", "C_Polarized"), ("Device", "D"),
                      ("Device", "Q_NMOS_GSD"), ("Motor", "Motor_DC"),
                      ("Connector_Generic", "Conn_01x02"), ("power", "GND"),
                      ("power", "+BATT"), ("power", "+3V3"), ("power", "PWR_FLAG")]:
        s.add_lib(f"{lib}:{name}", dump(library_symbol(lib, name), 2))
    esp = esp32_symbol()
    gy = gy521_symbol()
    s.add_lib("kriya:ESP32_DevKit_30pin",
              esp.replace('(symbol "ESP32_DevKit_30pin"', '(symbol "kriya:ESP32_DevKit_30pin"', 1))
    s.add_lib("kriya:GY-521_MPU6050",
              gy.replace('(symbol "GY-521_MPU6050"', '(symbol "kriya:GY-521_MPU6050"', 1))

    # ---- Four motor channels ----
    # name, motor label, board pads (- / +), gate GPIO, spin direction
    channels = [("FL", "B4 / B6", "GPIO25", "CW"), ("FR", "L4 / L6", "GPIO26", "CCW"),
                ("RL", "B10 / B8", "GPIO32", "CCW"), ("RR", "L10 / L8", "GPIO27", "CW")]
    s.text("Motor channels: low-side AO3400 switch per motor. Motor + to the + rail, "
           "motor - to the drain; 1N4007 across the motor, band (K) to the + rail.",
           25.4, 33.02)
    for i, (ch, pads, gpio, spin) in enumerate(channels):
        cx = 45.72 + 50.8 * i
        n = i + 1
        # + rail
        s.power("power:+BATT", cx, 50.8)
        s.wire((cx, 50.8), (cx, 55.88))
        # motor: + at (cx, 55.88), - at (cx, 68.58)
        s.symbol("Motor:Motor_DC", f"M{n}", f"8520 {ch} ({spin})", cx, 60.96,
                 ref_at=(cx - 3.81, 59.69), val_at=(cx - 3.81, 62.23), justify="right")
        # flyback diode beside it, cathode up
        dx = cx + 7.62
        s.symbol("Device:D", f"D{n}", "1N4007", dx, 62.23, 270,
                 footprint="Diode_THT:D_DO-41_SOD81_P10.16mm_Horizontal",
                 ref_at=(dx + 2.54, 60.96), val_at=(dx + 2.54, 63.5), field_angle=90)
        assert s.pin_at("Device:D", dx, 62.23, 270, 1) == (r2(dx), 58.42)  # K
        s.wire((dx, 58.42), (dx, 55.88), (cx, 55.88))
        s.junction(cx, 55.88)
        s.wire((dx, 66.04), (dx, 71.12), (cx, 71.12))
        s.wire((cx, 68.58), (cx, 71.12))
        s.junction(cx, 71.12)
        s.wire((cx, 71.12), (cx, 76.2))
        s.text(f"{ch} motor pads: {pads}\n(- / +)", cx - 17.78, 97.79, 1.0)
        # MOSFET: drain (cx, 76.2), source (cx, 86.36), gate (cx - 7.62, 81.28)
        qx = cx - 2.54
        s.symbol("Device:Q_NMOS_GSD", f"Q{n}", "AO3400A", qx, 81.28,
                 footprint="Package_TO_SOT_SMD:SOT-23",
                 ref_at=(cx + 2.54, 80.01), val_at=(cx + 2.54, 82.55))
        assert s.pin_at("Device:Q_NMOS_GSD", qx, 81.28, 0, 3) == (r2(cx), 76.2)
        s.wire((cx, 86.36), (cx, 91.44))
        s.power("power:GND", cx, 91.44)
        # 10k gate pulldown, gate to source
        rx = cx - 12.7
        s.symbol("Device:R", f"R{n}", "10k", rx, 85.09,
                 footprint="Resistor_SMD:R_0805_2012Metric",
                 ref_at=(rx - 1.27, 84.46), val_at=(rx - 1.27, 86.36), justify="right")
        s.wire((cx - 7.62, 81.28), (rx, 81.28))
        s.wire((rx, 81.28), (rx - 5.08, 81.28))
        s.junction(rx, 81.28)
        s.label(f"GATE_{ch}", rx - 5.08, 81.28, 180)
        s.wire((rx, 88.9), (rx, 91.44), (cx, 91.44))
        s.junction(cx, 91.44)

    # ---- Power input ----
    px = 241.3
    s.text("Bench supply input (motors only)", 226.06, 40.64)
    s.symbol("Connector_Generic:Conn_01x02", "J1", "Bench supply 3.7-4.2 V", 254.0, 60.96,
             footprint="Connector_PinHeader_2.54mm:PinHeader_1x02_P2.54mm_Vertical",
             ref_at=(252.73, 57.15), val_at=(252.73, 67.31))
    s.power("power:+BATT", px, 50.8)
    s.power("power:PWR_FLAG", 233.68, 55.88)
    s.wire((px, 50.8), (px, 55.88), (px, 60.96), (248.92, 60.96))
    s.symbol("Device:C_Polarized", "C1", "470uF 6.3V", 233.68, 62.23,
             footprint="Capacitor_THT:CP_Radial_D8.0mm_P3.50mm",
             ref_at=(229.87, 60.96), val_at=(229.87, 63.5), justify="right")
    s.wire((233.68, 58.42), (233.68, 55.88), (px, 55.88))
    s.junction(px, 55.88)
    s.wire((248.92, 63.5), (px + 2.54, 63.5), (px + 2.54, 68.58))
    s.wire((233.68, 66.04), (233.68, 68.58), (px + 2.54, 68.58), (px + 2.54, 71.12))
    s.junction(px + 2.54, 68.58)
    s.power("power:GND", px + 2.54, 71.12)
    s.power("power:PWR_FLAG", 233.68, 68.58, 180, val_at=(233.68, 74.93))

    # ---- ESP32 ----
    ex, ey = 88.9, 147.32
    s.symbol("kriya:ESP32_DevKit_30pin", "U1", "ESP32 DevKit (30-pin)", ex, ey,
             footprint="", ref_at=(ex, ey - 22.86), val_at=(ex, ey + 22.86), justify=None)
    gates = {"GPIO25": "GATE_FL", "GPIO26": "GATE_FR", "GPIO32": "GATE_RL", "GPIO27": "GATE_RR"}
    for k, name in enumerate(ESP32_LEFT):
        x, y = s.pin_at("kriya:ESP32_DevKit_30pin", ex, ey, 0, k + 1)
        if name in gates:
            s.wire((x, y), (x - 5.08, y))
            s.label(gates[name], x - 5.08, y, 180)
        elif name == "GND":
            s.wire((x, y), (x - 5.08, y), (x - 5.08, y + 5.08))
            s.power("power:GND", x - 5.08, y + 5.08)
        else:
            s.no_connect(x, y)
    for k, name in enumerate(ESP32_RIGHT):
        x, y = s.pin_at("kriya:ESP32_DevKit_30pin", ex, ey, 0, k + 16)
        if name == "GPIO21":
            s.wire((x, y), (x + 5.08, y))
            s.label("SDA", x + 5.08, y, 0)
        elif name == "GPIO22":
            s.wire((x, y), (x + 5.08, y))
            s.label("SCL", x + 5.08, y, 0)
        elif name == "GND":
            s.wire((x, y), (x + 5.08, y), (x + 5.08, y + 7.62))
            s.power("power:GND", x + 5.08, y + 7.62)
        elif name == "3V3":
            s.wire((x, y), (x + 10.16, y), (x + 10.16, y - 5.08))
            s.power("power:+3V3", x + 10.16, y - 5.08)
        else:
            s.no_connect(x, y)
    s.text("ESP32 runs from USB. VIN is left open: the bench\n"
           "supply must never reach the 5V or 3V3 pins.\n"
           "Its GND joins the GND rail (B29).", 55.88, 176.53)

    # ---- MPU-6050 ----
    mx, my = 157.48, 134.62
    s.symbol("kriya:GY-521_MPU6050", "U2", "GY-521 (MPU-6050)", mx, my,
             ref_at=(mx + 1.27, my - 13.97), val_at=(mx + 1.27, my + 13.97), justify=None)
    for k, name in enumerate(GY521):
        x, y = s.pin_at("kriya:GY-521_MPU6050", mx, my, 0, k + 1)
        if name == "VCC":
            s.wire((x, y), (x - 7.62, y), (x - 7.62, y - 5.08))
            s.power("power:+3V3", x - 7.62, y - 5.08)
        elif name == "GND":
            s.wire((x, y), (x - 12.7, y), (x - 12.7, y + 2.54))
            s.power("power:GND", x - 12.7, y + 2.54)
        elif name in ("SCL", "SDA"):
            s.wire((x, y), (x - 5.08, y))
            s.label(name, x - 5.08, y, 180)
        else:
            s.no_connect(x, y)
    s.text("Underside of the board, rows 16-22, X arrow to the nose.\n"
           "AD0 open: the module's pulldown sets I2C address 0x68.\n"
           "The module has its own I2C pull-ups.", 137.16, 151.13)

    title = ('  (title_block (title "kriya mainboard") (date "2026-12-17") (rev "1")\n'
             '    (company "monkeymaya")\n'
             '    (comment 1 "Perfboard 13 x 30 holes; see the Kriya Mainboard Build Guide for placement")\n'
             '    (comment 2 "Generated by hardware/kicad/gen_mainboard.py"))')
    s.write(os.path.join(HERE, NAME + ".kicad_sch"), title)


def write_project_files():
    with open(os.path.join(HERE, "kriya.kicad_sym"), "w") as f:
        f.write('(kicad_symbol_lib (version 20220914) (generator kicad_symbol_editor)\n  '
                + esp32_symbol().replace("\n", "\n  ") + "\n  "
                + gy521_symbol().replace("\n", "\n  ") + "\n)\n")
    with open(os.path.join(HERE, "sym-lib-table"), "w") as f:
        f.write('(sym_lib_table\n  (version 7)\n'
                '  (lib (name "kriya")(type "KiCad")(uri "${KIPRJMOD}/kriya.kicad_sym")'
                '(options "")(descr "kriya custom symbols"))\n)\n')
    pro = os.path.join(HERE, NAME + ".kicad_pro")
    if not os.path.exists(pro):
        with open(pro, "w") as f:
            json.dump({"meta": {"filename": NAME + ".kicad_pro", "version": 1}}, f, indent=2)
            f.write("\n")


if __name__ == "__main__":
    build()
    write_project_files()
    print("wrote", NAME + ".kicad_sch")
