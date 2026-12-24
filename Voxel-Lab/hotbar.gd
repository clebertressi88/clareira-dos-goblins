extends Control
var selected_slot := 1
var amounts := PackedInt32Array([0,0,0,0,0,0])
var item_ids := PackedInt32Array([1,2,3,5,6,8])
var health := 100
var loss := 0
var loss_until := 0
var atlas: Texture2D
var inventory_icon := false
var inventory_id := 0
var inventory_amount := 0
const NAMES := ["","Grama","Terra","Pedra","Base","Madeira","Folhas","Água","Maçã","Muda","Tábuas","Gravetos","Balde vazio","Balde de água","Porrete","Bancada","Espada de madeira"]
const TILES := [0,0,1,2,3,5,6,0,0,0,7,0,0,0,0,9,0]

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

func refresh(slot: int, counts: PackedInt32Array, ids: PackedInt32Array) -> void:
	if selected_slot==slot and amounts==counts and item_ids==ids: return
	item_ids=ids
	selected_slot=slot
	amounts=counts
	queue_redraw()

func textured_face(points: PackedVector2Array,tile: int,shade: float) -> void:
	var u0: float=(tile*32.0+.5)/320.0
	var u1: float=(tile*32.0+31.5)/320.0
	var uv := PackedVector2Array([Vector2(u0,.015625),Vector2(u1,.015625),Vector2(u1,.984375),Vector2(u0,.984375)])
	draw_polygon(points,PackedColorArray([Color(shade,shade,shade,1)]),uv,atlas)

func set_inventory_icon(item: int, amount: int) -> void:
	inventory_icon=true
	inventory_id=item
	inventory_amount=amount
	queue_redraw()

func _draw() -> void:
	if inventory_icon:
		var c:=size/2.0
		draw_circle(c+Vector2(0,3),35,Color("#00000070"))
		draw_circle(c,34,Color("#172425f0"))
		draw_circle(c,29,Color("#26393d"))
		draw_arc(c,33,0,TAU,48,Color("#b4bfc4"),1.5,true)
		draw_item_icon(c,inventory_id,inventory_amount,false)
		return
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
		draw_item_icon(center,item_ids[i],amounts[i],true)

