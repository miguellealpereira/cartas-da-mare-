"""Generate the game's editable-source, flat-shaded coastal GLB collection."""
import argparse
import math
import random
from pathlib import Path
from model_geometry import Model, TAU, add, scale

WOOD = "705042"
CEDAR = "a36e4b"
OAK = "b78b5f"
DARK = "28393c"
INK = "24363f"
TEAL = "397476"
FOAM = "d8d7ba"
RUST = "a45840"
SLATE = "475e65"
STONE = ["465657","576263","6a7067","555a60"]
BRASS = "bc8b49"
GLASS = "406575"
AMBER = "ffc274+"


def window(m,x,y,z,w,h,lit=True):
    m.box((x,y,z),(w+.12,h+.12,.10),WOOD)
    m.box((x,y,z+.055),(w,h,.025), "e4a75c+" if lit else GLASS)
    m.box((x,y,z+.085),(.045,h,.03),FOAM)
    m.box((x,y,z+.085),(w,.045,.03),FOAM)


def roof(m, x, y, z, width, depth, rise, palette):
    for side in (-1,1):
        for row in range(6):
            for column in range(8):
                x0 = x + side * width * row/12
                x1 = x + side * width * (row+1)/12
                y0 = y + rise * (1-row/6)
                y1 = y + rise * (1-(row+1)/6)
                z0 = z + depth*(column/8-.5)
                z1 = z + depth*((column+1)/8-.5)
                corners = [(x0,y0,z0),(x0,y0,z1),(x1,y1,z1),(x1,y1,z0)]
                m.polygon(corners if side>0 else corners[::-1],palette[(row+column*3+side)%len(palette)])
    # The tiles are the exterior. A separate underside and fascias give the
    # overhang thickness and keep it visible from beneath.
    for side in (-1, 1):
        ridge_front = (x, y + rise, z + depth/2)
        ridge_back = (x, y + rise, z - depth/2)
        eave_front = (x + side * width/2, y, z + depth/2)
        eave_back = (x + side * width/2, y, z - depth/2)
        upper = [ridge_back, ridge_front, eave_front, eave_back]
        lower = [(a, b - .13, c) for a, b, c in upper]
        m.polygon(lower[::-1] if side > 0 else lower, WOOD)
        for first, last in [(0, 3), (3, 2), (2, 1)]:
            face = [upper[first], upper[last], lower[last], lower[first]]
            m.polygon(face if side > 0 else face[::-1], WOOD)
    m.rod((x,y+rise,z-depth/2),(x,y+rise,z+depth/2),.10,palette[0])


def house(m, x, y, z, width, depth, height, finish, tiles):
    m.box((x,y+.24,z),(width+.2,.48,depth+.2),"66685d")
    m.box((x,y+.25+height/2,z),(width,height,depth),finish)
    front = z + depth/2
    for level in range(1,5):
        m.box((x,y+level*height/5,front+.024),(width,.045,.055),CEDAR)
    for side in (-1,1):
        m.box((x+side*(width/2-.07),y+height*.53,front+.06),(.15,height+.2,.16),WOOD)
        window(m,x+side*width*.28,y+height*.61,front+.09,width*.20,height*.32)
        gable = [(x-width/2,y+height+.16,z+side*depth/2),
                 (x+width/2,y+height+.16,z+side*depth/2),
                 (x,y+height+.27+width*.36,z+side*depth/2)]
        m.polygon(gable if side>0 else gable[::-1], finish)
    m.box((x,y+height*.37,front+.11),(width*.17,height*.70,.18),DARK)
    m.box((x+width*.043,y+height*.33,front+.217),(.08,.08,.055),BRASS)
    m.box((x,y+.17,front+.31),(width*.30,.18,.55),STONE[1])
    roof(m,x,y+height+.27,z,width+.45,depth+.65,width*.36,tiles)


