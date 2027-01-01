import json
"""Spots and furniture for Ralph's painted liwan (art/sheets/room_liwan.jpg, cropped from his 1599x2000 painting at y 150..1943).
The painting is true isometric: its corner sits at picture point (380, 271) and the game's usual 2 points per cm fit its tiles.
Run: python3 art/room_liwan.py  (writes Sources/ArtOut/room_liwan.json)"""
import os
VX, VY = -190.11882426516573, -135.4596622889306
S=[];B=[]
def spot(name,x0,x1,y0,y1,z,axis='x',rows=1,w=1.0,small=False): S.append(dict(name=name,x0=x0,x1=x1,y0=y0,y1=y1,z=z,w=w,axis=axis,rows=rows,maxW=0,maxH=0,small=small))
def block(x0,x1,y0,y1,top): B.append(dict(x0=x0,x1=x1,y0=y0,y1=y1,top=top))
ZS=21
spot('sofa',10,150,24,58,ZS,'x',rows=2,w=1.6)
spot('bench',16,46,150,224,30,'y',w=0.9)
spot('table',66,104,170,230,39,'y',w=1.0)
spot('chest',170,220,12,40,38,'x',w=0.6)
spot('tray',144,180,146,180,33,'x',w=0.6)
spot('rugN',124,236,86,124,0.4,'x',rows=2,w=1.2)
spot('rugW',122,140,130,236,0.4,'y',w=0.7)
spot('rugE',196,236,128,160,0.4,'x',w=0.6)
spot('floorM',20,118,74,150,0,'x',rows=2,w=1.2)
spot('floorE',238,292,50,96,0,'x',w=0.8)
spot('pouf',164,188,214,238,20,'x',w=0.3,small=True)
spot('poufB',214,238,168,192,20,'x',w=0.3,small=True)
block(0,158,0,62,ZS); block(0,158,0,22,56)
block(0,50,130,236,30); block(0,14,130,236,70)
block(60,110,160,236,39)
block(160,222,0,42,38)
block(136,186,136,186,33)
block(160,192,210,242,20); block(210,242,164,196,20)
block(243,270,120,150,62)
block(224,246,24,46,58)
spec=dict(itemScale=1.4,w=760,h=852,zoom=2.0,vx=round(VX,2),vy=round(VY,2),surfaces=S,blocks=B)
json.dump(spec,open(os.path.join(os.path.dirname(__file__), '..', 'Sources', 'ArtOut', 'room_liwan.json'), 'w'),indent=1)
