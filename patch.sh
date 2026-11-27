#!/bin/sh
# SPDX-License-Identifier: GPL-3.0-only
# Gives a Jambox tree sounds built in: sounds/jx_factory.h's 64 DX7 patches after the editor's bank, picked on the
# Play page (KNOB 1 the strings', KNOB 2 the chord's) and named beside the chord; Voice 1 and Voice 2 move to
# Setup 2. And the editor's GUIDE command (SysEx 16): what is where on the screen, src/jx_guide.c's lines, in pages
# small enough for the SysEx queue (64 packets) never to make the main loop wait.
#   sh patch.sh TREE
set -e
T=$1
cp "$(dirname "$0")/src/jx_guide.c" "$T/firmware/src/app/"
cp "$(dirname "$0")/sounds/jx_factory.h" "$T/firmware/src/dsp/"
"${PYTHON:-python3}" - "$T/firmware/src" <<'PY'
import sys
from pathlib import Path
src = Path(sys.argv[1])
def patch(name, *pairs):
    p = src / name; s = p.read_text()
    for old, new in pairs:
        if s.count(old) != 1: sys.exit(f"patch.sh: {name} changed near {old[:40]!r}")
        s = s.replace(old, new)
    p.write_text(s)
patch("dsp/omni.h",
      ("#define OM_DX_POLY 9\n", "#define OM_DX_POLY 9\n#define OM_NFX 64                              /* built-in sounds (jx_factory.h), after the bank's */\n"),
      ("#define OM_NVOICES (OM_NSV + OM_NDX)", "#define OM_NVOICES (OM_NSV + OM_NDX + OM_NFX)"),
      ("#define OM_NCVOICES (OM_NCV + OM_NDX)", "#define OM_NCVOICES (OM_NCV + OM_NDX + OM_NFX)"))
patch("dsp/omni.c",
      ("""static int dx_has(int i)
{
    const uint8_t (*t)[OM_DX_BYTES] = om_dx_tab;
    return t && i >= 0 && i < OM_NDX && dx_ok(t[i]);
}""", """#include "jx_factory.h"
_Static_assert(JX_NFACTORY == OM_NFX, "jx_factory.h: OM_NFX sounds");
static const uint8_t *dx_patch(int i) { return i < OM_NDX ? om_dx_tab[i] : JX_FACTORY[i - OM_NDX]; }
static int dx_has(int i)
{
    const uint8_t (*t)[OM_DX_BYTES] = om_dx_tab;
    return i >= OM_NDX ? i < OM_NDX + OM_NFX : t && i >= 0 && dx_ok(t[i]);
}"""),
      ("""    static char b[11];
    const uint8_t (*t)[OM_DX_BYTES] = om_dx_tab;
    int k, n = 0;
    if (!dx_has(i))
        return "-";
    for (k = 0; k < 10; k++) {
        char c = (char)t[i][118 + k];""", """    static char b[11];
    int k, n = 0;
    if (!dx_has(i))
        return "-";
    for (k = 0; k < 10; k++) {
        char c = (char)dx_patch(i)[118 + k];"""),
      ("dx_on(&dxs[s], om_dx_tab[voice - OM_NSV], n, !v->on);", "dx_on(&dxs[s], dx_patch(voice - OM_NSV), n, !v->on);"),
      ("dx_on(&dxc[i], om_dx_tab[cvoice - OM_NCV], chord_n[i], chv[i].st == E_OFF);",
       "dx_on(&dxc[i], dx_patch(cvoice - OM_NCV), chord_n[i], chv[i].st == E_OFF);"),
      ("dx_pitch(&dxc[i], om_dx_tab[cvoice - OM_NCV], chord_n[i]);", "dx_pitch(&dxc[i], dx_patch(cvoice - OM_NCV), chord_n[i]);"))
