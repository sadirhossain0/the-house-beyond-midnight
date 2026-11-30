class_name MeshKit
extends RefCounted
## Procedural meshes Godot has no primitive for: lathes, tori with arcs, swept tubes, extruded
## shapes, discs and arcs. All produce smooth normals and UVs; most surfaces in the estate use
## world-space triplanar materials, so UVs only matter for decals.

static var _cache := {}

static func cached(key: String, maker: Callable) -> Mesh:
	if not _cache.has(key): _cache[key] = maker.call()
	return _cache[key]

static func box(size: Vector3) -> Mesh:
	return cached("box%s" % size, func():
		var m := BoxMesh.new(); m.size = size; return m)

static func cyl(rt: float, rb: float, h: float, seg := 16, open := false) -> Mesh:
	return cached("cyl%.4f:%.4f:%.4f:%d:%s" % [rt, rb, h, seg, open], func():
		var m := CylinderMesh.new(); m.top_radius = rt; m.bottom_radius = rb; m.height = h; m.radial_segments = seg; m.rings = 1
		m.cap_top = not open; m.cap_bottom = not open; return m)

static func sphere(r: float, seg := 16, rings := 10, hemi := false) -> Mesh:
	return cached("sph%.4f:%d:%d:%s" % [r, seg, rings, hemi], func():
		var m := SphereMesh.new(); m.radius = r; m.height = r * (1.0 if hemi else 2.0); m.radial_segments = seg; m.rings = rings; m.is_hemisphere = hemi; return m)

static func capsule(r: float, h: float, seg := 12) -> Mesh:
	return cached("cap%.4f:%.4f:%d" % [r, h, seg], func():
		var m := CapsuleMesh.new(); m.radius = r; m.height = h + 2.0 * r; m.radial_segments = seg; m.rings = 4; return m)

static func quad(w: float, h: float) -> Mesh:
	return cached("quad%.4f:%.4f" % [w, h], func():
		var m := QuadMesh.new(); m.size = Vector2(w, h); return m)

## Lathe around +Y. points: Array of Vector2(radius, y).
static func lathe(points: Array, seg := 20, phi_start := 0.0, phi_len := TAU) -> Mesh:
	var key := "lathe%s:%d:%.3f:%.3f" % [str(points).md5_text(), seg, phi_start, phi_len]
	return cached(key, func():
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var n := points.size()
		var lens := [0.0]
		for i in range(1, n): lens.append(lens[i - 1] + (points[i] - points[i - 1]).length())
		var total := maxf(lens[n - 1], 0.0001)
		for s in seg + 1:
			var a: float = phi_start + phi_len * float(s) / seg
			var ca := cos(a); var sa := sin(a)
			for i in n:
				var p: Vector2 = points[i]
				st.set_uv(Vector2(float(s) / seg, lens[i] / total))
				st.add_vertex(Vector3(p.x * sa, p.y, p.x * ca))
		for s in seg:
			for i in n - 1:
				var a0 := s * n + i; var a1 := a0 + n
				st.add_index(a0); st.add_index(a1); st.add_index(a0 + 1)
				st.add_index(a0 + 1); st.add_index(a1); st.add_index(a1 + 1)
		st.generate_normals(); st.generate_tangents()
		return st.commit())

## Torus in the XY plane (facing +Z), with optional arc, like a ring hung on a wall.
static func torus(r: float, t: float, arc := TAU, radial := 8, tubular := 24) -> Mesh:
	return cached("torus%.4f:%.4f:%.3f:%d:%d" % [r, t, arc, radial, tubular], func():
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for j in radial + 1:
			for i in tubular + 1:
				var u := float(i) / tubular * arc
				var v := float(j) / radial * TAU
				var center := Vector3(r * cos(u), r * sin(u), 0)
				var p := Vector3((r + t * cos(v)) * cos(u), (r + t * cos(v)) * sin(u), t * sin(v))
				st.set_normal((p - center).normalized())
				st.set_uv(Vector2(float(i) / tubular, float(j) / radial))
				st.add_vertex(p)
		for j in range(1, radial + 1):
			for i in range(1, tubular + 1):
				var a := (tubular + 1) * j + i - 1; var b := (tubular + 1) * (j - 1) + i - 1
				var c := (tubular + 1) * (j - 1) + i; var d := (tubular + 1) * j + i
				st.add_index(a); st.add_index(d); st.add_index(b)
				st.add_index(b); st.add_index(d); st.add_index(c)
		st.generate_tangents()
		return st.commit())

