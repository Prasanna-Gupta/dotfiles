"""grubassets.py OUTDIR: boot menu tiles and icons (Pillow, rsvg-convert).
Fonts: grub-mkfont -s 24 -n inter-24 -r 0x20-0x7e,0xa0-0x17f,0x2010-0x2026,0x2190-0x2193 -o inter-24.pf2 Inter-Medium.otf"""
import sys, subprocess
from PIL import Image, ImageDraw
out=sys.argv[1]
def slices(name,r,fill,stroke):
    """nine-slice box: name_nw.png ... name_c.png, like the logout screen's tiles"""
    k=4; n=r*2+8; box=[0,0,n*k-1,n*k-1]
    im=Image.new('RGBA',(n*k,n*k),(*fill[:3],0)); ImageDraw.Draw(im).rounded_rectangle(box,r*k,fill=fill)
    line=Image.new('RGBA',im.size,(*stroke[:3],0)); ImageDraw.Draw(line).rounded_rectangle(box,r*k,outline=stroke,width=k)
    im=Image.alpha_composite(im,line).resize((n,n),Image.LANCZOS)
    X={'w':(0,r),'':(r,n-r),'e':(n-r,n)}; Y={'n':(0,r),'':(r,n-r),'s':(n-r,n)}
    for yk,(y0,y1) in Y.items():
        for xk,(x0,x1) in X.items(): im.crop((x0,y0,x1,y1)).save(f"{out}/{name}_{(yk+xk) or 'c'}.png")
slices('tile',16,(10,15,15,230),(255,255,255,31))
C='#f3e9c6'
ic={
'endeavouros':f'<path d="M12 3 4 14h4l-4 5h7v3h2v-3h7l-4-5h4z" fill="{C}"/>',
'windows':f'<path d="M3 5.2 10.6 4v7.4H3zM11.8 3.8 21 2.5v8.9h-9.2zM3 12.6h7.6V20L3 18.8zM11.8 12.6H21v8.9l-9.2-1.3z" fill="{C}"/>',
'safe':f'<path d="M12 2.5 4 5.5v6c0 5 3.4 8.6 8 10 4.6-1.4 8-5 8-10v-6z" fill="none" stroke="{C}" stroke-width="1.9"/><path d="m8.4 12 2.6 2.6 4.8-5" fill="none" stroke="{C}" stroke-width="1.9"/>',
'efi':f'<g fill="none" stroke="{C}" stroke-width="1.9"><rect x="6" y="6" width="12" height="12" rx="2.5"/><path d="M9.5 2.5V6M14.5 2.5V6M9.5 18v3.5M14.5 18v3.5M2.5 9.5H6M2.5 14.5H6M18 9.5h3.5M18 14.5h3.5"/></g>',
'submenu':f'<g fill="none" stroke="{C}" stroke-width="2" stroke-linecap="round"><path d="M5 7h14M5 12h14M5 17h9"/></g>'}
for n,b in ic.items():
    p=subprocess.run(['rsvg-convert','-w','32','-h','32'],input=f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24">{b}</svg>'.encode(),capture_output=True,check=True).stdout
    open(f'{out}/icons/{n}.png','wb').write(p)
for alias,n in {'arch':'endeavouros','gnu-linux':'endeavouros','linux':'endeavouros','uefi-firmware':'efi','recovery':'safe'}.items():
    open(f'{out}/icons/{alias}.png','wb').write(open(f'{out}/icons/{n}.png','rb').read())
