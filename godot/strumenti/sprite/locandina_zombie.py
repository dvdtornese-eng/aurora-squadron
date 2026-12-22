"""Locandina della modalità a ondate (assets/zombies/poster.webp): gli zombie già cotti, in formazione verso chi guarda."""
import json
import pathlib
import numpy as np
from PIL import Image, ImageFilter, ImageDraw
A = str(pathlib.Path(__file__).resolve().parents[2] / 'assets' / 'zombies') + '/'
m=json.load(open(A+'manifest.json'))
W,H=960,820
img=Image.new('RGBA',(W,H),(0,0,0,0))
def one(id,frame):
    e=m[id]; w,h=e['px']; s=Image.open(A+e['file']).convert('RGBA'); return s.crop((frame*w,0,(frame+1)*w,h))
glow=Image.new('RGBA',(W//4,H//4),(0,0,0,0)); d=ImageDraw.Draw(glow)
d.ellipse((20,10,W//4-20,H//4-25),fill=(120,190,60,80)); glow=glow.filter(ImageFilter.GaussianBlur(26)).resize((W,H),Image.BICUBIC)
img.alpha_composite(glow)
def put(id,frame,x,y,width,ang,dark=0.0):
    s=one(id,frame); k=width/s.width; s=s.resize((int(s.width*k),int(s.height*k)),Image.LANCZOS).rotate(180+ang,expand=True,resample=Image.BICUBIC)
    if dark:
        a=np.asarray(s).astype('f4'); a[...,:3]=a[...,:3]*(1-dark)+np.array([38,62,34])*dark; s=Image.fromarray(a.astype('u1'),'RGBA')
    sh=Image.new('RGBA',s.size,(6,14,8,255)); sh.putalpha(s.getchannel('A').point(lambda v:int(v*.55))); sh=sh.filter(ImageFilter.GaussianBlur(10))
    img.alpha_composite(sh,(max(0,int(x-s.width/2)+14),max(0,int(y-s.height/2)+26))); img.alpha_composite(s,(int(x-s.width/2),int(y-s.height/2)))
put('husk',3,170,120,150,8,.35); put('husk',5,790,110,150,-8,.35); put('wraith',4,480,70,130,0,.3)
put('mother_rot',2,480,300,640,0)
put('shrieker',2,120,420,190,14); put('shrieker',6,845,430,190,-14)
put('spitter',4,265,610,240,8); put('bloater',3,700,615,290,-6)
put('husk',4,480,690,215,0)

img.save(A+'poster.webp',quality=84,method=6)
