#!/usr/bin/env python3
"""Folder Peek app icon generator (original artwork).
Usage: python3 makeicon.py STYLE OUT_DIR   STYLE: teal | graphite | sky
Writes AppIcon-1024.png, AppIcon.iconset/ and AppIcon.icns into OUT_DIR."""
import sys, os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageChops

SS = 2048
K = SS / 1024.0
def k(v): return int(round(v * K))

STYLES = {
  # tile top, tile bottom, folder back top/bottom, folder front top/bottom, sheet colors, accent line
  "teal":     dict(tile=((38,214,196),(10,70,120)), back=((16,120,150),(10,84,118)),
                   front=((120,240,225),(40,180,185)), sheets=[(255,255,255),(236,248,255),(255,255,255)],
                   line=(150,205,215), edge=(255,255,255,150)),
  "graphite": dict(tile=((70,74,92),(14,16,24)), back=((20,110,235),(14,76,190)),
                   front=((90,185,255),(30,120,245)), sheets=[(255,255,255),(238,242,250),(255,255,255)],
                   line=(170,185,215), edge=(255,255,255,140)),
  "sky":      dict(tile=((250,252,255),(205,217,238)), back=((26,126,246),(16,92,214)),
                   front=((112,196,255),(44,146,250)), sheets=[(255,255,255),(244,247,253),(255,255,255)],
                   line=(190,202,225), edge=(255,255,255,170)),
}

def superellipse_mask(box, n=5.0, pts=720):
    x0,y0,x1,y1 = box; cx=(x0+x1)/2; cy=(y0+y1)/2; a=(x1-x0)/2; b=(y1-y0)/2
    t = np.linspace(0, 2*np.pi, pts)
    x = cx + a*np.sign(np.cos(t))*np.abs(np.cos(t))**(2/n)
    y = cy + b*np.sign(np.sin(t))*np.abs(np.sin(t))**(2/n)
    m = Image.new("L", (SS,SS), 0)
    ImageDraw.Draw(m).polygon(list(zip(x,y)), fill=255)
    return m

def rr_mask(box, r):
    m = Image.new("L", (SS,SS), 0)
    ImageDraw.Draw(m).rounded_rectangle(box, r, fill=255)
    return m

def grad_layer(box, top, bottom):
    x0,y0,x1,y1 = box
    h = y1-y0
    col = np.linspace(0,1,h)[:,None,None]
    arr = np.array(top,dtype=float)[None,None,:]*(1-col) + np.array(bottom,dtype=float)[None,None,:]*col
    arr = np.repeat(arr, x1-x0, axis=1).astype(np.uint8)
    g = Image.fromarray(arr, "RGB").convert("RGBA")
    layer = Image.new("RGBA", (SS,SS), (0,0,0,0)); layer.paste(g,(x0,y0)); return layer

def put(base, mask, box, top, bottom):
    l = grad_layer(box, top, bottom)
    l.putalpha(ImageChops.multiply(l.getchannel("A"), mask)); base.alpha_composite(l)

def shadow(base, mask, dy, blur, alpha):
    s = Image.new("RGBA",(SS,SS),(0,0,0,0)); s.putalpha(mask.point(lambda v:int(v*alpha)))
    s = s.filter(ImageFilter.GaussianBlur(blur))
    o = Image.new("RGBA",(SS,SS),(0,0,0,0)); o.alpha_composite(s,(0,dy)); base.alpha_composite(o)

def build_finder():
    """Standalone Finder-style folder (no tile): blue back panel with tab, sheets, lighter front panel."""
    img = Image.new("RGBA",(SS,SS),(0,0,0,0))
    L,R = k(104), k(920)
    back = (L, k(262), R, k(820))
    tab  = (L, k(214), k(420), k(330))
    body = rr_mask(back, k(58))
    tabm = Image.new("L",(SS,SS),0); td = ImageDraw.Draw(tabm)
    td.rounded_rectangle((L, k(214), L+k(140), k(330)), k(42), fill=255)
    td.rectangle((L+k(70), k(214), k(396), k(330)), fill=255)
    pts = [(k(396), k(214))]
    for i in range(0, 41):
        t = i/40.0; e = t*t*(3-2*t)
        pts.append((k(396 + 104*t), k(214 + 50*e)))
    pts += [(k(500), k(330)), (k(396), k(330))]
    td.polygon(pts, fill=255)
    bm = ImageChops.lighter(body, tabm)
    shadow(img, bm, k(22), k(26), 0.38)
    put(img, bm, (L,k(214),R,k(820)), (52,146,238), (30,108,214))

    specs = [(-5,-62,292,0),(0,6,268,1),(4,70,300,2)]
    cols = [(255,255,255),(243,246,252),(255,255,255)]
    for ang,dx,top,ci in specs:
        w,h = k(520), k(470)
        sh = Image.new("RGBA",(w+k(60),h+k(60)),(0,0,0,0)); d = ImageDraw.Draw(sh)
        d.rounded_rectangle((k(30),k(30),k(30)+w,k(30)+h), k(24), fill=cols[ci]+(255,))
        for i in range(3):
            y = k(30)+k(78)+i*k(52)
            d.rounded_rectangle((k(30)+k(54), y, k(30)+k(54)+int(w*(0.74 if i%2==0 else 0.52)), y+k(15)), k(8), fill=(176,190,215,255))
        sh = sh.rotate(ang, resample=Image.BICUBIC, expand=True)
        cx = (L+R)//2 + k(dx) - sh.width//2
        layer = Image.new("RGBA",(SS,SS),(0,0,0,0)); layer.alpha_composite(sh,(cx,k(top)-k(30)))
        shadow(img, layer.getchannel("A"), k(6), k(9), 0.30)
        img.alpha_composite(layer)

    front = (L, k(440), R, k(840))
    fm = rr_mask(front, k(58))
    shadow(img, fm, k(-8), k(12), 0.32)
    put(img, fm, front, (120,206,255), (50,152,248))
    # soft top highlight on the front panel
    hl = Image.new("RGBA",(SS,SS),(0,0,0,0))
    ImageDraw.Draw(hl).rounded_rectangle((L,k(440),R,k(520)), k(58), fill=(255,255,255,120))
    hl = hl.filter(ImageFilter.GaussianBlur(k(2)))
    cut = Image.new("L",(SS,SS),0); ImageDraw.Draw(cut).rectangle((0,0,SS,k(466)),fill=255)
    hl.putalpha(ImageChops.multiply(hl.getchannel("A"), ImageChops.multiply(cut, fm))); img.alpha_composite(hl)
    return img.resize((1024,1024), Image.LANCZOS)