## Tube swept along a Catmull-Rom curve through `pts`. taper: end radius multiplier.
static func tube(pts: Array, radius: float, seg := 24, radial := 6, taper := 1.0) -> Mesh:
	var key := "tube%s:%.4f:%d:%d:%.2f" % [str(pts).md5_text(), radius, seg, radial, taper]
	return cached(key, func():
		var curve := Curve3D.new()
		for i in pts.size():
			var p: Vector3 = pts[i]
			var prev: Vector3 = pts[maxi(i - 1, 0)]
			var nxt: Vector3 = pts[mini(i + 1, pts.size() - 1)]
			var tan := (nxt - prev) * 0.25
			curve.add_point(p, -tan, tan)
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var length := curve.get_baked_length()
		var up := Vector3.UP
		var prev_n := Vector3.ZERO
		for s in seg + 1:
			var t := float(s) / seg
			var p := curve.sample_baked(t * length, true)
			var p2 := curve.sample_baked(minf(t * length + 0.01, length), true)
			if s == seg: p2 = p + (p - curve.sample_baked(maxf(length - 0.01, 0.0), true))
			var tangent := (p2 - p).normalized()
			if tangent.length() < 0.5: tangent = Vector3.FORWARD
			var nrm := prev_n if prev_n != Vector3.ZERO else (up.cross(tangent).normalized() if absf(up.dot(tangent)) < 0.99 else Vector3.RIGHT)
			nrm = (nrm - tangent * nrm.dot(tangent)).normalized()
			prev_n = nrm
			var bin := tangent.cross(nrm).normalized()
			var rr := radius * lerpf(1.0, taper, t)
			for k in radial + 1:
				var a := float(k) / radial * TAU
				var dir := nrm * cos(a) + bin * sin(a)
				st.set_normal(dir); st.set_uv(Vector2(float(k) / radial, t))
				st.add_vertex(p + dir * rr)
		for s in seg:
			for k in radial:
				var a0 := s * (radial + 1) + k; var a1 := a0 + radial + 1
				st.add_index(a0); st.add_index(a1); st.add_index(a0 + 1)
				st.add_index(a0 + 1); st.add_index(a1); st.add_index(a1 + 1)
		return st.commit())

## Extrude a 2D polygon (XY) along +Z by depth, with caps facing -Z and +Z and outward sides.
static func extrude(poly: PackedVector2Array, depth: float, key := "") -> Mesh:
	var k := "ext%s:%.4f" % [key if key != "" else str(poly).md5_text(), depth]
	return cached(k, func():
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var idx := Geometry2D.triangulate_polygon(poly)
		for face in [0, 1]:
			var z := depth if face == 1 else 0.0
			var nz := Vector3(0, 0, 1.0 if face == 1 else -1.0)
			for i in range(0, idx.size(), 3):
				var vs := []
				for q in 3:
					var p := poly[idx[i + q]]
					vs.append([Vector3(p.x, p.y, z), nz, p])
				_tri(st, vs, nz)
		var n := poly.size()
		var area := 0.0
		for i in n: area += poly[i].x * poly[(i + 1) % n].y - poly[(i + 1) % n].x * poly[i].y
		var out_sign := 1.0 if area > 0.0 else -1.0   # counter-clockwise (y up): outward is the right-hand side
		for i in n:
			var a := poly[i]; var b := poly[(i + 1) % n]
			var e := (b - a).normalized()
			var nrm := Vector3(e.y, -e.x, 0) * out_sign
			var u0 := float(i) / n; var u1 := float(i + 1) / n
			_quad(st, [[Vector3(a.x, a.y, 0), nrm, Vector2(u0, 0)], [Vector3(b.x, b.y, 0), nrm, Vector2(u1, 0)],
				[Vector3(b.x, b.y, depth), nrm, Vector2(u1, depth)], [Vector3(a.x, a.y, depth), nrm, Vector2(u0, depth)]])
		st.index()   # room batches merge many meshes; non-indexed ones vanish beside indexed ones
		return st.commit())

