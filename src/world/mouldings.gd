class_name Mouldings
extends RefCounted
## Period moulding profiles for the estate's joinery and plasterwork, swept along walls, door
## openings, frames and arches by MeshKit.sweep. Each profile is Vector2(offset, depth) in metres:
## offset runs up the wall (or outward from an opening's edge), depth comes out of the wall, and
## the points go from the wall, over the moulding, and back to the wall.
##
## The shapes follow the house's story: an 1890s hotel fitted out by people who cared. A
## torus-topped skirting, a bead-and-fillet chair rail, an ogee crown cornice over a corona and
## an ovolo bed mould, two-fascia architraves with a bead at the sight edge, and bolection panel
## mouldings. Edges are rounded so lamplight runs along them.

static var _cache := {}

## Points on a circular arc from angle a0 to a1 (radians; 0 = +offset, PI/2 = +depth).
static func arc(c: Vector2, r: float, a0: float, a1: float, n := 6) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in n + 1:
		var a := lerpf(a0, a1, float(i) / n)
		out.append(c + Vector2(cos(a), sin(a)) * r)
	return out

## Join points and arcs into one profile, dropping repeated points, then scale it.
static func build(parts: Array, k := 1.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	for part in parts:
		var pts: PackedVector2Array = part if part is PackedVector2Array else PackedVector2Array([part])
		for p in pts:
			if out.is_empty() or out[out.size() - 1].distance_to(p) > 0.0005:
				out.append(p)
	for i in out.size(): out[i] *= k
	return out

static func _profile(name: String, k: float, maker: Callable) -> PackedVector2Array:
	var key := "%s:%.3f" % [name, k]
	if not _cache.has(key): _cache[key] = build(maker.call(), k)
	return _cache[key]

## Key for MeshKit.sweep's cache, so equal profiles share meshes.
static func key(name: String, k := 1.0) -> String:
	return "%s:%.3f" % [name, k]

# --------------------------------------------------------------------------------- wall trims
## Skirting, 21 cm: a tall plain plinth with an ovolo and a torus bead at the top.
static func skirting(k := 1.0) -> PackedVector2Array:
	return _profile("skirting", k, func(): return [
		Vector2(0.0, 0.028), Vector2(0.15, 0.028),
		arc(Vector2(0.15, 0.012), 0.016, PI * 0.5, 0.0, 4),
		Vector2(0.172, 0.012),
		arc(Vector2(0.186, 0.012), 0.014, PI, 0.0, 6),
		Vector2(0.208, 0.006), Vector2(0.214, 0.0)])

## Chair (dado) rail, 7.5 cm: a big half-round bead between fillets, chamfered to the wall.
static func chair_rail(k := 1.0) -> PackedVector2Array:
	return _profile("chair", k, func(): return [
		Vector2(0.0, 0.0), Vector2(0.0, 0.012), Vector2(0.006, 0.018), Vector2(0.013, 0.022),
		arc(Vector2(0.035, 0.022), 0.022, PI, 0.0, 8),
		Vector2(0.063, 0.016), Vector2(0.07, 0.009), Vector2(0.075, 0.0)])

## Picture rail, 5.5 cm: a rounded lip with a cove under it for the hooks.
static func picture_rail(k := 1.0) -> PackedVector2Array:
	return _profile("picture", k, func(): return [
		Vector2(0.0, 0.0), Vector2(0.0, 0.01), Vector2(0.01, 0.019),
		arc(Vector2(0.032, 0.019), 0.016, PI, 0.0, 6),
		Vector2(0.054, 0.01), Vector2(0.055, 0.0)])

## Crown cornice, 34 cm tall by 31 deep at k = 1: a bead, an ovolo bed mould, a flat corona with a
## shadowed soffit, then an ogee (cyma recta) up to the ceiling.
static func cornice(k := 1.0) -> PackedVector2Array:
	return _profile("cornice", k, func(): return [
		Vector2(0.0, 0.0), Vector2(0.0, 0.012),
		arc(Vector2(0.012, 0.014), 0.012, PI, 0.0, 5),
		Vector2(0.03, 0.022), Vector2(0.03, 0.04), Vector2(0.06, 0.04),
		arc(Vector2(0.1, 0.04), 0.04, PI, PI * 0.5, 6),
		Vector2(0.115, 0.085), Vector2(0.115, 0.17), Vector2(0.17, 0.17), Vector2(0.17, 0.18), Vector2(0.18, 0.18),
		arc(Vector2(0.18, 0.24), 0.06, -PI * 0.5, 0.0, 6),
		arc(Vector2(0.30, 0.24), 0.06, PI, PI * 0.5, 6),
		Vector2(0.30, 0.31), Vector2(0.34, 0.31), Vector2(0.34, 0.0)])

# --------------------------------------------------------------------------------- joinery
## Bolection panel moulding, 3.5 cm: offset runs outward from the panel's sight edge.
static func panel(k := 1.0) -> PackedVector2Array:
	return _profile("panel", k, func(): return [
		Vector2(0.0, 0.0), Vector2(0.0, 0.008),
		arc(Vector2(0.012, 0.008), 0.012, PI, PI * 0.5, 4),
		Vector2(0.02, 0.02), Vector2(0.03, 0.011), Vector2(0.035, 0.0)])

## Door architrave, 16.5 cm: a bead at the sight edge, two fascias, and a rounded back band.
static func architrave(k := 1.0) -> PackedVector2Array:
	return _profile("architrave", k, func(): return [
		Vector2(0.0, 0.0), Vector2(0.0, 0.03),
		arc(Vector2(0.01, 0.03), 0.01, PI, 0.0, 5),
		Vector2(0.024, 0.028), Vector2(0.075, 0.031), Vector2(0.08, 0.036), Vector2(0.118, 0.04),
		Vector2(0.122, 0.048),
		arc(Vector2(0.14, 0.048), 0.018, PI, 0.0, 6),
		Vector2(0.162, 0.03), Vector2(0.165, 0.0)])

## Door head cornice, 9 cm tall: offset runs up from the top of the architrave.
static func door_head(k := 1.0) -> PackedVector2Array:
	return _profile("door_head", k, func(): return [
		Vector2(0.0, 0.0), Vector2(0.0, 0.075), Vector2(0.025, 0.075), Vector2(0.025, 0.085),
		arc(Vector2(0.055, 0.085), 0.03, PI, PI * 0.5, 5),
		Vector2(0.06, 0.115), Vector2(0.06, 0.125), Vector2(0.084, 0.125), Vector2(0.09, 0.118), Vector2(0.09, 0.0)])

## Gilt picture frame, 14 cm: an inner lip with a bead, a cove, a bold half-round and an outer
## bead. Offset runs outward from the picture.
static func frame(k := 1.0) -> PackedVector2Array:
	return _profile("frame", k, func(): return [
		Vector2(0.0, 0.0), Vector2(0.0, 0.035),
		arc(Vector2(0.008, 0.035), 0.008, PI, 0.0, 4),
		Vector2(0.02, 0.03), Vector2(0.03, 0.026), Vector2(0.045, 0.03),
		arc(Vector2(0.075, 0.03), 0.03, PI, 0.0, 8),
		Vector2(0.11, 0.025), Vector2(0.12, 0.02),
		arc(Vector2(0.13, 0.02), 0.01, PI, 0.0, 4),
		Vector2(0.14, 0.0)])

## Window surround in plaster, 18 cm: like the architrave, broader and flatter.
static func surround(k := 1.0) -> PackedVector2Array:
	return _profile("surround", k, func(): return [
		Vector2(0.0, 0.0), Vector2(0.0, 0.05),
		arc(Vector2(0.014, 0.05), 0.014, PI, 0.0, 5),
		Vector2(0.034, 0.044), Vector2(0.1, 0.048), Vector2(0.106, 0.058),
		arc(Vector2(0.13, 0.058), 0.024, PI, PI * 0.5, 5),
		Vector2(0.16, 0.082), Vector2(0.172, 0.06), Vector2(0.18, 0.0)])

# --------------------------------------------------------------------------------- paths
## A straight run of length l centred on the origin, along +X.
static func run(l: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(-l * 0.5, 0), Vector2(l * 0.5, 0)])