def build(style):
    if style == "finder": return build_finder()
    S = STYLES[style]
    img = Image.new("RGBA",(SS,SS),(0,0,0,0))
    m = k(92); tile = (m,m,SS-m,SS-m)
    tm = superellipse_mask(tile)
    shadow(img, tm, k(16), k(24), 0.30)
    put(img, tm, tile, *S["tile"])

    # --- folder geometry (design grid 1024) ---
    L,R = k(216), k(808)
    back  = (L, k(318), R, k(760))
    tab   = (L, k(268), k(440), k(372))
    bm = ImageChops.lighter(rr_mask(back,k(44)), rr_mask(tab,k(32)))
    shadow(img, bm, k(12), k(14), 0.35)
    put(img, bm, (L,k(268),R,k(760)), *S["back"])

    # --- sheets peeking out ---
    specs = [(-7, -30, 292, 0), (0, 0, 268, 1), (6, 34, 286, 2)]   # angle, dx, top, colour idx
    for ang, dx, top, ci in specs:
        w = k(430); h = k(420)
        sheet = Image.new("RGBA",(w+k(60),h+k(60)),(0,0,0,0))
        d = ImageDraw.Draw(sheet)
        d.rounded_rectangle((k(30),k(30),k(30)+w,k(30)+h), k(26), fill=S["sheets"][ci]+(255,))
        for i in range(3):
            y = k(30)+k(70)+i*k(46)
            d.rounded_rectangle((k(30)+k(46), y, k(30)+k(46)+int(w*(0.78 if i%2==0 else 0.56)), y+k(14)), k(7), fill=S["line"]+(255,))
        sheet = sheet.rotate(ang, resample=Image.BICUBIC, expand=True)
        cx = (L+R)//2 + k(dx) - sheet.width//2
        layer = Image.new("RGBA",(SS,SS),(0,0,0,0)); layer.alpha_composite(sheet,(cx,k(top)-k(30)))
        shadow(img, layer.getchannel("A"), k(6), k(8), 0.28)
        img.alpha_composite(layer)

    # --- front panel ---
    front = (L, k(458), R, k(776))
    fm = rr_mask(front, k(44))
    shadow(img, fm, k(-6), k(10), 0.30)
    put(img, fm, front, *S["front"])
    # top edge highlight
    hl = Image.new("RGBA",(SS,SS),(0,0,0,0))
    ImageDraw.Draw(hl).rounded_rectangle((L+k(3),k(461),R-k(3),k(461)+k(40)), k(40), fill=S["edge"])
    hl.putalpha(ImageChops.multiply(hl.getchannel("A"), fm.filter(ImageFilter.GaussianBlur(0))))
    hl = hl.filter(ImageFilter.GaussianBlur(k(3)))
    cut = Image.new("L",(SS,SS),0); ImageDraw.Draw(cut).rectangle((0,0,SS,k(492)),fill=255)
    hl.putalpha(ImageChops.multiply(hl.getchannel("A"), cut)); img.alpha_composite(hl)
    return img.resize((1024,1024), Image.LANCZOS)

if __name__ == "__main__":
    style, out = sys.argv[1], sys.argv[2]
    os.makedirs(out, exist_ok=True)
    icon = build(style)
    icon.save(os.path.join(out,"AppIcon-1024.png"))
    iset = os.path.join(out,"AppIcon.iconset"); os.makedirs(iset, exist_ok=True)
    for b in (16,32,128,256,512):
        icon.resize((b,b),Image.LANCZOS).save(os.path.join(iset,f"icon_{b}x{b}.png"))
        icon.resize((b*2,b*2),Image.LANCZOS).save(os.path.join(iset,f"icon_{b}x{b}@2x.png"))
    icon.save(os.path.join(out,"AppIcon.icns"), sizes=[(16,16),(32,32),(64,64),(128,128),(256,256),(512,512),(1024,1024)])
    print("ok", style)