def cottage():
    m=Model()
    house(m,0,0,0,8.0,5.75,5.35,"bcb38e",["7b4a45","8f5548","734750","9c5e4c"])
    house(m,4.25,0,-.72,3.4,3.5,3.0,"92957e",["536366","596c71","496062"])
    m.box((-2.3,7.35,-1.1),(.75,2.6,.82),STONE[1])
    for y in (6.6,7.1,7.6,8.1,8.55):
        m.box((-2.3,y,-1.1),(.80,.065,.86),STONE[3])
    m.box((-2.3,8.73,-1.1),(1.0,.24,1.0),STONE[0])
    return m


def boathouse():
    m=Model()
    for x in (-1.95,1.95):
        for z in (-3.6,-1.1,1.4,3.6):
            m.rod((x,-.93,z),(x,2.72,z),.16,WOOD,sides=5)
        m.box((x,.24,-.04),(.17,.3,7.7),CEDAR)
    m.box((0,.208,-.12),(4.57,.11,7.59),WOOD)
    for i in range(15):
        m.box((0,.31,3.45-i*.51),(4.6,.15,.485),[WOOD,CEDAR,OAK][i%3])
    for x in (-2.14,2.14):
        m.box((x,1.375,-1.64),(.08,1.84,4.88),DARK)
        for i in range(8):
            m.box((x,.57+i*.23,-1.64),(.12,.22,4.9),[TEAL,"527477","44706a"][i%3])
    roof(m,0,2.46,-.55,5.0,8.5,1.48,[SLATE,"586c6b","3d535b"])
    for x in (-1.83,1.83):
        m.rod((x,1.5,3.4),(x,2.62,2.25),.1,WOOD)
    m.box((0,2.40,3.60),(4.4,.26,.24),FOAM)
    return m


def lighthouse():
    m=Model()
    x,z=-3.6,-.6
    m.rings([(x,-.04,z,4.9,4.7),(x,.65,z,4.65,4.4),(x,1.35,z,3.9,3.8)],9,STONE,noise=.13)
    for i in range(11):
        y=1.0+i*1.83
        r=3.23-i*.092
        tone=["d6d0aa","c3be9d","c9c7ad"] if i not in (3,7) else [RUST,"995648","a45e49"]
        m.rings([(x,y,z,r,r),(x,y+1.81,z,r-.08,r-.08)],12,tone,phase=.12)
    for y,r in [(1.68,3.32),(20.75,2.48),(21.49,3.18),(22.15,3.34)]:
        m.rings([(x,y,z,r,r),(x,y+.26,z,r+.13,r+.13)],12,STONE)
    for i in range(12):
        a=TAU*i/12
        b=TAU*(i+1)/12
        rim=(x+3.12*math.cos(a),22.35,z+3.12*math.sin(a))
        next_rim=(x+3.12*math.cos(b),23.42,z+3.12*math.sin(b))
        m.rod(rim,add(rim,(0,1.07,0)),.058,INK)
        m.rod(add(rim,(0,1.07,0)),next_rim,.06,INK)
        column=(x+1.80*math.cos(a),22.35,z+1.80*math.sin(a))
        m.rod(column,add(column,(0,4.35,0)),.115,TEAL)
    m.origins["lens_lens"]=(x,25.32,z)
    m.rings([(x,23.99,z,.98,.98),(x,24.66,z,1.20,1.20),
             (x,26.18,z,1.17,1.17),(x,26.50,z,.88,.88)],12,[BRASS],"lens_lens")
    m.rings([(x,26.78,z,2.48,2.48),(x,27.53,z,1.86,1.86),
             (x,28.56,z,.79,.79),(x,29.20,z,.18,.18)],12,[TEAL,DARK,SLATE])
    m.rod((x,29.18,z),(x,29.66,z),.08,BRASS)
    house(m,2.25,.18,1.23,5.4,5.0,3.4,FOAM,["566e6b","4e6265","6b7770"])
    return m


def jetty():
    m=Model()
    for row in range(37):
        z=.86-row*.264
        m.box((.09,.82,z),(1.83,.15,.249),[CEDAR,"91654e","85614c",OAK][row%4])
        for x in (-.57,.75):
            m.box((x,.900,z),(.036,.014,.036),INK)
    for x in (-.63,.81):
        m.box((x,.61,-3.95),(.21,.24,9.68),WOOD)
        for z in (.56,-1.68,-3.97,-6.23,-8.51):
            m.rod((x,-4.10,z),(x,.93,z),.145,WOOD,sides=7)
            m.rod((x,.22,z),(x,.26,z),.155,TEAL)
    for z in (-1.68,-6.23):
        m.rod((-.62,-.6,z),(.81,.51,z),.076,CEDAR)
    return m