patch("app/ui.c",
      ("""    {P_VOICE1, P_VOICE2, P_SUSTAIN, P_CHORD},""", """    {K_VOICE, K_CVOICE, P_SUSTAIN, P_CHORD},"""),
      ("""    {K_LEDS, K_DARK, K_VOICE, K_CVOICE},""", """    {K_LEDS, K_DARK, P_VOICE1, P_VOICE2},"""),
      ("""k == K_VOICE ? "Harp" : k == K_CVOICE ? "Chord" :""", """k == K_VOICE ? "Sound" : k == K_CVOICE ? "Chord snd" :"""),
      ("""    } else if (k == K_VOICE || k == K_CVOICE) {
        const char *n = k == K_VOICE ? om_voice_name(v) : om_cvoice_name(v);
        while ((*b++ = *n++))
            ;""", """    } else if (k == K_VOICE || k == K_CVOICE) {   /* a number: the name is too long here, it shows by the chord */
        int dx = v - (k == K_VOICE ? OM_NSV : OM_NCV);
        if (dx < 0) {
            b[0] = 'O';
            b[1] = 'M';
            b[2] = 0;
        } else if (dx < OM_NDX) {                /* the editor's bank */
            *b++ = 'U';
            itoa_u((uint32_t)dx + 1u, b);
        } else {
            itoa_u((uint32_t)(dx - OM_NDX) + 1u, b);
        }"""),
      ("""    h = hash(h, proj.set | proj.plate << 8);
    if (ui.view == V_MELODY)""", """    h = hash(h, proj.set | proj.plate << 8 | (uint32_t)proj.voice << 16 | (uint32_t)proj.cvoice << 24);
    if (ui.view == V_MELODY)"""),
      ("""        x = cv_text(x + 2, 16, &FONT_B, tn, c);
        om_voicing_inv""", """        x = cv_text(x + 2, 16, &FONT_B, tn, c);
        int32_t chord_end = x + (ui.inv > INV_ROOT ? 26 : 0);
        om_voicing_inv"""),
      ("""        } else if (proj.plate) {
            const char *m = proj.plate == PL_CHORD ? "REL SCALE" : proj.plate == PL_LINEAR ? "LINEAR" : "SCALE";
            cv_text(x - 6 - text_w(&FONT_XS, m), 1, &FONT_XS, m, K_HARP);
        }
    }""", """        } else if (proj.plate) {
            const char *m = proj.plate == PL_CHORD ? "REL SCALE" : proj.plate == PL_LINEAR ? "LINEAR" : "SCALE";
            cv_text(x - 6 - text_w(&FONT_XS, m), 1, &FONT_XS, m, K_HARP);
        }
        if (ui.view == V_PLAY) {                    /* the sounds: the strings' over the chord's */
            int32_t sx = chord_end + 10 > JX_SND_X ? chord_end + 10 : JX_SND_X;
            cv_text(sx, JX_SND_Y, &FONT_XS, om_voice_name(proj.voice), K_HARP);
            cv_text(sx, JX_SND_Y + 13, &FONT_XS, om_cvoice_name(proj.cvoice), K_CHORD);
        }
    }"""),
      ("""static void draw_main(void)
{""", """#define JX_SND_X 96                                 /* where the Play page names the sounds (src/jx_guide.c too) */
#define JX_SND_Y 18
static void draw_main(void)
{"""))
PY
"${PYTHON:-python3}" - "$T/firmware/src/app/editor.c" <<'PY'
import sys
p = sys.argv[1]; s = open(p).read()
def rep(old, new):
    global s
    if s.count(old) != 1: sys.exit(f"patch.sh: editor.c changed near {old[:40]!r}")
    s = s.replace(old, new)
rep("ED_PLAY, ED_DX, ED_DXPUT, ED_DXUSE };", "ED_PLAY, ED_DX, ED_DXPUT, ED_DXUSE, ED_GUIDE };\n"
    "#define ED_GPAGE 150u                            /* GUIDE: text bytes a reply (54 packets of the queue's 64) */")
rep("void ed_service(void)\n", '#include "jx_guide.c"\n\nvoid ed_service(void)\n')
rep("""    default:
        return;
    }
    ed_send();""", """    case ED_GUIDE: {                             /* page: 0 takes the screen as it is now, then pages 1.. of it */
        static uint32_t g_len, g_sig;
        uint32_t np;
        if (n != 1u)
            return;
        if (a[0] == 0u) {
            const char *t = jx_guide();
            g_len = (uint32_t)str_len_(t);
            g_sig = 2166136261u;                 /* FNV-1a: the page asks again only when it changed */
            for (i = 0; i < g_len; i++)
                g_sig = (g_sig ^ (uint8_t)t[i]) * 16777619u;
        }
        np = g_len ? (g_len + ED_GPAGE - 1u) / ED_GPAGE : 1u;
        if (a[0] >= np)
            return;
        ed_begin(cmd);
        ed_b(a[0]);
        ed_b(np);
        for (i = 0; i < 4u; i++)
            ed_b(g_sig >> (7u * i));
        for (i = a[0] * ED_GPAGE; i < g_len && i < (a[0] + 1u) * ED_GPAGE; i++)
            ed_b((uint8_t)jg_buf[i]);
        break;
    }
    default:
        return;
    }
    ed_send();""")
open(p, "w").write(s)
PY