## Flat disc (or sector) in the XY plane facing +Z with radial UVs (for clock faces, windows).
static func disc(r: float, seg := 32, start := 0.0, length := TAU) -> Mesh:
	return cached("disc%.4f:%d:%.3f:%.3f" % [r, seg, start, length], func():
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in seg:
			var a0 := start + length * float(i) / seg; var a1 := start + length * float(i + 1) / seg
			for p in [Vector2.ZERO, Vector2(cos(a1), sin(a1)), Vector2(cos(a0), sin(a0))]:   # front faces +Z
				st.set_normal(Vector3(0, 0, 1)); st.set_uv(Vector2(0.5 + p.x * 0.5, 0.5 - p.y * 0.5)); st.add_vertex(Vector3(p.x * r, p.y * r, 0))
		st.index()
		return st.commit())

## A box whose vertices are displaced by a function (for dust sheets, drapes, quilts).
static func displaced_box(size: Vector3, subdiv: Vector3i, fn: Callable, key: String) -> Mesh:
	return cached("dbox" + key, func():
		var b := BoxMesh.new(); b.size = size; b.subdivide_width = subdiv.x; b.subdivide_height = subdiv.y; b.subdivide_depth = subdiv.z
		var arrays := b.get_mesh_arrays()
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for i in verts.size(): verts[i] = fn.call(verts[i])
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_NORMAL] = null
		arrays[Mesh.ARRAY_TANGENT] = null
		var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var st := SurfaceTool.new(); st.create_from(am, 0); st.generate_normals(); st.generate_tangents()
		return st.commit())

## A plane (facing +Z) displaced by fn(Vector3)->Vector3, for curtains and drapes.
static func displaced_plane(w: float, h: float, sx: int, sy: int, fn: Callable, key: String) -> Mesh:
	return cached("dplane" + key, func():
		var q := PlaneMesh.new(); q.size = Vector2(w, h); q.subdivide_width = sx; q.subdivide_depth = sy; q.orientation = PlaneMesh.FACE_Z
		var arrays := q.get_mesh_arrays()
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for i in verts.size(): verts[i] = fn.call(verts[i])
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_NORMAL] = null; arrays[Mesh.ARRAY_TANGENT] = null
		var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var st := SurfaceTool.new(); st.create_from(am, 0); st.generate_normals(); st.generate_tangents()
		return st.commit())

## Sweep a moulding profile along a path in the XY plane. Profile points are Vector2(offset,
## depth): offset along the path's left-hand normal, depth out along +Z, ordered so the moulding's
## face is on the right as you walk the profile (from the wall, over the moulding, back to the
## wall). Corners are mitred; gentle bends such as arches shade smoothly, sharp corners and sharp
## profile turns stay crisp; open paths get end caps.
static func sweep(profile: PackedVector2Array, path: PackedVector2Array, closed := false, pkey := "") -> Mesh:
	var k := "swp%s:%s:%s" % [pkey if pkey != "" else str(profile).md5_text(), str(path).md5_text(), closed]
	return cached(k, func(): return _sweep(profile, path, closed))

