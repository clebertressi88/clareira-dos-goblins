extends Control
var selected_slot := 1
var amounts := PackedInt32Array([0,0,0,0,0,0])
var health := 100
var loss := 0
var loss_until := 0
var atlas: Texture2D
const NAMES := ["Grama","Terra","Pedra","Madeira","Folhas","Maçã"]
const TILES := [0,1,2,5,6]

func set_atlas(tex: Texture2D) -> void:
	atlas=tex
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	queue_redraw()

func set_health(value: int) -> void:
	health=clampi(value,0,100)
	queue_redraw()

func flash_damage(amount: int) -> void:
	loss=amount
	loss_until=Time.get_ticks_msec()+2500
	queue_redraw()

func _process(_dt: float) -> void:
	if loss>0 and Time.get_ticks_msec()>=loss_until:
		loss=0
		queue_redraw()

func refresh(slot: int, counts: PackedInt32Array) -> void:
	if selected_slot==slot and amounts==counts: return
	selected_slot=slot
	amounts=counts
	queue_redraw()

func textured_face(points: PackedVector2Array,tile: int,shade: float) -> void:
	var u0: float=(tile*32.0+.5)/224.0
	var u1: float=(tile*32.0+31.5)/224.0
	var uv := PackedVector2Array([Vector2(u0,.015625),Vector2(u1,.015625),Vector2(u1,.984375),Vector2(u0,.984375)])
	draw_polygon(points,PackedColorArray([Color(shade,shade,shade,1)]),uv,atlas)

func _draw() -> void:
	var font := ThemeDB.fallback_font
	var step := 78.0
	var x0 := (size.x-step*6.0)/2.0+step/2.0
	var meter := Rect2(Vector2(size.x/2.0-115,8),Vector2(230,20))
	draw_rect(Rect2(meter.position-Vector2(3,3),meter.size+Vector2(6,6)),Color("#101b20e8"))
	draw_rect(meter,Color("#454548"))
	draw_rect(Rect2(meter.position,Vector2(meter.size.x*float(health)/100.0,meter.size.y)),Color("#c34b4d"))
	draw_string(font,meter.position+Vector2(0,15),"Vida %d/100" % health,HORIZONTAL_ALIGNMENT_CENTER,230,14,Color.WHITE)
	if loss>0:
		draw_string(font,meter.position+Vector2(238,15),"-%d" % loss,HORIZONTAL_ALIGNMENT_LEFT,70,16,Color("#ffd2ba"))
	for i in range(6):
		var center := Vector2(x0+step*i,72)
		var active := selected_slot==i+1
		draw_circle(center+Vector2(0,3),35,Color("#00000070"))
		draw_circle(center,34,Color("#172425f0"))
		draw_circle(center,29,Color("#26393d"))
		draw_arc(center,33,0,TAU,48,Color("#fff0ad") if active else Color("#b4bfc4"),4.0 if active else 1.5,true)
		draw_string(font,center+Vector2(-25,-17),str(i+1),HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color.WHITE)
		if i<5 and amounts[i]>0:
			var top: int=TILES[i]
			var side: int=4 if i==0 else top
			var p := center+Vector2(0,-10)
			textured_face(PackedVector2Array([p+Vector2(0,-10),p+Vector2(20,2),p+Vector2(0,14),p+Vector2(-20,2)]),top,1.0)
			textured_face(PackedVector2Array([p+Vector2(-20,2),p+Vector2(0,14),p+Vector2(0,31),p+Vector2(-20,19)]),side,.76)
			textured_face(PackedVector2Array([p+Vector2(0,14),p+Vector2(20,2),p+Vector2(20,19),p+Vector2(0,31)]),side,.9)
			draw_string(font,center+Vector2(-20,27),str(amounts[i]),HORIZONTAL_ALIGNMENT_RIGHT,40,14,Color.WHITE)
			draw_string(font,center+Vector2(-38,54),NAMES[i],HORIZONTAL_ALIGNMENT_CENTER,76,14,Color.WHITE)

		elif i==5 and amounts[i]>0:
			var p:=center+Vector2(0,1)
			draw_circle(p+Vector2(2,3),17,Color("#592220"))
			draw_circle(p+Vector2(-4,0),14,Color("#c43d32"))
			draw_circle(p+Vector2(5,0),14,Color("#e15443"))
			draw_circle(p+Vector2(-7,-8),4,Color("#ffb19d"))
			draw_line(p+Vector2(0,-10),p+Vector2(3,-21),Color("#76512a"),3)
			draw_colored_polygon(PackedVector2Array([p+Vector2(2,-16),p+Vector2(12,-22),p+Vector2(9,-13)]),Color("#8ab65a"))
			draw_string(font,center+Vector2(-20,27),str(amounts[i]),HORIZONTAL_ALIGNMENT_RIGHT,40,14,Color.WHITE)
			draw_string(font,center+Vector2(-38,54),NAMES[i],HORIZONTAL_ALIGNMENT_CENTER,76,14,Color.WHITE)