## A w x h rectangle centred on the origin, wound so the left-hand normal points outward.
static func rect(w: float, h: float) -> PackedVector2Array:
	var x := w * 0.5; var y := h * 0.5
	return PackedVector2Array([Vector2(-x, y), Vector2(x, y), Vector2(x, -y), Vector2(-x, -y)])

## Three sides of an opening w wide and h tall, standing on y = 0 (left jamb, head, right jamb).
static func opening(w: float, h: float) -> PackedVector2Array:
	var x := w * 0.5
	return PackedVector2Array([Vector2(-x, 0), Vector2(-x, h), Vector2(x, h), Vector2(x, 0)])

## A round-headed opening: jambs rising rect_h from y0, then a semicircle of radius w/2.
## Wound clockwise, so swept closed (mirrors) the bottom edge's normal points down, outward too.
static func arch(w: float, rect_h: float, y0 := 0.0, seg := 16) -> PackedVector2Array:
	var r := w * 0.5
	var out := PackedVector2Array([Vector2(-r, y0)])
	for i in seg + 1:
		var a := PI - PI * float(i) / seg
		out.append(Vector2(cos(a) * r, y0 + rect_h + sin(a) * r))
	out.append(Vector2(r, y0))
	return out

## A wall profile turned to wrap round furniture in plan (a clock hood, a cabinet top): its height
## becomes the sweep's depth and its projection the in-plane offset. Sweep it along plan_u() and
## rotate the result -90 degrees about X so the profile stands up.
static func wrap(profile: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(profile.size() - 1, -1, -1): out.append(Vector2(profile[i].y, profile[i].x))
	return out

## The front and two sides of a w x d box in plan, for wrap(): runs back-right, front-right,
## front-left, back-left so the moulding faces outward after the -90 degree turn about X.
static func plan_u(w: float, d: float) -> PackedVector2Array:
	var x := w * 0.5; var y := d * 0.5
	return PackedVector2Array([Vector2(x, y), Vector2(x, -y), Vector2(-x, -y), Vector2(-x, y)])