def boulder():
    m=Model()
    m.rings([(0,-.08,0,.57,.62),(-.07,.20,.04,.74,.72),
             (.04,.52,-.12,.60,.56),(-.03,.74,-.19,.28,.35)],8,STONE,noise=.17,phase=.19)
    return m


def cliff():
    m=Model()
    for i in range(9):
        x=(i-4)*3.6
        y=17+5*math.sin(i*.82)
        z=-2+1.3*math.cos(i*.73)
        m.rings([(x,-2,z,3.6,4),(x-.4,y*.45,z-.28,3.2,3.2),
                 (x+.5,y-.95,z-.7,2.8,2.52),(x+.5,y,z-.7,1.7,2.0)],
                6,STONE,noise=.20,phase=i*.82)
    return m


def tree(orchard=False):
    m=Model()
    rng=random.Random(818 if orchard else 511)
    height=4.7 if orchard else 19.8
    radius=.27 if orchard else .57
    m.rings([(0,-.16,0,radius*1.85,radius*1.65),(0,.65,0,radius,radius),
             (.20,height*.52,-.19,radius*.61,radius*.54),
             (.12,height*.92,-.29,.06,.06)],8,[WOOD,"80634c","655443"],noise=.10)
    if orchard:
        for i in range(7):
            angle=i*2.4
            tip=(1.58*math.cos(angle),2.66+i*.205,1.43*math.sin(angle))
            m.rod((.10,1.38+i*.19,-.10),tip,.123,WOOD,end_radius=.045)
            x,y,z=tip
            greens=["617b50","71864e","446952","506e4d"]
            m.oval((x,y+.28,z),(1.14,.91,1.08),greens,sides=7,noise=.21)
            for j in range(4):
                fruit=(x+.73*math.cos(j*1.7+i),y+rng.uniform(-.51,.22),z+.86*math.sin(j*1.7+i))
                m.oval(fruit,(.123,.127,.125),[RUST,"b46b45"],sides=6)
    else:
        for level in range(7):
            y=5.7+level*2.0
            reach=5.2*(1-level*.111)
            for branch in range(4):
                angle=level*1.27+TAU*branch/4
                tip=(reach*math.cos(angle),y-.30,reach*math.sin(angle))
                m.rod((.07,y-.48,-.10),tip,.186,WOOD,end_radius=.044)
                tuft=scale((tip[0],0,tip[2]),.64)
                m.oval((tuft[0],y+.25,tuft[2]),(reach*.56,1.38,reach*.50),
                       ["3c644f","426e54","547454","385e54"],sides=7,noise=.28)
        m.oval((.22,18.8,-.22),(1.63,1.81,1.54),["4f7955","60835c","406551"],sides=7,noise=.15)
    return m


def crate():
    m=Model()
    for i in range(5):
        y=.065+i*.117
        for z in (-.283,.283):
            m.box((0,y,z),(.57,.11,.051),[CEDAR,OAK,WOOD][i%3])
        for x in (-.283,.283):
            m.box((x,y,0),(.05,.11,.57),[WOOD,CEDAR,OAK][i%3])
        m.box((-.238+i*.119,.575,0),(.11,.059,.57),[CEDAR,WOOD][i%2])
    for x in (-.252,.252):
        for z in (-.295,.295):
            m.box((x,.31,z),(.08,.59,.046),DARK)
            for y in (.14,.49):
                m.box((x,y,z*1.07),(.026,.026,.012),BRASS)
    return m


