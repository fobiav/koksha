import sys,time,ctypes,io,base64
import mss
from PIL import Image
ctypes.windll.user32.SetProcessDPIAware()
stop=time.time()+float(sys.argv[1])
s=mss.mss(); m=s.monitors[1]; W,H=m['width'],m['height']
box={'left':m['left']+m['width']-W,'top':m['top']+m['height']-H,'width':W,'height':H}
prev=None; frames=[]; n=0; t0=time.time(); print(f'== start {t0:.3f}')
while time.time()<stop:
    r=bytes(s.grab(box).bgra); n+=1
    t=time.time()-t0
    if r!=prev and t>36: frames.append((t,r))
    prev=r
    time.sleep(0.004)
def look(r):
    i=Image.frombytes('RGB',(W,H),r,'raw','BGRX'); return i
last=0
print(f'== {n} pictures, {len(frames)} different')
out=[]
for t,r in frames:
    if t<36: continue
    i=look(r).resize((W//3,H//3)); g=i.convert('L').point(lambda v:255 if v>235 else 0); out.append((t,g.histogram()[255],i))
for t,w,i in out: print(f'== {t:7.3f} {t0+t:.3f} white {w}')
for t,w,i in [o for o in out if o[0]>40.3][:14]:
    b=io.BytesIO(); i.save(b,'JPEG',quality=70); print(f'PNG white{w}@{t:.2f} '+base64.b64encode(b.getvalue()).decode())
