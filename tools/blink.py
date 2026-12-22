"""python tools/blink.py <full-size recording at 24 fps> [how many to list] : small things that appear or vanish in one frame: 8 px blocks that step while the frames
before and after are calm. Shell bursts and strikes show up too and are meant; look at the rest"""
import subprocess, sys, numpy as np
f=sys.argv[1]; W,H=3440,1440; B=8
p=subprocess.Popen(["ffmpeg","-loglevel","error","-i",f,"-vf","format=gray","-f","rawvideo","-"],stdout=subprocess.PIPE)
prev=None; D=[]
while True:
    b=p.stdout.read(W*H)
    if len(b)<W*H: break
    a=np.frombuffer(b,np.uint8).reshape(H,W).astype(np.float32).reshape(H//B,B,W//B,B).mean(axis=(1,3))
    if prev is not None: D.append(a-prev)
    prev=a
D=np.array(D); A=np.abs(D); S=(A[1:-1]>9)&(A[:-2]<2.5)&(A[2:]<2.5)
n=S.reshape(len(S),-1).sum(1); print(f.split('/')[-1],'blocks that step alone: total',n.sum(),' frames with more than 6:',(n>6).sum(),' worst frame',n.max(),'at frame',n.argmax()+2)
for i in np.argsort(n)[::-1][:int(sys.argv[2]) if len(sys.argv)>2 else 5]:
    y,x=np.nonzero(S[i]); print('   frame',i+2,'count',n[i],'median place',int(np.median(x)*B),int(np.median(y)*B),'spread',int(x.std()*B),int(y.std()*B))
