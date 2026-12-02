#!/usr/bin/env python3
"""Paints the path to the LeConte Memorial Lodge into Housekeeping Camp's
ground: from Southside Drive down the lodge's east side and round to its
steps, in the ground painter's decomposed-granite "trail" ramp (so snow
treads it like any trail). The builder (build_valley_floor.gd,
_housekeeping_camp) lays the same path as TRAIL tiles, so a full rebuild
paints it again. Deterministic: running it twice gives the same picture.

    python3 tools/valley/leconte_path.py
    python3 tools/normals/normals.py assets/sprites/ahwahnee/ground_housekeeping_camp.png
"""
import numpy as np, sys
from PIL import Image
p='assets/sprites/ahwahnee/ground_housekeeping_camp.png'
im=np.array(Image.open(p).convert('RGBA'))
ramp=["5c4632","725a40","88704f","9e8660","b29b71","c4ae84","d4c098","e0cfaa"]
ramp=[tuple(int(h[i:i+2],16) for i in (0,2,4)) for h in ramp]
pts=np.array([(1304,416),(1309,500),(1314,600),(1307,690),(1306,738),(1288,762),(1250,772),(1210,766),(1182,744)],float)
ys,xs=np.mgrid[300:800,1150:1340]
P=np.stack([xs,ys],-1).astype(float)
d=np.full(xs.shape,1e9)
for a,b in zip(pts[:-1],pts[1:]):
    ab=b-a; t=np.clip(((P-a)@ab)/(ab@ab),0,1)
    q=a+t[...,None]*ab; d=np.minimum(d,np.linalg.norm(P-q,axis=-1))
def h2(x,y,s): return (((x*374761393+y*668265263+s*97)>>5)&0xffff)/65535.0
bayer=np.array([0,8,2,10,12,4,14,6,3,11,1,9,15,7,13,5]).reshape(4,4)/16.0
for (yy,xx),dd in np.ndenumerate(d):
    x=xx+1150; y=yy+300
    half=9.0+2.0*h2(x//9,y//9,11)
    if dd>half or y<414: continue
    edge=(dd-(half-3))/3.0
    if edge>0 and bayer[y%4,x%4] < edge: continue
    n=h2(x//2,y//2,7)
    t=4.0-dd/half*1.8+(n-0.5)*1.6
    if h2(x,y,3)>0.93: t-=1.5
    im[y,x,:3]=ramp[int(np.clip(round(t),1,6))]; im[y,x,3]=255
Image.fromarray(im).save(p)