func draw_item_icon(center: Vector2,item: int,amount: int,show_name: bool) -> void:
	var font := ThemeDB.fallback_font
	if item in [1,2,3,5,6,10,15] and amount>0:
		var top: int=TILES[item]
		var side: int=4 if item==1 else (8 if item==15 else top)
		var p := center+Vector2(0,-10)
		textured_face(PackedVector2Array([p+Vector2(0,-10),p+Vector2(20,2),p+Vector2(0,14),p+Vector2(-20,2)]),top,1.0)
		textured_face(PackedVector2Array([p+Vector2(-20,2),p+Vector2(0,14),p+Vector2(0,31),p+Vector2(-20,19)]),side,.76)
		textured_face(PackedVector2Array([p+Vector2(0,14),p+Vector2(20,2),p+Vector2(20,19),p+Vector2(0,31)]),side,.9)
		draw_string(font,center+Vector2(-20,27),str(amount),HORIZONTAL_ALIGNMENT_RIGHT,40,14,Color.WHITE)
		if show_name: draw_string(font,center+Vector2(-38,54),NAMES[item],HORIZONTAL_ALIGNMENT_CENTER,76,14,Color.WHITE)

	elif item==8 and amount>0:
		var p:=center+Vector2(0,1)
		draw_circle(p+Vector2(2,3),17,Color("#592220"))
		draw_circle(p+Vector2(-4,0),14,Color("#c43d32"))
		draw_circle(p+Vector2(5,0),14,Color("#e15443"))
		draw_circle(p+Vector2(-7,-8),4,Color("#ffb19d"))
		draw_line(p+Vector2(0,-10),p+Vector2(3,-21),Color("#76512a"),3)
		draw_colored_polygon(PackedVector2Array([p+Vector2(2,-16),p+Vector2(12,-22),p+Vector2(9,-13)]),Color("#8ab65a"))
		draw_string(font,center+Vector2(-20,27),str(amount),HORIZONTAL_ALIGNMENT_RIGHT,40,14,Color.WHITE)
		if show_name: draw_string(font,center+Vector2(-38,54),NAMES[item],HORIZONTAL_ALIGNMENT_CENTER,76,14,Color.WHITE)

	elif item==9 and amount>0:
		var p:=center+Vector2(0,2)
		draw_line(p+Vector2(0,18),p+Vector2(0,-20),Color("#8b613f"),4,true)
		draw_line(p+Vector2(0,3),p+Vector2(-17,-5),Color("#a5804c"),2,true)
		draw_line(p+Vector2(0,-8),p+Vector2(17,-18),Color("#a5804c"),2,true)
		draw_colored_polygon(PackedVector2Array([p+Vector2(-2,3),p+Vector2(-15,1),p+Vector2(-21,-9),p+Vector2(-9,-10)]),Color("#6da747"))
		draw_colored_polygon(PackedVector2Array([p+Vector2(-2,3),p+Vector2(-21,-9),p+Vector2(-9,-5)]),Color("#a0c96b"))
		draw_colored_polygon(PackedVector2Array([p+Vector2(0,-8),p+Vector2(9,-22),p+Vector2(21,-23),p+Vector2(16,-10)]),Color("#79ad54"))
		draw_line(p+Vector2(0,-8),p+Vector2(20,-22),Color("#b6d67c"),1.5,true)
		draw_colored_polygon(PackedVector2Array([p+Vector2(0,-20),p+Vector2(-9,-24),p+Vector2(-5,-13)]),Color("#a5c66a"))
		draw_string(font,center+Vector2(-20,27),str(amount),HORIZONTAL_ALIGNMENT_RIGHT,40,14,Color.WHITE)
		if show_name: draw_string(font,center+Vector2(-38,54),NAMES[item],HORIZONTAL_ALIGNMENT_CENTER,76,14,Color.WHITE)

	elif item==11 and amount>0:
		var p:=center+Vector2(0,-1)
		draw_line(p+Vector2(-15,15),p+Vector2(12,-18),Color("#473520"),7,true)
		draw_line(p+Vector2(-15,15),p+Vector2(12,-18),Color("#bc965f"),4.5,true)
		draw_line(p+Vector2(-5,17),p+Vector2(19,-9),Color("#795532"),5,true)
		draw_string(font,center+Vector2(-20,27),str(amount),HORIZONTAL_ALIGNMENT_RIGHT,40,14,Color.WHITE)
		if show_name: draw_string(font,center+Vector2(-38,54),NAMES[item],HORIZONTAL_ALIGNMENT_CENTER,76,14,Color.WHITE)

	elif item in [12,13] and amount>0:
		var p:=center+Vector2(0,-1)
		draw_arc(p+Vector2(0,-8),19,PI,TAU,18,Color("#bb9975"),3,true)
		draw_colored_polygon(PackedVector2Array([p+Vector2(-18,-11),p+Vector2(18,-11),p+Vector2(12,18),p+Vector2(-12,18)]),Color("#9e7345"))
		draw_colored_polygon(PackedVector2Array([p+Vector2(-18,-11),p+Vector2(18,-11),p+Vector2(12,-4),p+Vector2(-12,-4)]),Color("#5c4229") if item==12 else Color("#48a7d7"))
		for x in [-8,0,8]: draw_line(p+Vector2(x,-2),p+Vector2(x*.7,16),Color("#72512f"),1.5,true)
		draw_line(p+Vector2(-15,10),p+Vector2(15,10),Color("#d0b18b"),2,true)
		draw_string(font,center+Vector2(-20,27),str(amount),HORIZONTAL_ALIGNMENT_RIGHT,40,14,Color.WHITE)
		if show_name: draw_string(font,center+Vector2(-38,54),NAMES[item],HORIZONTAL_ALIGNMENT_CENTER,76,14,Color.WHITE)

	elif item==14 and amount>0:
		var p:=center+Vector2(0,-2)
		draw_line(p+Vector2(-16,17),p+Vector2(12,-15),Color("#634127"),8,true)
		draw_line(p+Vector2(-12,12),p+Vector2(12,-15),Color("#ac7b46"),5,true)
		draw_circle(p+Vector2(12,-15),10,Color("#805531"))
		draw_circle(p+Vector2(10,-17),7,Color("#b1844f"))
		draw_line(p+Vector2(-17,17),p+Vector2(-9,8),Color("#563a27"),4,true)
		draw_string(font,center+Vector2(-20,27),str(amount),HORIZONTAL_ALIGNMENT_RIGHT,40,14,Color.WHITE)
		if show_name: draw_string(font,center+Vector2(-38,54),NAMES[item],HORIZONTAL_ALIGNMENT_CENTER,76,14,Color.WHITE)

	elif item==16 and amount>0:
		var p:=center+Vector2(0,-1)
		draw_colored_polygon(PackedVector2Array([p+Vector2(-9,5),p+Vector2(15,-21),p+Vector2(20,-12),p+Vector2(-2,11)]),Color("#c8a572"))
		draw_line(p+Vector2(-13,1),p+Vector2(3,14),Color("#795333"),5,true)
		draw_line(p+Vector2(-7,9),p+Vector2(-17,21),Color("#654426"),7,true)
		draw_string(font,center+Vector2(-20,27),str(amount),HORIZONTAL_ALIGNMENT_RIGHT,40,14,Color.WHITE)
		if show_name: draw_string(font,center+Vector2(-38,54),NAMES[item],HORIZONTAL_ALIGNMENT_CENTER,76,14,Color.WHITE)
