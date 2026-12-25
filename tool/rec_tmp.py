import sys,time,ctypes,io,base64
import mss
from PIL import Image
ctypes.windll.user32.SetProcessDPIAware()
stop=time.time()+float(sys.argv[1])
s=mss.mss(); m=s.monitors[1]; W,H=460,340
box={'left':m['left']+m['width']-W,'top':m['top']+m['height']-H,'width':W,'height':H}
prev=None; frames=[]; n=0; t0=time.time()
while time.time()<stop:
    r=bytes(s.grab(box).bgra); n+=1
    if r!=prev: frames.append((time.time()-t0,r)); prev=r
    time.sleep(0.004)
def look(r):
    i=Image.frombytes('RGB',(W,H),r,'raw','BGRX'); return i
base=None
out=[]
for t,r in frames:
    i=look(r); g=i.convert('L').point(lambda v:255 if v>235 else 0); white=g.histogram()[255]; out.append((t,white,i))
print(f'== {n} pictures, {len(frames)} different')
last=None
for k,(t,w,i) in enumerate(out):
    print(f'== {t:7.3f} white {w}')
top=sorted(range(len(out)),key=lambda k:-out[k][1])[:4]
for k in sorted(top):
    b=io.BytesIO(); out[k][2].save(b,'PNG'); print(f'PNG white{out[k][1]}@{out[k][0]:.2f} '+base64.b64encode(b.getvalue()).decode())
