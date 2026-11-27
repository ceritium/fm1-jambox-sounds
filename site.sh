#!/bin/sh
# SPDX-License-Identifier: GPL-3.0-only
# The install page at docs/ (GitHub Pages): Jambox's firmware switcher (web/omni_switch.html) with one Install button
# for this firmware (build.sh) and one for Jambox 0.8.1 as published, to go back.
#   sh site.sh
set -e
cd "$(dirname "$0")"
JAMBOX=44d6a1296a05c241ce50b4d7c81b58a34429ea13   # the switcher's source: Jambox 0.8.1
V=0.8.1-sounds1
SRC=.build/fm1-jambox P=docs/packages
[ -d "$SRC/.git" ] || git clone -q https://github.com/RayDNoper/fm1-jambox "$SRC"
git -C "$SRC" cat-file -e "$JAMBOX" 2>/dev/null || git -C "$SRC" fetch -q origin
[ -f "build/jambox-$V.fwsc" ] || { echo "no build/jambox-$V.fwsc: run build.sh"; exit 1; }
mkdir -p "$P"
cp "build/jambox-$V.fwsc" "$P/"
J=jambox-0.8.1.fwsc SUM=bc1f72737a222a2c7537bc1bc9eaa2f42a8b89752a79db9726e1c3be8e36cda5
if [ ! -f "$P/$J" ] || [ "$(shasum -a 256 "$P/$J" | cut -d' ' -f1)" != "$SUM" ]; then
    curl -fsSL -o "$P/$J.part" https://raydnoper.github.io/fm1-jambox/firmware/omni-0.8.1.fwsc
    [ "$(shasum -a 256 "$P/$J.part" | cut -d' ' -f1)" = "$SUM" ] || { rm -f "$P/$J.part"; echo "$J: not the published file"; exit 1; }
    mv "$P/$J.part" "$P/$J"
fi
W=$(mktemp -d)
git -C "$SRC" archive "$JAMBOX" web | tar -x -C "$W"
"${PYTHON:-python3}" - "$W/web" "$V" <<'PY'
import json, sys
from pathlib import Path
web, v = Path(sys.argv[1]), sys.argv[2]; sys.path.insert(0, str(web))
from make_site import product_of, strip_module
PKGS = [(f"Jambox {v} (64 sounds built in)", f"jambox-{v}.fwsc"), ("Jambox 0.8.1 (as published)", "jambox-0.8.1.fwsc")]
pkgs = [{"name": n, "pkg": "packages/" + f, "product": product_of(Path("docs/packages", f).read_bytes())} for n, f in PKGS]
lib = strip_module((web / "fm1pkg.js").read_text()) + "\n" + strip_module((web / "fm1ota.js").read_text())
page = (web / "omni_switch.html").read_text(encoding="utf-8")
def rep(old, new):
    global page
    if page.count(old) != 1:
        sys.exit(f"site.sh: omni_switch.html changed near {old[:50]!r}")
    page = page.replace(old, new)
rep('<link rel="manifest" href="manifest.webmanifest">\n<link rel="icon" href="icon-192.png">\n', "")
rep("/*LIB*/", lib)
rep("const meta = /*META*/;                              // Jambox FM-1's own package: { version, product, pkg }",
    "const PKGS = " + json.dumps(pkgs) + ";   // the firmwares offered (site.sh)")
rep("""  try {
    const r = await fetch(meta.pkg);
    if (!r.ok) throw new Error(`HTTP ${r.status}`);
    const bytes = new Uint8Array(await r.arrayBuffer());
    if (productOf(bytes) !== meta.product) throw new Error("the file is damaged");
    items.push({ name: `Jambox FM-1 ${meta.version}`, product: meta.product, bytes, own: true });
  } catch (e) { say(`Jambox FM-1's own package could not be read (${e.message}).`, true); }""",
"""  for (const p of PKGS) try {
    const r = await fetch(p.pkg, { cache: "no-cache" });
    if (!r.ok) throw new Error(`HTTP ${r.status}`);
    const bytes = new Uint8Array(await r.arrayBuffer());
    if (productOf(bytes) !== p.product) throw new Error("the file is damaged");
    items.push({ name: p.name, product: p.product, bytes, own: true });
  } catch (e) { say(`${p.name} could not be read (${e.message}).`, true); }""")
a = page.index('  if ("serviceWorker" in navigator) {'); b = page.index("})();\n</script>")
page = page[:a] + page[b:]                         # no service worker: never kept stale
Path("docs/index.html").write_text(page, encoding="utf-8")
print("docs/: " + ", ".join(p["name"] + " " + p["product"] for p in pkgs))
PY
rm -rf "$W"