def logs():
    m=Model()
    for index,(y,z) in enumerate([(.29,-.63),(.28,-.02),(.30,.57),(.70,-.30),(.72,.28),(.99,.04)]):
        r=.25 if index<3 else .22
        a=(-2.3-(index%3)*.09,y,z)
        b=(2.39+(index%2)*.15,y+.036,z+.07)
        m.rod(a,b,r,WOOD,sides=9,end_radius=r*.90)
        for d in (-1,1):
            tip=a if d<0 else b
            for k,color in enumerate([CEDAR,OAK,WOOD]):
                q=d*(.018+k*.009)
                m.rod(add(tip,(q,0,0)),add(tip,(q+d*.011,0,0)),r*(.87-k*.22),color,sides=9)
    return m


def lantern():
    m=Model()
    m.rings([(0,.002,0,.066,.066),(0,.035,0,.078,.078),(0,.049,0,.065,.065)],8,[INK,BRASS])
    m.rings([(0,.052,0,.049,.049),(0,.153,0,.060,.060),(0,.186,0,.05,.05)],
            8,["d08b44+","ffc783+","e6a15c+"])
    for i in range(6):
        angle=TAU*i/6
        radial=(.061*math.cos(angle),0,.061*math.sin(angle))
        m.rod(add(radial,(0,.041,0)),add(radial,(0,.192,0)),.006,BRASS)
    m.rings([(0,.186,0,.072,.072),(0,.220,0,.065,.065),(0,.242,0,.027,.027)],8,[INK,BRASS])
    for i in range(8):
        a=math.pi*i/8
        b=math.pi*(i+1)/8
        m.rod((.038*math.cos(a),.239+.061*math.sin(a),0),
              (.038*math.cos(b),.239+.061*math.sin(b),0),.005,BRASS)
    m.origins["flame"]=(0,.105,0)
    m.oval((0,.105,0),(.012,.038,.012),[AMBER],"flame",sides=6)
    return m


def bell():
    m=Model()
    m.rings([(0,-.45,0,.50,.50),(0,-.34,0,.47,.47),(0,-.22,0,.36,.36),
             (0,.14,0,.25,.25),(0,.40,0,.19,.19),(0,.50,0,.08,.08)],12,
            ["8f704d",BRASS,"8f7653","817752"])
    m.rod((0,-.62,0),(0,.17,0),.057,DARK)
    m.oval((0,-.57,0),(.12,.12,.12),[BRASS,WOOD],sides=8)
    m.rod((0,.45,0),(0,.91,0),.09,INK)
    m.box((0,.91,0),(.78,.12,.25),WOOD)
    return m


def buoy():
    m=Model()
    m.rings([(0,-.92,0,.09,.09),(0,-.45,0,.18,.18),(0,-.35,0,.35,.35),
             (0,.02,0,.36,.36),(0,.23,0,.26,.26),(0,.28,0,.12,.12)],10,
            [RUST,"be7658","d2b28e","92574a"])
    m.rod((0,.13,0),(0,.82,0),.05,INK)
    m.oval((0,.74,0),(.105,.12,.095),[AMBER],sides=7)
    m.polygon([(0,.91,0),(.01,.57,0),(.25,.72,0)],TEAL)
    m.polygon([(.25,.72,0),(.01,.57,0),(0,.91,0)],TEAL)
    return m


def oven():
    m=Model()
    m.box((0,.18,0),(1.77,.36,1.9),STONE[0])
    m.rings([(0,.32,0,.76,.80),(0,1.07,0,.84,.86),(0,1.55,0,.71,.72),
             (0,1.95,-.13,.35,.36)],10,[RUST,"985d49","ae7258","7b574a"])
    m.box((0,.93,.842),(.72,.70,.13),DARK)
    for i in range(8):
        a=i*math.pi/7
        m.box((.47*math.cos(a),1.03+.47*math.sin(a),.912),(.15,.17,.18),CEDAR,pitch=a)
    m.rings([(0,1.79,-.25,.27,.28),(0,2.57,-.25,.24,.24),
             (0,2.67,-.25,.32,.32)],8,STONE)
    m.rod((-.31,.70,.932),(.22,.70,.932),.023,BRASS)
    return m


