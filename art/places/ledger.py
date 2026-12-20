"""Compare the counter material and the shader's projected triangle inputs."""
from pathlib import Path
import struct
import sys

HERE = Path(__file__).resolve().parent
sys.dont_write_bytecode = True
sys.path.insert(0,str(HERE.parent))
from check_models import glb


def ledger(path):
    doc = glb(path)
    data = path.read_bytes()
    base = 28 + struct.unpack_from("<I",data,12)[0]

    def values(index):
        a = doc["accessors"][index]
        view = doc["bufferViews"][a["bufferView"]]
        offset = base + view.get("byteOffset",0) + a.get("byteOffset",0)
        fmt = struct.Struct("<"+{5121:"B",5123:"H",5125:"I",5126:"3f"}[a["componentType"]])
        stride = view.get("byteStride",fmt.size)
        return [fmt.unpack_from(data,offset+i*stride) for i in range(a["count"])]

    mesh, = [n["mesh"] for n in doc["nodes"] if n.get("name")=="Counter_and_ledger"]
    slot, = [(i,p) for i,p in enumerate(doc["meshes"][mesh]["primitives"])
             if doc["materials"][p["material"]]["name"]=="paper"]
    index, p = slot
    positions = values(p["attributes"]["POSITION"])
    normals = values(p["attributes"]["NORMAL"])
    corners = []
    for i, in values(p["indices"]):
        x,y,z = positions[i]
        corners.append((normals[i][1]>=.75,round((.235-x)/.370,5),round((3.345-z)/.25,5),round(y,5)))
    return index, sorted(corners)


if __name__=="__main__":
    assets = HERE.parents[1]/"assets"
    source = ledger(assets/"ch1_mali/mali_house.glb")
    staged = ledger(HERE/"exports/mali_house.glb")
    assert source==staged, "Ledger surface index, projection or normal mask changed"
    tops = sum(v[0] for v in staged[1])
    assert tops and (assets/"ch1_polish_world/mali_dispatch_spread.jpg").is_file()
    print("Ledger paper slot",staged[0],"matched",len(staged[1]),"corners including",tops,"page-top corners")
