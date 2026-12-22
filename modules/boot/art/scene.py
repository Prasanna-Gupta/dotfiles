"""scene.py WALLPAPER: writes sky, trees, moon and the boot menu background into the current folder.
How the boot art was cut out of night-forest.png. Only needed to change it; numpy and Pillow required."""
import numpy as np, sys
from PIL import Image, ImageFilter, ImageDraw
W,H=1920,1080
src=Image.open(sys.argv[1]).convert('RGB').resize((W,H),Image.LANCZOS)
a=np.asarray(src).astype(np.int16); r,g,b=a[...,0],a[...,1],a[...,2]
yy=np.arange(H)[:,None]
lum=(r*3+g*6+b)/10
m=((g>=b+4)&(lum<95)&(yy>520))|(yy>930)
m=np.asarray(Image.fromarray((m*255).astype('uint8')).filter(ImageFilter.MedianFilter(5)))>0
# fill each column below the first solid stretch
c=np.cumsum(m,axis=0); k=36
run=np.zeros_like(m); run[:-k]=(c[k:]-c[:-k])>=k*0.8
run&=m; fill=np.maximum.accumulate(run,axis=0); m=m|fill|(yy>738+9*np.sin(np.arange(W)/41)+6*np.sin(np.arange(W)/13))
alpha=Image.fromarray((m*255).astype('uint8')).filter(ImageFilter.GaussianBlur(0.7))
dark=np.clip(a*np.array([.50,.56,.58]),0,255)
fade=np.clip((yy-760)/320,0,1)[...,None]*.55      # meadow sinks into black
trees=Image.fromarray((dark*(1-fade)).astype('uint8')); trees.putalpha(alpha)
# sky: night teal, darker towards the top, with the wallpaper's own grain and stars
rng=np.random.default_rng(7)
stops=np.array([[5,20,24],[8,34,40],[13,54,60],[22,80,82],[34,104,98]],float); t=np.linspace(0,1,5)
y=np.clip(np.arange(H)/760+0,0,1)
grain=rng.normal(0,.035,(H//3+1,W//3+1)).repeat(3,0).repeat(3,1)[:H,:W]
yy2=np.clip(y[:,None]+grain,0,1); band=np.round(yy2*22)/22
sky=np.stack([np.interp(band,t,stops[:,i]) for i in range(3)],-1).astype('uint8')
sky=Image.fromarray(sky); d=ImageDraw.Draw(sky)
for _ in range(120):
    x,yv=int(rng.integers(0,W)),int(rng.integers(0,560)); s=1 if rng.random()<.72 else 2
    f=rng.uniform(.35,.95); d.rectangle([x,yv,x+s,yv+s],fill=tuple(int(v*f) for v in(243,233,198)))
# moon: the wallpaper's, its clean right side, turned, covers the cloud over its lower left
cx,cy,R=1486,225,88
mo=src.crop((cx-R,cy-R,cx+R,cy+R)); mm=Image.new('L',mo.size,0); ImageDraw.Draw(mm).polygon([(0,40),(62,110),(100,2*R-34),(2*R,2*R-20),(2*R,2*R),(0,2*R)],fill=255)
mo.paste(mo.rotate(180),(0,0),mm.filter(ImageFilter.GaussianBlur(7)))
S=520; moon=Image.new('RGBA',(S,S),(243,233,198,0))
q=np.hypot(*np.meshgrid(np.arange(S)-S/2,np.arange(S)-S/2)); gl=np.clip(1-(q-R)/(S/2-R),0,1)**2.6*70
moon.putalpha(Image.fromarray(gl.astype('uint8')))
mk=Image.new('L',(R*8,R*8),0); ImageDraw.Draw(mk).ellipse([8,8,R*8-9,R*8-9],fill=255); mk=mk.resize((2*R,2*R),Image.LANCZOS)
moon.paste(mo.convert('RGBA'),(S//2-R,S//2-R),mk)
sky.save('sky.png'); trees.crop((0,500,W,H)).save('trees.png'); moon.save('moon.png')
def scene(my):
    s=sky.convert('RGBA'); s.alpha_composite(moon,(W//2-S//2,my-S//2)); s.alpha_composite(trees); return s.convert('RGB')
scene(765).save('grub-bg.png')
