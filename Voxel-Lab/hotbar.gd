extends Control
var selected_slot := 1
var amounts := PackedInt32Array([0,0,0,0,0,0])
const NAMES := ["Grama","Terra","Pedra","Madeira","Folhas",""]
const BASE := [Color("#94704c"),Color("#94704c"),Color("#7f878b"),Color("#916337"),Color("#63864d")]
func refresh(slot: int, counts: PackedInt32Array) -> void:
	if selected_slot==slot and amounts==counts: return
	selected_slot=slot
	amounts=counts
	queue_redraw()

func _draw() -> void:
	var font := ThemeDB.fallback_font
	var step := 76.0
	var x0 := (size.x-step*6.0)/2.0+step/2.0
	for i in range(6):
		var center := Vector2(x0+step*i,34)
		var active := selected_slot==i+1
		draw_circle(center,32,Color("#172425e8"))
		draw_arc(center,31,0,TAU,48,Color("#fff0ad") if active else Color("#b4bfc4"),4.0 if active else 1.5,true)
		draw_string(font,center+Vector2(-25,-16),str(i+1),HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color.WHITE)
		if i<5 and amounts[i]>0:
			var base: Color = BASE[i]
			var top := Color("#8eab54") if i==0 else base.lightened(.25)
			var p := center+Vector2(0,-11)
			draw_colored_polygon(PackedVector2Array([p+Vector2(0,-7),p+Vector2(17,2),p+Vector2(0,11),p+Vector2(-17,2)]),top)
			draw_colored_polygon(PackedVector2Array([p+Vector2(-17,2),p+Vector2(0,11),p+Vector2(0,28),p+Vector2(-17,19)]),base.darkened(.18))
			draw_colored_polygon(PackedVector2Array([p+Vector2(0,11),p+Vector2(17,2),p+Vector2(17,19),p+Vector2(0,28)]),base)
			if i==0:
				draw_colored_polygon(PackedVector2Array([p+Vector2(-17,2),p+Vector2(0,11),p+Vector2(0,15),p+Vector2(-17,6)]),top.darkened(.18))
				draw_colored_polygon(PackedVector2Array([p+Vector2(0,11),p+Vector2(17,2),p+Vector2(17,6),p+Vector2(0,15)]),top)
			draw_string(font,center+Vector2(-20,26),str(amounts[i]),HORIZONTAL_ALIGNMENT_RIGHT,40,14,Color.WHITE)
			draw_string(font,center+Vector2(-36,52),NAMES[i],HORIZONTAL_ALIGNMENT_CENTER,72,14,Color.WHITE)