static func _sweep(profile: PackedVector2Array, path: PackedVector2Array, closed: bool) -> Mesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var np := path.size(); var nk := profile.size()
	var nseg := np if closed else np - 1
	var seg_n: Array[Vector2] = []; var seg_d: Array[Vector2] = []
	for j in nseg:
		var d := (path[(j + 1) % np] - path[j]).normalized()
		seg_d.append(d); seg_n.append(Vector2(-d.y, d.x))
	var mit: Array[Vector2] = []       # offset per unit of profile offset at each path vertex
	var smooth: Array[Vector2] = []    # shading normal at the vertex, ZERO at a hard corner
	for i in np:
		var jin := (i - 1 + nseg) % nseg if closed else maxi(i - 1, 0)
		var jout := i % nseg if closed else mini(i, nseg - 1)
		var n0 := seg_n[jin]; var n1 := seg_n[jout]
		var m := (n0 + n1).normalized()
		if m.length() < 0.5: m = n0
		mit.append(m / maxf(m.dot(n0), 0.25))
		smooth.append(m if n0.dot(n1) > 0.82 else Vector2.ZERO)
	var pn: Array[Vector2] = []
	var plen: Array[float] = [0.0]
	for s in nk - 1:
		var t := (profile[s + 1] - profile[s]).normalized()
		pn.append(Vector2(-t.y, t.x))
		plen.append(plen[s] + profile[s].distance_to(profile[s + 1]))
	var cum: Array[float] = [0.0]
	for j in nseg: cum.append(cum[j] + path[j].distance_to(path[(j + 1) % np]))
	for j in nseg:
		var i0 := j; var i1 := (j + 1) % np
		var na := smooth[i0] if smooth[i0] != Vector2.ZERO else seg_n[j]
		var nb := smooth[i1] if smooth[i1] != Vector2.ZERO else seg_n[j]
		for s in nk - 1:
			var cs := []
			for c in [[i0, s, na, cum[j]], [i1, s, nb, cum[j + 1]], [i1, s + 1, nb, cum[j + 1]], [i0, s + 1, na, cum[j]]]:
				var pi: int = c[0]; var kk: int = c[1]; var nn: Vector2 = c[2]
				var pr := profile[kk]
				var p2 := path[pi] + mit[pi] * pr.x
				var n2 := _profile_normal(pn, kk, s)
				cs.append([Vector3(p2.x, p2.y, pr.y), Vector3(nn.x * n2.x, nn.y * n2.x, n2.y).normalized(), Vector2(c[3], plen[kk])])
			_quad(st, cs)
	if not closed:
		var tri := Geometry2D.triangulate_polygon(profile)
		for end in [0, np - 1]:
			var d: Vector2 = seg_d[0] if end == 0 else seg_d[nseg - 1]
			var nrm := Vector3(-d.x, -d.y, 0) if end == 0 else Vector3(d.x, d.y, 0)
			for t in range(0, tri.size(), 3):
				var vs := []
				for q in 3:
					var pr := profile[tri[t + q]]
					var p2: Vector2 = path[end] + mit[end] * pr.x
					vs.append([Vector3(p2.x, p2.y, pr.y), nrm, pr])
				_tri(st, vs, nrm)
	st.index()   # indexed, so it survives being merged into a room batch with boxes
	st.generate_tangents()
	return st.commit()

## Normal of profile segment s at its vertex k: averaged with the neighbour when the turn is
## gentle (a curve), its own when the profile turns sharply (a fillet edge).
static func _profile_normal(pn: Array[Vector2], k: int, s: int) -> Vector2:
	var o := s - 1 if k == s else s + 1
	if o >= 0 and o < pn.size() and pn[o].dot(pn[s]) > 0.75: return (pn[s] + pn[o]).normalized()
	return pn[s]

## Emit a triangle facing `want` (Godot front faces wind opposite to the right-hand rule).
static func _tri(st: SurfaceTool, v: Array, want: Vector3) -> void:
	var face: Vector3 = (v[1][0] - v[0][0]).cross(v[2][0] - v[0][0])
	for i in ([0, 1, 2] if face.dot(want) < 0.0 else [0, 2, 1]):
		st.set_normal(v[i][1]); st.set_uv(v[i][2]); st.add_vertex(v[i][0])

static func _quad(st: SurfaceTool, c: Array) -> void:
	var want: Vector3 = c[0][1] + c[1][1] + c[2][1] + c[3][1]
	_tri(st, [c[0], c[1], c[2]], want)
	_tri(st, [c[0], c[2], c[3]], want)