def radio():
    m=Model()
    house(m,-1.6,0,.17,5.5,4.1,2.9,"898b77",[SLATE,DARK,TEAL])
    x,z=2.1,-1.8
    for i in range(5):
        lo=3.1*i
        hi=3.1*(i+1)
        for sign in (-1,1):
            m.rod((x+sign*1.03,lo,z-.62),(x+sign*1.03,hi,z-.62),.11,INK)
            m.rod((x+sign*1.03,lo,z+.62),(x+sign*1.03,hi,z+.62),.11,INK)
            m.rod((x-sign*1.03,lo,z+sign*.62),(x+sign*1.03,hi,z+sign*.62),.075,BRASS)
        m.box((x,hi,z),(2.29,.11,1.49),TEAL)
    m.rod((x-2.8,15.2,z),(x+2.8,15.2,z),.10,INK)
    for j in range(7):
        pin=x-2.4+j*.80
        m.rod((pin,14.68,z),(pin,15.72,z),.035,BRASS)
    m.oval((x,15.73,z),(.24,.24,.24),["eb7f56+"],sides=7)
    return m


def boat():
    m=Model()
    sections=[(-2.43,.53,.70),(-2.06,.79,.72),(-1.54,.88,.77),
              (-.60,.95,.78),(.36,.96,.77),(1.25,.79,.85),
              (1.94,.55,.97),(2.34,.31,1.02),(2.65,.025,1.12)]
    # Cross sections run from stern to stem; the taper makes a deep displacement hull.
    for (z,a,y),(z2,b,y2) in zip(sections,sections[1:]):
        for side in (-1,1):
            rows=[(.06,.15,SLATE),(.58,.29,INK),(.89,.45,TEAL),(.95,.62,FOAM),(1,1,RUST)]
            for j in range(len(rows)-1):
                wa,h,c=rows[j]
                wb,h2,_=rows[j+1]
                vertices=[(side*a*wa,y*h,z),(side*b*wa,y2*h,z2),
                          (side*b*wb,y2*h2,z2),(side*a*wb,y*h2,z)]
                m.polygon(vertices if side<0 else vertices[::-1],c)
            top = [(side*a,y,z),(side*b,y2,z2)]
            inner = [(side*a*.91,y*.71,z),(side*b*.91,y2*.71,z2)]
            liner = [top[0],top[1],inner[1],inner[0]]
            m.polygon(liner[::-1] if side > 0 else liner, WOOD)
            m.rod((side*a,y,z),(side*b,y2,z2),.047,CEDAR)
        m.polygon([(-a*.91,y*.71,z),(-b*.91,y2*.71,z2),
                   (b*.91,y2*.71,z2),(a*.91,y*.71,z)],WOOD)
        for plank in range(6):
            left = -.91 + plank*.303 + .009
            right = left + .283
            m.polygon([(a*left,y*.71+.008,z+.009),(b*left,y2*.71+.008,z2-.009),
                       (b*right,y2*.71+.008,z2-.009),(a*right,y*.71+.008,z+.009)],
                      [OAK,CEDAR,"957357"][plank%3])
        m.polygon([(-a*.06,y*.15,z),(a*.06,y*.15,z),
                   (b*.06,y2*.15,z2),(-b*.06,y2*.15,z2)],INK)
    # Close the ends of the shell and join the inner walls across the stern.
    for end, reverse in [(sections[0], True), (sections[-1], False)]:
        z, width, y = end
        profile = [(-width, y, z), (-width*.89, y*.45, z), (-width*.06, y*.15, z),
                   (width*.06, y*.15, z), (width*.89, y*.45, z), (width, y, z)]
        m.polygon(profile[::-1] if reverse else profile, TEAL)
        inside = [(-width, y, z), (-width*.91, y*.71, z),
                  (width*.91, y*.71, z), (width, y, z)]
        m.polygon(inside if reverse else inside[::-1], WOOD)
    # Wheelhouse windows are deep set, with separate rails, gutters and trim.
    m.box((0,1.07,-.44),(1.49,.69,1.51),FOAM)
    m.box((0,1.83,-.40),(1.63,.12,1.68),TEAL)
    m.box((0,1.915,-.40),(1.51,.075,1.53),"4c787d")
    m.box((0,1.60,-.455),(1.49,.39,1.50),FOAM)
    for x in (-.49,0,.49):
        window(m,x,1.49,.335,.42,.38,False)
    for x in (-.763,.763):
        for j in range(3):
            z=-.86+j*.47
            m.box((x,1.49,z),(.070,.45,.422),CEDAR)
            m.box((x*1.057,1.51,z),(.035,.36,.34),GLASS)
        m.box((x,.89,-.48),(.065,.11,1.55),RUST)
    window(m,0,1.48,-1.228,.59,.39,False)
    m.rod((-.41,1.96,-.83),(-.41,2.68,-.83),.034,INK)
    m.rod((-.63,2.40,-.83),(.16,2.40,-.83),.020,BRASS)
    m.oval((-.41,2.65,-.83),(.078,.080,.078),[AMBER],sides=7)
    m.rod((.37,1.96,-.89),(.37,2.24,-.89),.087,SLATE)
    for sign in (-1,1):
        for z in (1.00,1.61,2.14):
            x=sign*(1.01-.39*z)
            m.rod((x,.76,z),(x,.99+.065*z,z),.021,BRASS)
        m.rod((sign*.66,1.065,1.0),(sign*.18,1.15,2.17),.025,SLATE)
        m.rod((sign*.18,1.15,2.17),(0,1.22,2.62),.025,SLATE)
        for z in (-1.51,-.37):
            x=sign*.91
            m.oval((x,.54,z),(.115,.19,.19),[INK,DARK],sides=8)
            m.rod((x,.70,z),(sign*.81,.92,z+.05),.023,OAK)
    m.box((0,.86,-1.77),(.87,.20,.31),WOOD)
    m.box((0,.985,-1.77),(.94,.07,.35),CEDAR)
    return m


