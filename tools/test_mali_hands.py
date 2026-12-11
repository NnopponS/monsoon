"""Verify actual exported GLB surfaces against the original; no exporter imports used."""
import json,struct,sys
from pathlib import Path
import numpy as np
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
def load(p):
    b=Path(p).read_bytes();n=struct.unpack_from('<I',b,12)[0]
    g=json.loads(b[20:20+n]);buf=b[n+28:]
    def acc(i):
        a=g['accessors'][i];v=g['bufferViews'][a['bufferView']];dim={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']]
        return np.frombuffer(buf,{5121:'u1',5123:'<u2',5126:'<f4'}[a['componentType']],count=dim*a['count'],offset=a.get('byteOffset',0)+v.get('byteOffset',0)).reshape(-1,dim)
    return g,acc
def test(before,after):
    g0,a0=load(before);g,a=load(after)
    for key in ('animations','nodes','skins'):assert g0[key]==g[key],key
    for key in ('textures','images','samplers','materials'):assert g[key][:len(g0[key])]==g0[key],key
    for i,x in enumerate(g0['accessors']):assert np.array_equal(a0(i),a(i)),i
    prs=g['meshes'][0]['primitives'];orig=g0['meshes'][0]['primitives']
    assert len(prs)==len(orig)+2
    rawtri=aftertri=0
    for o,n in zip(orig,prs):
        j=a(o['attributes']['JOINTS_0']);weights=a(o['attributes']['WEIGHTS_0']);strong=j[np.arange(len(j)),np.argmax(weights,axis=1)]
        faces=a0(o['indices']).reshape(-1,3);saved=a(n['indices']).reshape(-1,3)
        expected=faces[~np.isin(strong[faces],[8,15]).all(1)]
        assert np.array_equal(saved,expected)
        rawtri+=len(faces);aftertri+=len(saved)
    assert rawtri-aftertri==692
    for side,pr in enumerate(prs[-2:]):
        at=pr['attributes'];p=a(at['POSITION']);normal=a(at['NORMAL']);j=a(at['JOINTS_0']);wt=a(at['WEIGHTS_0']);tri=a(pr['indices']).reshape(-1,3)
        assert np.all(j[:,0]==[8,15][side]) and np.all(wt[:,0]==1) and np.all(wt[:,1:]==0)
        assert np.allclose(np.linalg.norm(normal,axis=1),1,atol=.0001)
        assert np.isfinite(p).all() and len(tri)<2500
        e=np.concatenate([tri[:,[0,1]],tri[:,[1,2]],tri[:,[2,0]]]);edges,count=np.unique(np.sort(e,1),axis=0,return_counts=True)
        assert (count==2).all(), 'non-manifold edge'
        adj=coo_matrix((np.ones(len(edges)),(edges[:,0],edges[:,1])),shape=(len(p),len(p)))
        assert connected_components(adj,directed=False)[0]==1,'not a single continuous hand surface'
        cross=np.cross(p[tri[:,1]]-p[tri[:,0]],p[tri[:,2]]-p[tri[:,0]])
        assert (cross*normal[tri].mean(1)).sum(1).mean()>0,'face winding vs normals'
        theta=np.deg2rad([22,31][side]);M=np.array([[0,0,[-1,1][side]],[np.sin(theta),-np.cos(theta),0],[-np.cos(theta),-np.sin(theta),0]])
        anchor=np.array([-.2359731,.8940676,-.08251166]) if not side else np.array([.24967508,.8940409,-.13892424])
        uvw=((p-anchor)@M)*1000
        def pass_section(axis,depth):
            values=uvw[:,axis]
            cuts=(values[tri]<depth).sum(1)
            cells=tri[(cuts>0)&(cuts<3)]
            # Section contour graph: each cut triangle connects its two cut edges;
            # use actual edge ids, not a distance heuristic.
            rings=[];ends={}
            for t in cells:
                keys=[]
                for ai,bi in [(0,1),(1,2),(2,0)]:
                    ia,ib=t[ai],t[bi]
                    if (values[ia]<depth)!=(values[ib]<depth):
                        key=tuple(sorted((int(ia),int(ib))));keys.append(ends.setdefault(key,len(ends)))
                assert len(keys)==2
                rings.append(keys)
            links=np.array(rings)
            return connected_components(coo_matrix((np.ones(len(links)),(links[:,0],links[:,1])),shape=(len(ends),len(ends))),directed=False)[0]
        assert pass_section(1,100)==4,'not four separate long fingers at digit plane'
        assert pass_section(0,46)==1 and uvw[:,0].max()>52,'missing separate opposed thumb at radial margin'
        assert .004<(p[:,1].max()-anchor[1])<.009,'wrist does not overlap original arm end'
        print(['L','R'][side],f'{len(p)} vertices / {len(tri)} triangles; watertight single surface; four separate finger contour loops at 100 mm, isolated radial thumb; wrist overlaps arm in Y by {(p[:,1].max()-anchor[1])*1000:.1f} mm')
    print(f'Old hand triangles removed {rawtri-aftertri}/692. All original non-hand triangles, animation channels, skin, nodes, bind matrices and source accessor bytes unchanged.')
if __name__=='__main__':test(*sys.argv[1:])