## A raised field panel facing +Z: a w x h base rising over a bevel to a flat face `depth` proud.
static func raised_panel(w: float, h: float, bevel: float, depth: float) -> Mesh:
	return cached("rpanel%.3f:%.3f:%.3f:%.3f" % [w, h, bevel, depth], func():
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var hw := w * 0.5; var hh := h * 0.5
		var fw := maxf(hw - bevel, 0.01); var fh := maxf(hh - bevel, 0.01)
		var back := [Vector3(-hw, -hh, 0), Vector3(hw, -hh, 0), Vector3(hw, hh, 0), Vector3(-hw, hh, 0)]
		var front := [Vector3(-fw, -fh, depth), Vector3(fw, -fh, depth), Vector3(fw, fh, depth), Vector3(-fw, fh, depth)]
		var uv := func(p: Vector3) -> Vector2: return Vector2(p.x + hw, hh - p.y)
		var fc := []
		for p in front: fc.append([p, Vector3(0, 0, 1), uv.call(p)])
		_quad(st, fc)
		for i in 4:
			var a: Vector3 = back[i]; var b: Vector3 = back[(i + 1) % 4]; var c: Vector3 = front[(i + 1) % 4]; var d: Vector3 = front[i]
			var n := (b - a).cross(d - a).normalized()
			if n.z < 0.0: n = -n
			_quad(st, [[a, n, uv.call(a)], [b, n, uv.call(b)], [c, n, uv.call(c)], [d, n, uv.call(d)]])
		st.index()
		st.generate_tangents()
		return st.commit())

## The same mesh with every triangle wound the other way, for parts placed with a mirrored
## (negative-scale) transform into a merged batch, where the renderer can't flip culling for them.
static func flipped(mesh: Mesh) -> Mesh:
	var k := "flip%d" % mesh.get_instance_id()
	return cached(k, func():
		var out := ArrayMesh.new()
		for si in mesh.get_surface_count():
			var arr := mesh.surface_get_arrays(si)
			if arr[Mesh.ARRAY_INDEX] != null:
				var idx := PackedInt32Array(arr[Mesh.ARRAY_INDEX])
				for t in range(0, idx.size() - 2, 3):
					var tmp := idx[t + 1]; idx[t + 1] = idx[t + 2]; idx[t + 2] = tmp
				arr[Mesh.ARRAY_INDEX] = idx
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		return out)

## A cut-glass drop hanging from its top at the origin: a faceted cone down to the girdle, then a
## longer faceted point. Flat facet normals, so each face catches a candle separately and sparkles.
static func gem(r: float, crown: float, pavilion: float, sides := 8) -> Mesh:
	return cached("gem%.4f:%.4f:%.4f:%d" % [r, crown, pavilion, sides], func():
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var top := Vector3.ZERO; var tip := Vector3(0, -(crown + pavilion), 0)
		for i in sides:
			var a0 := TAU * i / sides; var a1 := TAU * (i + 1) / sides
			var g0 := Vector3(cos(a0) * r, -crown, sin(a0) * r); var g1 := Vector3(cos(a1) * r, -crown, sin(a1) * r)
			for tri in [[top, g0, g1], [tip, g1, g0]]:
				var mid: Vector3 = (tri[0] + tri[1] + tri[2]) / 3.0
				var n: Vector3 = (tri[1] - tri[0]).cross(tri[2] - tri[0]).normalized()
				if n.dot(mid - Vector3(0, -crown, 0)) < 0.0: n = -n
				_tri(st, [[tri[0], n, Vector2(0, 0)], [tri[1], n, Vector2(1, 0)], [tri[2], n, Vector2(0, 1)]], n)
		st.index()
		return st.commit())

## Outline of a spur gear for extrude(): `teeth` trapezoid teeth of height `tooth` around radius r.
static func gear_outline(r: float, teeth: int, tooth: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in teeth:
		var a := TAU * i / teeth; var step := TAU / teeth
		for q in [[0.0, r - tooth * 0.5], [0.2, r + tooth * 0.5], [0.5, r + tooth * 0.5], [0.7, r - tooth * 0.5]]:
			var aa: float = a + step * q[0]
			out.append(Vector2(cos(aa), sin(aa)) * float(q[1]))
	return out
