"""python tools/swim.py captures/<dir> x,y,w,h (needs cv2), on a full-size strip of 25 frames 1/24 s apart : how much the picture wobbles beyond steady motion. Dense flow frame to frame, a plane fitted over the box, then the change of what is left from frame to frame"""
import sys, glob, numpy as np, cv2
x,y,w,h=map(int,sys.argv[2].split(','))
f=sorted(glob.glob(sys.argv[1]+'/[0-9]*.png'))
g=[cv2.cvtColor(cv2.imread(p)[y:y+h,x:x+w],cv2.COLOR_BGR2GRAY) for p in f]
g=[np.clip(a.astype(np.float32)*3,0,255).astype(np.uint8) for a in g]
Y,X=np.mgrid[0:h,0:w].astype(np.float32); A=np.stack([X.ravel()/w-.5,Y.ravel()/h-.5,np.ones(w*h)],1)
R=[]
for a,b in zip(g,g[1:]):
    fl=cv2.calcOpticalFlowFarneback(a,b,None,0.5,3,13,4,5,1.1,0)
    r=np.zeros_like(fl)
    for c in range(2):
        v=fl[...,c].ravel(); k=np.linalg.lstsq(A,v,rcond=None)[0]; r[...,c]=(v-A@k).reshape(h,w)
        if len(R)==0: print('steady motion',c,'px a frame',np.round(k,2))
    R.append(r)
R=np.array(R); T=np.abs(np.diff(R,axis=0)); m=np.hypot(T[...,0],T[...,1])
tex=cv2.GaussianBlur(np.hypot(cv2.Sobel(g[0],cv2.CV_32F,1,0),cv2.Sobel(g[0],cv2.CV_32F,0,1)),(0,0),4); on=tex>np.percentile(tex,60)
print('wobble px a frame: mean %.3f  p95 %.3f  p99 %.3f'%(m[:,on].mean(),np.percentile(m[:,on],95),np.percentile(m[:,on],99)))
print('per frame',' '.join('%.2f'%v for v in np.percentile(m[:,on],95,axis=1)))
s=m.mean(0); cv2.imwrite(sys.argv[1]+'/swim.png',np.clip(s*400,0,255).astype(np.uint8))
