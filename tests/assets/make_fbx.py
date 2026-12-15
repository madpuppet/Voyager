# Writes the binary .fbx files tests/run/assets.vc reads: python tests/assets/make_fbx.py
# square.fbx (version 7400) and square_wide.fbx (7500, 64 bit offsets): a 1 by 1 square in a Z-up file, in metres, on a
# Model that doubles its size and lifts it 1 up. Its vertices are compressed, its normals by corner and its UVs by index.
import struct, zlib, os

def prop(kind, value):
    if kind in 'CYILFD':
        return kind.encode() + struct.pack({'C': '<B', 'Y': '<h', 'I': '<i', 'L': '<q', 'F': '<f', 'D': '<d'}[kind], value)
    if kind in 'SR':
        data = value.encode() if isinstance(value, str) else value
        return kind.encode() + struct.pack('<I', len(data)) + data
    items, packed = value
    raw = struct.pack('<%d%s' % (len(items), {'i': 'i', 'l': 'q', 'f': 'f', 'd': 'd', 'b': 'B'}[kind]), *items)
    body = zlib.compress(raw) if packed else raw
    return kind.encode() + struct.pack('<III', len(items), 1 if packed else 0, len(body)) + body

def node(wide, at, name, props, children=()):
    head = 25 if wide else 13
    body = b''.join(props)
    start = at + head + len(name) + len(body)
    kids = b''
    for child in children:
        kids += child(wide, start + len(kids))
    if children:
        kids += b'\0' * head
    end = start + len(kids)
    fmt = '<QQQB' if wide else '<IIIB'
    return struct.pack(fmt, end, len(props), len(body), len(name)) + name.encode() + body + kids

def N(name, props, children=()):
    return lambda wide, at: node(wide, at, name, props, children)

def P(name, kind, *values):
    return N('P', [prop('S', name), prop('S', kind), prop('S', ''), prop('S', '')] + [prop('D' if isinstance(v, float) else 'I', v) for v in values])

def fbx(version):
    wide = version >= 7500
    settings = N('GlobalSettings', [], [N('Properties70', [], [
        P('UpAxis', 'int', 2), P('UpAxisSign', 'int', 1), P('FrontAxis', 'int', 1), P('FrontAxisSign', 'int', -1),
        P('CoordAxis', 'int', 0), P('CoordAxisSign', 'int', 1), P('UnitScaleFactor', 'double', 100.0)])])
    geometry = N('Geometry', [prop('L', 10), prop('S', 'square\0\1Geometry'), prop('S', 'Mesh')], [
        N('Vertices', [prop('d', ([0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 1.0, 1.0, 0.0, 0.0, 1.0, 0.0], True))]),
        N('PolygonVertexIndex', [prop('i', ([0, 1, 2, -4], False))]),
        N('LayerElementNormal', [prop('I', 0)], [
            N('MappingInformationType', [prop('S', 'ByPolygonVertex')]),
            N('ReferenceInformationType', [prop('S', 'Direct')]),
            N('Normals', [prop('d', ([0.0, 0.0, 1.0] * 4, True))])]),
        N('LayerElementUV', [prop('I', 0)], [
            N('MappingInformationType', [prop('S', 'ByPolygonVertex')]),
            N('ReferenceInformationType', [prop('S', 'IndexToDirect')]),
            N('UV', [prop('d', ([0.0, 0.0, 1.0, 0.0, 1.0, 1.0, 0.0, 1.0], False))]),
            N('UVIndex', [prop('i', ([0, 1, 2, 3], True))])])])
    model = N('Model', [prop('L', 20), prop('S', 'square\0\1Model'), prop('S', 'Mesh')], [N('Properties70', [], [
        P('Lcl Translation', 'Lcl Translation', 0.0, 0.0, 1.0), P('Lcl Scaling', 'Lcl Scaling', 2.0, 2.0, 2.0)])])
    objects = N('Objects', [], [geometry, model])
    connections = N('Connections', [], [
        N('C', [prop('S', 'OO'), prop('L', 10), prop('L', 20)]),
        N('C', [prop('S', 'OO'), prop('L', 20), prop('L', 0)])])
    out = b'Kaydara FBX Binary  \0\x1a\0' + struct.pack('<I', version)
    for top in (settings, objects, connections):
        out += top(wide, len(out))
    return out + b'\0' * (25 if wide else 13)

here = os.path.dirname(os.path.abspath(__file__))
open(os.path.join(here, 'square.fbx'), 'wb').write(fbx(7400))
open(os.path.join(here, 'square_wide.fbx'), 'wb').write(fbx(7500))