def courier():
    m=Model()
    for side in (-1,1):
        x=side*.147
        m.box((x,-.80,.04),(.22,.27,.43),DARK)
        m.rod((x,-.68,0),(x,-.23,0),.107,INK,end_radius=.13)
        m.rod((side*.36,-.35,.055),(side*.28,.15,0),.095,TEAL,end_radius=.113)
        m.oval((side*.36,-.43,.070),(.085,.113,.082),["af7656","cd936a"],sides=7)
    m.rings([(0,-.31,0,.27,.14),(0,-.10,0,.29,.16),
             (0,.22,.01,.30,.17),(0,.28,.01,.16,.13)],8,[TEAL,"446a6b","567977"])
    m.rod((0,.23,.01),(0,.43,.01),.11,"ad775b")
    m.oval((0,.54,.018),(.197,.228,.163),["c38c65","db9e72","9e6c53"],sides=9)
    m.oval((0,.57,.155),(.065,.074,.057),["c9926b"],sides=6)
    for x in (-.074,.074):
        m.box((x,.57,.164),(.053,.028,.031),DARK)
    m.rings([(0,.680,.01,.225,.20),(0,.79,-.015,.224,.184),
             (0,.88,-.02,.13,.13)],9,[INK,TEAL,DARK])
    m.oval((0,.710,.165),(.215,.039,.125),[INK],sides=9)
    m.box((-.23,-.17,.115),(.27,.29,.177),CEDAR)
    m.rod((.19,.24,.171),(-.24,-.10,.2),.035,OAK,sides=5)
    return m


def body_along_z(m, sections, colors, part="Geometry", sides=10):
    """Sections are (center height, longitudinal position, half-width, half-height)."""
    made = Model()
    made.rings([(0,z,-y,w,h) for y,z,w,h in sections],sides,colors,noise=.04)
    def rotate(p):
        return (p[0],-p[2],p[1])
    for tint, triangles in made.parts["Geometry"].items():
        for a,b,c,_ in triangles:
            m.polygon([rotate(a),rotate(b),rotate(c)],tint,part)


