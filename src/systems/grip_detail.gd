extends RefCounted
## Lofted closed contours in local bone space. The cut of cloth and each joint is
## modelled in cross-section; normals are shared around each contour, not faceted.
var p:=PackedVector3Array()
var n:=PackedVector3Array()
var c:=PackedColorArray()
var uv:=PackedVector2Array()
var ix:=PackedInt32Array()

func sweep(path:Array, widths:Array, depths:Array, hue:Color, reference:Vector3=Vector3.RIGHT, sides:int=12, weave:=false)->void:
	var base:=p.size()
	var rings:=path.size()
	for i in rings:
		var origin:Vector3=path[i]
		var t:Vector3=(Vector3(path[mini(i+1,rings-1)])-Vector3(path[maxi(i-1,0)])).normalized()
		var u:Vector3=(reference-t*t.dot(reference)).normalized()
		var v:=t.cross(u).normalized()
		for k in sides:
			var a:=TAU*k/sides
			var wave:=1.0+.048*cos(5.*a+.90*i) if weave else 1.
			var radius:Vector3=(u*cos(a)*float(widths[i])+v*sin(a)*float(depths[i]))*wave
			var normal:Vector3=(u*cos(a)/float(widths[i])+v*sin(a)/float(depths[i])).normalized()
			if i==0: normal=(normal-t*1.2).normalized()
			if i==rings-1: normal=(normal+t*1.2).normalized()
			p.append(origin+radius);n.append(normal)
			c.append(hue.darkened((.035 if weave else .024)*(1.+cos(a*3.+i*.7))))
			uv.append(Vector2(float(k)/sides,float(i)/(rings-1)))
		if i==0:continue
		for k in sides:
			var a:=base+(i-1)*sides+k;var b:=base+(i-1)*sides+(k+1)%sides
			ix.append_array(PackedInt32Array([a,a+sides,b+sides,a,b+sides,b]))
	for k in range(1,sides-1):
		ix.append_array(PackedInt32Array([base,base+k,base+k+1,base+(rings-1)*sides,base+(rings-1)*sides+k+1,base+(rings-1)*sides+k]))

func skin_mesh(parent:Node3D,title:String,mat:Material)->MeshInstance3D:
	var a:=[];a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=p;a[Mesh.ARRAY_NORMAL]=n;a[Mesh.ARRAY_COLOR]=c
	a[Mesh.ARRAY_TEX_UV]=uv;a[Mesh.ARRAY_INDEX]=ix
	var m:=ArrayMesh.new();m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	var node:=MeshInstance3D.new();node.name=title;node.mesh=m;node.material_override=mat
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;parent.add_child(node)
	return node
