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
# spots follow Ralph's markup: seat strip, bolster tops, bench seat, table top, chest top, brass tray, pouf tops,
# the floor between the seats, the rug round the tray, the floor in front of the bench and beside the plant
spot('sofa',14,128,26,54,ZS,'x',rows=2,w=1.6)
spot('bolsterL',2,14,20,40,30,'y',w=0.3,small=True)
spot('bolsterR',128,150,26,46,34,'x',w=0.3,small=True)
spot('bench',22,46,160,230,30,'y',w=0.9)
spot('table',70,100,168,230,39,'y',w=1.0)
spot('chest',162,212,12,38,38,'x',w=0.6)
spot('tray',152,188,140,176,28,'x',w=0.6)
spot('poufY',170,190,214,236,20,'x',w=0.3,small=True)
spot('poufB',222,244,172,192,18,'x',w=0.3,small=True)
spot('floorM',14,125,70,146,0,'x',rows=2,w=1.4)
spot('rugN',127,213,70,119,0.4,'x',rows=2,w=1.0)
spot('rugW',112,136,160,248,0.4,'y',w=0.8)
spot('floorF',35,129,248,300,0,'x',w=1.0)
spot('rugF',136,176,240,262,0.4,'x',w=0.5)
spot('rugS',190,222,194,218,0.4,'x',w=0.4)
spot('floorE',210,294,57,111,0,'x',w=0.9)
block(0,158,0,62,ZS); block(0,158,0,22,56); block(0,16,0,62,34); block(130,158,0,62,36)
block(0,50,130,236,30); block(0,14,130,236,70)
block(60,110,160,236,39)
block(160,222,0,42,38)
block(140,190,138,182,28)
block(164,196,210,242,20); block(216,248,166,198,18)
block(243,270,120,150,62)
block(224,246,24,46,58)
spec=dict(itemScale=1.12,w=760,h=852,zoom=2.0,vx=round(VX,2),vy=round(VY,2),surfaces=S,blocks=B)
json.dump(spec,open(os.path.join(os.path.dirname(__file__), '..', 'Sources', 'ArtOut', 'room_liwan.json'), 'w'),indent=1)