def whale():
    m=Model()
    blue=["294c58","315a66","376770","3a6774","2f5667"]
    ivory="90b8b0"
    body_along_z(m,[(2.20,-6.24,.06,.06),(2.19,-4.5,.50,.47),(2.14,-2.86,1.05,.99),
                    (2.10,-.36,1.66,1.56),(2.07,2.38,1.78,1.66),
                    (1.95,4.76,1.43,1.30),(1.97,6.12,.94,.86),(1.95,6.67,.08,.25)],blue,sides=12)
    for side in (-1,1):
        part="TailLeft" if side<0 else "TailRight"
        m.origins[part]=(0,2.2,-5.71)
        outline=[(0,2.26,-5.71),(side*1.64,2.29,-5.88),(side*2.85,2.20,-6.78),
                 (side*1.93,2.21,-7.09),(side*.62,2.18,-6.49)]
        m.wing(outline,(side*.86,2.39,-6.37),blue,ivory,part)
        part="FlipperLeft" if side<0 else "FlipperRight"
        m.origins[part]=(side*1.30,1.43,1.71)
        outline=[(side*1.24,1.46,2.61),(side*2.10,1.26,1.59),(side*4.05,.63,-.83),
                 (side*3.81,.56,-1.20),(side*1.48,1.35,.74)]
        m.wing(outline,(side*2.43,1.38,.73),blue,ivory,part)
        m.oval((side*1.42,2.15,4.26),(.115,.12,.174),["89d9c8+","678a85"],sides=7)
        m.oval((side*1.51,2.15,4.30),(.044,.064,.072),[INK],sides=6)
        for i in range(7):
            x=side*(.17+i*.15)
            m.rod((x,.56+i*.03,2.81),(x*1.12,.77+i*.024,4.78),.054,ivory)
        for i in range(5):
            m.oval((side*(1.40-i*.19),2.98-i*.12,4.66+i*.25),(.10,.095,.11),["577f7d"],sides=6)
        for i in range(12):
            z=3.20-i*.46
            x=side*(1.58+.14*math.sin(i*.7))
            y=2.36+.27*math.sin(i*.96)
            m.oval((x,y,z),(.054,.066,.11),["79c9b9+"],"Bioluminescencia",sides=5)
    m.wing([(-.15,3.16,-2.94),(.15,3.16,-2.94),(.05,4.18,-2.29),
            (0,3.52,-1.72)],(0,3.70,-2.62),blue,INK)
    m.animations["swim"]=[("TailLeft",(1,0,0),.31,5.4),("TailRight",(1,0,0),.31,5.4),
                          ("FlipperLeft",(0,0,1),-.24,5.4),("FlipperRight",(0,0,1),.24,5.4)]
    return m


def manta():
    m=Model()
    blues=["285865","347881","518f87","286470"]
    body_along_z(m,[(.0,-.48,.033,.021),(.0,-.26,.17,.062),(.01,.13,.24,.10),
                    (.014,.39,.20,.078),(.00,.54,.12,.038)],blues,sides=10)
    m.rod((0,-.016,-.37),(0,-.025,-.95),.024,TEAL,end_radius=.004)
    for side in (-1,1):
        part="WingLeft" if side<0 else "WingRight"
        m.origins[part]=(side*.155,0,.03)
        m.wing([(side*.09,0,.37),(side*.49,.015,.26),(side*.99,.02,-.061),
                (side*.62,-.008,-.191),(side*.22,-.028,-.33)],(side*.43,.068,.036),
               blues,"a7c8af",part)
        m.rod((side*.10,.018,.47),(side*.15,.039,.60),.034,TEAL,end_radius=.012)
        m.oval((side*.192,.05,.35),(.026,.020,.031),["99d4c6+"],sides=6)
        for i in range(4):
            m.oval((side*(.25+i*.137),.058-i*.010,.102-i*.04),(.021,.011,.025),["7cc6b6+"],part,sides=5)
    m.animations["swim"]=[("WingLeft",(0,0,1),.40,2.5),("WingRight",(0,0,1),-.40,2.5)]
    return m


