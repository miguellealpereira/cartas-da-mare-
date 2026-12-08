"""Small authoring toolkit for the original Cartas da Maré glTF assets."""
import json
import math
import struct
from collections import defaultdict
from pathlib import Path

TAU = math.tau


def add(a, b):
    return tuple(x + y for x, y in zip(a, b))


def sub(a, b):
    return tuple(x - y for x, y in zip(a, b))


def scale(v, amount):
    return tuple(x * amount for x in v)


def cross(a, b):
    return (a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2],
            a[0] * b[1] - a[1] * b[0])


def unit(v):
    return scale(v, 1 / max(math.hypot(*v), 1e-12))


def linear(value):
    value /= 255
    return value / 12.92 if value < 0.04045 else ((value + 0.055) / 1.055) ** 2.4


class Model:
    def __init__(self):
        self.parts = defaultdict(lambda: defaultdict(list))
        self.origins = {}
        self.animations = {}

    def polygon(self, points, color, part="Geometry"):
        for i in range(1, len(points) - 1):
            a, b, c = points[0], points[i], points[i + 1]
            n = cross(sub(b, a), sub(c, a))
            if math.hypot(*n) > 1e-8:
                self.parts[part][color].append((a, b, c, unit(n)))

    def box(self, at, size, color, part="Geometry", pitch=0.0):
        x, y, z = scale(size, 0.5)
        vertices = [(-x,-y,-z),(x,-y,-z),(x,y,-z),(-x,y,-z),
                    (-x,-y,z),(x,-y,z),(x,y,z),(-x,y,z)]
        c, s = math.cos(pitch), math.sin(pitch)
        vertices = [add(at, (a*c-b*s,a*s+b*c,d)) for a,b,d in vertices]
        for face in [(0,3,2,1),(4,5,6,7),(0,4,7,3),(1,2,6,5),(0,1,5,4),(3,7,6,2)]:
            self.polygon([vertices[i] for i in face], color, part)

    def rings(self, profiles, sides, colors, part="Geometry", noise=0.0, phase=0.0):
        """Horizontal sections described by center and radii in the x/z plane."""
        rings = []
        for level, (x,y,z,rx,rz) in enumerate(profiles):
            ring = []
            for i in range(sides):
                angle = TAU * i / sides + phase
                f = 1 + noise * math.sin(i * 8.31 + level * 1.32)
                ring.append((x + f * rx * math.cos(angle),y,z + f * rz * math.sin(angle)))
            rings.append(ring)
        for level, (lower, upper) in enumerate(zip(rings, rings[1:])):
            for i in range(sides):
                j = (i + 1) % sides
                self.polygon([lower[i],upper[i],upper[j],lower[j]], colors[(level*3+i) % len(colors)], part)
        self.polygon(rings[0], colors[0], part)
        self.polygon(rings[-1][::-1], colors[-1], part)

    def oval(self, at, radii, colors, part="Geometry", sides=9, noise=0.0):
        x,y,z = at
        rx,ry,rz = radii
        profiles = []
        for level in range(7):
            angle = math.pi * (level/6 - .5)
            profiles.append((x,y+ry*math.sin(angle),z,rx*math.cos(angle),rz*math.cos(angle)))
        self.rings(profiles, sides, colors, part, noise)

    def rod(self, a, b, radius, color, part="Geometry", sides=7, end_radius=None):
        direction = unit(sub(b,a))
        right = unit(cross(direction,(0,1,0) if abs(direction[1]) < .9 else (1,0,0)))
        up = cross(direction,right)
        lengths = (radius, radius if end_radius is None else end_radius)
        rings = []
        for origin, r in zip((a,b),lengths):
            rings.append([add(origin,add(scale(right,r*math.cos(TAU*i/sides)),
                                         scale(up,r*math.sin(TAU*i/sides)))) for i in range(sides)])
        low, high = rings
        for i in range(sides):
            j = (i+1) % sides
            self.polygon([low[i],low[j],high[j],high[i]],color,part)
        self.polygon(low[::-1],color,part)
        self.polygon(high,color,part)

    def wing(self, outline, center, top, bottom, part="Geometry"):
        """Folded fan with a dorsal ridge and a ventral surface."""
        cx, cy, cz = center
        for i, a in enumerate(outline):
            b = outline[(i + 1) % len(outline)]
            ordered = ((b,a) if cross(sub(a,center),sub(b,center))[1] < 0 else (a,b))
            self.polygon([center,*ordered], top[i % len(top)], part)
            self.polygon([(cx,cy-.055,cz),*ordered[::-1]],bottom,part)

    def export(self, path):
        doc = {"asset":{"version":"2.0","generator":"Cartas da Maré original model workshop"},
               "scene":0,"scenes":[{"nodes":[]}],"nodes":[],"meshes":[],"materials":[],
               "buffers":[{}],"bufferViews":[],"accessors":[]}
        binary = bytearray()
        materials = {}
        nodes = {}
        def accessor(rows, kind, bounds=False):
            while len(binary) % 4:
                binary.append(0)
            offset = len(binary)
            values = [tuple(r) for r in rows]
            for row in values:
                binary.extend(struct.pack("<" + "f"*len(row), *row))
            doc["bufferViews"].append({"buffer":0,"byteOffset":offset,"byteLength":len(binary)-offset})
            data = {"bufferView":len(doc["bufferViews"])-1,"componentType":5126,"count":len(rows),"type":kind}
            if bounds:
                data["min"] = [min(axis) for axis in zip(*values)]
                data["max"] = [max(axis) for axis in zip(*values)]
            doc["accessors"].append(data)
            return len(doc["accessors"])-1
        for part, colors in self.parts.items():
            origin = self.origins.get(part,(0,0,0))
            mesh = {"name":part,"primitives":[]}
            for emissive in (False, True):
                group = [(color,triangle) for color, triangles in colors.items()
                         if color.endswith("+") == emissive for triangle in triangles]
                if not group:
                    continue
                if emissive not in materials:
                    material = {"pbrMetallicRoughness":{"baseColorFactor":[1,1,1,1],
                                                       "metallicFactor":0,"roughnessFactor":0.88}}
                    if emissive:
                        material["extensions"] = {"KHR_materials_unlit":{}}
                        doc["extensionsUsed"] = ["KHR_materials_unlit"]
                    doc["materials"].append(material)
                    materials[emissive] = len(doc["materials"])-1
                positions = []
                normals = []
                tints = []
                for color,(a,b,c,n) in group:
                    tint = tuple(linear(int(color[i:i+2],16)) for i in (0,2,4))
                    positions.extend(sub(p,origin) for p in (a,b,c))
                    normals.extend((n,n,n))
                    tints.extend((tint,tint,tint))
                mesh["primitives"].append({"attributes":{"POSITION":accessor(positions,"VEC3",True),
                    "NORMAL":accessor(normals,"VEC3"),"COLOR_0":accessor(tints,"VEC3")},
                    "material":materials[emissive]})
            doc["meshes"].append(mesh)
            node = {"name":part,"mesh":len(doc["meshes"])-1}
            if origin != (0,0,0):
                node["translation"] = origin
            nodes[part] = len(doc["nodes"])
            doc["scenes"][0]["nodes"].append(nodes[part])
            doc["nodes"].append(node)
        if self.animations:
            doc["animations"] = []
        for clip, channels in self.animations.items():
            animation = {"name":clip,"channels":[],"samplers":[]}
            for name, axis, amplitude, duration in channels:
                frames = [(0,),(.25*duration,),(.5*duration,),(.75*duration,),(duration,)]
                spins = []
                for step in (0,1,0,-1,0):
                    half = step * amplitude * .5
                    spins.append((*scale(axis,math.sin(half)),math.cos(half)))
                animation["samplers"].append({"input":accessor(frames,"SCALAR",True),
                                               "output":accessor(spins,"VEC4"),"interpolation":"LINEAR"})
                animation["channels"].append({"sampler":len(animation["samplers"])-1,
                                                "target":{"node":nodes[name],"path":"rotation"}})
            doc["animations"].append(animation)
        doc["buffers"][0]["byteLength"] = len(binary)
        metadata = json.dumps(doc,separators=(",",":")).encode()
        metadata += b" " * (-len(metadata) % 4)
        header = struct.pack("<4sII", b"glTF", 2, 28+len(metadata)+len(binary))
        Path(path).write_bytes(header + struct.pack("<I4s",len(metadata),b"JSON") + metadata
                              + struct.pack("<I4s",len(binary),b"BIN\0") + binary)
