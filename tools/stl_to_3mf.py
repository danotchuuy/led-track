#!/usr/bin/env python3
"""Pack STL files into one 3MF as the parts of a single object.

    stl_to_3mf.py -o diffuser.3mf diffuser=body.stl pattern=inlay.stl

Each STL keeps its position, so parts modelled in place stay in place. A
slicer loads the result as one object with a named part per STL, ready to
give each part its own filament. Needs only the Python standard library.
"""

import argparse
import re
import struct
import zipfile
from xml.sax.saxutils import quoteattr

# Display colours for the parts, in order. Slicers ignore or override these.
COLOURS = ["#F2F2F2", "#303030", "#D9822B", "#3B6FA0"]

CONTENT_TYPES = """<?xml version="1.0" encoding="UTF-8"?>
<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">
 <Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>
 <Default Extension="model" ContentType="application/vnd.ms-package.3dmanufacturing-3dmodel+xml"/>
</Types>
"""

RELS = """<?xml version="1.0" encoding="UTF-8"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
 <Relationship Target="/3D/3dmodel.model" Id="rel0" Type="http://schemas.microsoft.com/3dmanufacturing/2013/01/3dmodel"/>
</Relationships>
"""


def read_stl(path):
    """Return the triangles of a binary or ASCII STL as lists of 3 points."""
    data = open(path, "rb").read()
    if len(data) >= 84:
        (count,) = struct.unpack_from("<I", data, 80)
        if len(data) == 84 + 50 * count:
            return [
                [struct.unpack_from("<3f", data, 84 + 50 * i + 12 + 12 * j) for j in range(3)]
                for i in range(count)
            ]
    points = [
        tuple(float(c) for c in m)
        for m in re.findall(rb"vertex\s+(\S+)\s+(\S+)\s+(\S+)", data)
    ]
    if not points or len(points) % 3:
        raise SystemExit(f"{path}: not a readable STL")
    return [points[i:i + 3] for i in range(0, len(points), 3)]


def mesh_xml(triangles):
    """Weld shared corners and return the <mesh> element."""
    index = {}
    vertices = []
    faces = []
    for tri in triangles:
        ids = []
        for point in tri:
            key = tuple(round(c, 5) for c in point)
            if key not in index:
                index[key] = len(vertices)
                vertices.append(key)
            ids.append(index[key])
        if len(set(ids)) == 3:
            faces.append(ids)
    out = ["   <mesh>\n    <vertices>\n"]
    out += [f'     <vertex x="{x:g}" y="{y:g}" z="{z:g}"/>\n' for x, y, z in vertices]
    out.append("    </vertices>\n    <triangles>\n")
    out += [f'     <triangle v1="{a}" v2="{b}" v3="{c}"/>\n' for a, b, c in faces]
    out.append("    </triangles>\n   </mesh>\n")
    return "".join(out)


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("-o", "--output", required=True)
    ap.add_argument("parts", nargs="+", metavar="name=file.stl")
    args = ap.parse_args()

    parts = []
    for spec in args.parts:
        name, sep, path = spec.partition("=")
        if not sep:
            ap.error(f"expected name=file.stl, got {spec!r}")
        parts.append((name, read_stl(path)))

    model = [
        '<?xml version="1.0" encoding="UTF-8"?>\n'
        '<model unit="millimeter" xml:lang="en-US" '
        'xmlns="http://schemas.microsoft.com/3dmanufacturing/core/2015/02">\n'
        " <resources>\n"
        '  <basematerials id="1">\n'
    ]
    for i, (name, _) in enumerate(parts):
        model.append(
            f"   <base name={quoteattr(name)} displaycolor=\"{COLOURS[i % len(COLOURS)]}\"/>\n"
        )
    model.append("  </basematerials>\n")
    for i, (name, triangles) in enumerate(parts):
        model.append(
            f'  <object id="{i + 2}" type="model" name={quoteattr(name)} pid="1" pindex="{i}">\n'
        )
        model.append(mesh_xml(triangles))
        model.append("  </object>\n")
    whole = len(parts) + 2
    model.append(f'  <object id="{whole}" type="model">\n   <components>\n')
    model += [f'    <component objectid="{i + 2}"/>\n' for i in range(len(parts))]
    model.append("   </components>\n  </object>\n </resources>\n")
    model.append(f' <build>\n  <item objectid="{whole}"/>\n </build>\n</model>\n')

    with zipfile.ZipFile(args.output, "w", zipfile.ZIP_DEFLATED) as z:
        z.writestr("[Content_Types].xml", CONTENT_TYPES)
        z.writestr("_rels/.rels", RELS)
        z.writestr("3D/3dmodel.model", "".join(model))


if __name__ == "__main__":
    main()
