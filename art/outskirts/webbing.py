"""Build a continuous canvas ribbon around the upper arm with a second rim tie."""
from mathutils import Vector
from pier import node, xyz
import bpy


def textile(root,cloth,edge):
    # Two rounds of corner cutting round the turn without overshooting the guide.
    path = [(.131,.094,0),(-.013,.23,.071),(-.05,.362,.167),
            (-.060,.409,.261),(-.041,.402,.391),(.033,.344,.451),
            (.140,.250,.432),(.155,.134,.206),(.131,.094,0)]
    main = [xyz(p) for p in path[1:]]
    for _ in range(2):
        main = [main[0]]+[a.lerp(b,t) for a,b in zip(main,main[1:]) for t in (.18,.82)]+[main[-1]]
    verts,faces,slots = [],[],[]
    for line,width in ((main,.016),([xyz(path[0]),main[0]],.009),
                       ([xyz((-.131,.094,0)),main[0]],.009)):
        base = len(verts)
        for i,p in enumerate(line):
            tangent = (line[min(i+1,len(line)-1)]-line[max(i-1,0)]).normalized()
            radial = p-Vector((0,-.30,.206))
            side = tangent.cross(radial).normalized()
            normal = side.cross(tangent)
            for u,v in ((-1,-1),(-1,1),(-.74,1),(.74,1),(1,1),(1,-1)):
                verts.append(p+side*(width*u)+normal*(v*.003))
            if i:
                for j in range(6):
                    a = base+6*(i-1)+j
                    b = base+6*(i-1)+(j+1)%6
                    faces.append((a,a+6,b+6,b))
                    slots.append(1 if j in (1,3) else 0)
        faces.extend([tuple(range(base,base+6)),tuple(reversed(range(len(verts)-6,len(verts))))])
        slots.extend([0,0])
    mesh = bpy.data.meshes.new("WovenWebbing")
    mesh.from_pydata(verts,[],[f[::-1] for f in faces])
    mesh.materials.append(cloth)
    mesh.materials.append(edge)
    for poly,index in zip(mesh.polygons,slots):
        poly.material_index = index
    node("BoundSling",root,data=mesh)
