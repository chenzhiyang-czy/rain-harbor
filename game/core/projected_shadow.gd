extends StaticBody3D
## A point emitter projects a horizontal rectangle onto a level receiving plane.
## No platform is created on success. The contact area is the projection itself.

const INK := preload("res://core/shadow.gdshader")
var _shape := BoxShape3D.new()
var _plane := PlaneMesh.new()
var _material := ShaderMaterial.new()
var footprint := Rect2()


func _ready() -> void:
	name = "ProjectedShadow"
	collision_layer = 2
	collision_mask = 1
	var solid := CollisionShape3D.new()
	solid.shape = _shape
	solid.position.y = -0.055
	add_child(solid)
	var skin := MeshInstance3D.new()
	_material.shader = INK
	_plane.material = _material
	skin.mesh = _plane
	skin.position.y = -0.009
	skin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(skin)


func project(light: Vector3, blocker: Vector3, size: Vector2, surface_y: float) -> void:
	assert(light.y > blocker.y and blocker.y > surface_y)
	var factor := (light.y - surface_y) / (light.y - blocker.y)
	var center := light + (blocker - light) * factor
	var extent := size * factor
	footprint = Rect2(Vector2(center.x, center.z) - extent / 2.0, extent)
	position = Vector3(center.x, surface_y, center.z)
	_shape.size = Vector3(extent.x, 0.11, extent.y)
	_plane.size = extent
	_material.set_shader_parameter("extent", extent)


func set_linked(linked: bool) -> void:
	_material.set_shader_parameter("linked", linked)