def bird(phoenix=False):
    m=Model()
    k=1 if phoenix else .65
    feather=["a95041","d8794b","e9a35c","bd6242"] if phoenix else [FOAM,"9caeae","748b90","c9c8b7"]
    body_along_z(m,[(.14*k,-.45*k,.046*k,.036*k),(.17*k,-.24*k,.132*k,.112*k),
                    (.20*k,.03,.142*k,.151*k),(.23*k,.26*k,.095*k,.114*k)],feather,sides=9)
    m.oval((0,.31*k,.29*k),(.094*k,.095*k,.117*k),feather,sides=8)
    m.rod((0,.29*k,.37*k),(0,.25*k,.49*k),.049*k,"da9a52",end_radius=.009*k)
    for side in (-1,1):
        m.oval((side*.076*k,.326*k,.35*k),(.026*k,.022*k,.026*k),[INK],sides=6)
        part="WingLeft" if side<0 else "WingRight"
        m.origins[part]=(side*.095*k,.20*k,.07*k)
        m.wing([(side*.09*k,.20*k,.19*k),(side*.51*k,.23*k,.28*k),
                (side*1.04*k,.17*k,-.21*k),(side*.73*k,.17*k,-.30*k),
                (side*.32*k,.16*k,-.26*k)],(side*.48*k,.29*k,.016*k),feather,feather[1],part)
        for i in range(5):
            root=(side*(.33+i*.105)*k,.205*k,(-.058+i*.009)*k)
            tip=(side*(.42+i*.134)*k,.15*k,(-.38-i*.026)*k)
            tone = ["e49a54","ffd088+","de7b49"][i%3] if phoenix else [SLATE,INK,FOAM][i%3]
            m.wing([root,add(tip,(side*.052*k,0,.05*k)),tip],
                   add(root,(side*.06*k,.028*k,-.12*k)),[tone],tone,part)
        for i in range(2 if phoenix else 1):
            tip=(side*(.13+.18*i)*k,.09*k,(-.58-.15*i)*k)
            m.wing([(-.07*k,.14*k,-.20*k),(.07*k,.14*k,-.20*k),tip],
                   (side*.06*k,.19*k,-.38*k),feather,feather[1])
    duration=1.12 if phoenix else .76
    clip="wingbeat" if phoenix else "fly"
    m.animations[clip]=[("WingLeft",(0,0,1),-.59,duration),("WingRight",(0,0,1),.59,duration)]
    return m


def parrotfish():
    m=Model()
    colors=["499186","528f88","4d7f89","6d9996","648873"]
    body_along_z(m,[(.073,-.141,.015,.014),(.085,-.074,.033,.050),
                    (.083,.055,.044,.061),(.081,.151,.026,.045),(.078,.19,.009,.014)],colors)
    tail="Caudal"
    m.origins[tail]=(0,.085,-.13)
    for side in (-1,1):
        face=[(0,.08,-.12),(0,.133,-.190),(0,.090,-.171),(0,.04,-.194)]
        m.polygon(face if side<0 else face[::-1],TEAL,tail)
        m.oval((side*.029,.101,.133),(.010,.010,.009),[BRASS],sides=5)
        m.oval((side*.036,.102,.136),(.005,.006,.005),[INK],sides=5)
    m.animations["swim"]=[(tail,(0,1,0),.55,.64)]
    return m


MODELS = {
    "coastal_fishing_boat": boat, "lighthouse": lighthouse, "jetty": jetty,
    "boathouse": boathouse, "cottage": cottage, "boulder": boulder, "cliff": cliff,
    "pine": tree, "orchard": lambda: tree(True), "logs": logs, "crate": crate,
    "buoy": buoy, "bell": bell, "oven": oven, "lantern": lantern, "radio": radio,
    "courier": courier, "humpback": whale, "manta": manta,
    "phoenix": lambda: bird(True), "herring_gull": bird, "parrotfish": parrotfish,
}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output", type=Path,
                        default=Path(__file__).resolve().parents[1] / "Cartas-da-Mare-Godot/art/models")
    parser.add_argument("names", nargs="*")
    args = parser.parse_args()
    args.output.mkdir(parents=True, exist_ok=True)
    for name in args.names or MODELS:
        if name not in MODELS:
            parser.error(f"unknown asset: {name}")
        MODELS[name]().export(args.output / (name + ".glb"))


if __name__ == "__main__":
    main()
