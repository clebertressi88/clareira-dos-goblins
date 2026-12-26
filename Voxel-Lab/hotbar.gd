extends Control
const SPECIES=preload("res://wood_species.gd")
var selected_slot := 1
var amounts := PackedInt32Array([0,0,0,0,0,0])
var item_ids := PackedInt32Array([1,2,3,5,6,8])
var health := 100
var hunger := 100
var oxygen := 100
var protection := 0
var protection_damage_reduction:=0
var protection_meter_visible:=true
const MAX_ARMOR_PROTECTION:=50
var durability_fraction:=PackedFloat32Array([-1,-1,-1,-1,-1,-1])
var loss := 0
var loss_until := 0
var atlas: Texture2D
var creative_display:=false
var inventory_icon := false
var inventory_id := 0
var inventory_amount := 0
const NAMES := ["","Grama","Terra","Pedra","Base","Madeira","Folhas","Água","Maçã","Muda","Tábuas","Gravetos","Balde vazio","Balde de água","Porrete","Bancada","Espada de madeira","Picareta M.","Picareta P.","Machado M.","Machado P.","Pá M.","Pá P.","Espada P.","Porta","","Cerca","Portão","","Escada","Baú","Fornalha","Tocha","","","Degraus","Carvão"]
const TILES := [0,0,1,2,3,5,6,0,0,0,7,0,0,0,0,9,0]

func set_creative_display(enabled:bool)->void:
	if creative_display==enabled:return
	creative_display=enabled
	queue_redraw()

func amount_label(amount:int)->String:
	return "∞" if creative_display else str(amount)

func set_atlas(tex: Texture2D) -> void:
	atlas=tex
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	queue_redraw()

func set_health(value: int) -> void:
	health=clampi(value,0,100)
	queue_redraw()

func set_survival(food: int,air: int) -> void:
	if hunger==food and oxygen==air: return
	hunger=clampi(food,0,100)
	oxygen=clampi(air,0,100)
	queue_redraw()

# Armor is a permanent sum from currently equipped, unbroken pieces.
# The temporary right-button shield stance is deliberately not included.
func set_protection(value:int)->void:
	var damage:=clampi(value,0,MAX_ARMOR_PROTECTION)
	var normalized:=roundi(float(damage)*100.0/MAX_ARMOR_PROTECTION)
	if protection==normalized and protection_damage_reduction==damage:return
	protection=normalized
	protection_damage_reduction=damage
	queue_redraw()

func set_protection_visible(active:bool)->void:
	if protection_meter_visible==active:return
	protection_meter_visible=active
	queue_redraw()

func survival_meter_rect(index:int)->Rect2:
	# Three horizontal meters fit within the six-slot HUD, above life.
	# Keep the two short survival labels and reserve a wide third meter
	# for both relative armor completeness and actual damage reduction.
	return Rect2(Vector2(size.x*.5-232.0+float(index)*118.0,8),Vector2(228 if index==2 else 112,18))

func life_meter_rect()->Rect2:
	return Rect2(Vector2(size.x*.5-115,32),Vector2(230,20))

func protection_meter_text()->String:
	return "Armadura %d%% · Dano −%d%%" % [protection,protection_damage_reduction]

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

func set_durability(values: PackedFloat32Array) -> void:
	if durability_fraction==values: return
	durability_fraction=values
	queue_redraw()

func textured_face(points: PackedVector2Array,tile: int,shade: float) -> void:
	if atlas==null: return
	var width:=float(atlas.get_width())
	var u0: float=(tile*32.0+.5)/width
	var u1: float=(tile*32.0+31.5)/width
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
	for i in range(3):
		if i==2 and not protection_meter_visible:continue
		var status_meter:=survival_meter_rect(i)
		var value:int=[hunger,oxygen,protection][i]
		draw_rect(Rect2(status_meter.position-Vector2(2,2),status_meter.size+Vector2(4,4)),Color("#101b20e8"))
		draw_rect(status_meter,Color("#454548"))
		draw_rect(Rect2(status_meter.position,Vector2(status_meter.size.x*float(value)/100.0,status_meter.size.y)),[Color("#d39448"),Color("#368ac6"),Color("#718c99")][i])
		if i==2:
			# Shape plus visible percentage works even without color perception.
			var p:=status_meter.position+Vector2(7,3)
			var shield:=PackedVector2Array([p,p+Vector2(12,0),p+Vector2(11,7),p+Vector2(6,12),p+Vector2(1,7),p])
			draw_colored_polygon(shield,Color("#16242c"))
			draw_polyline(shield,Color.WHITE,1.4,true)
			draw_string_outline(font,status_meter.position+Vector2(19,14),protection_meter_text(),HORIZONTAL_ALIGNMENT_CENTER,209,13,3,Color.BLACK)
			draw_string(font,status_meter.position+Vector2(19,14),protection_meter_text(),HORIZONTAL_ALIGNMENT_CENTER,209,13,Color.WHITE)
		else:
			draw_string(font,status_meter.position+Vector2(0,14),("Fome %d%%" if i==0 else "Ar %d%%") % value,HORIZONTAL_ALIGNMENT_CENTER,112,13,Color.WHITE)
	var meter:=life_meter_rect()
	draw_rect(Rect2(meter.position-Vector2(3,3),meter.size+Vector2(6,6)),Color("#101b20e8"))
	draw_rect(meter,Color("#454548"))
	draw_rect(Rect2(meter.position,Vector2(meter.size.x*float(health)/100.0,meter.size.y)),Color("#c34b4d"))
	draw_string(font,meter.position+Vector2(0,15),"Vida %d/100" % health,HORIZONTAL_ALIGNMENT_CENTER,230,14,Color.WHITE)
	if loss>0:
		draw_string(font,meter.position+Vector2(238,15),"-%d" % loss,HORIZONTAL_ALIGNMENT_LEFT,70,16,Color("#ffd2ba"))
	for i in range(6):
		var center := Vector2(x0+step*i,96)
		var active := selected_slot==i+1
		draw_circle(center+Vector2(0,3),35,Color("#00000070"))
		draw_circle(center,34,Color("#172425f0"))
		draw_circle(center,29,Color("#26393d"))
		draw_arc(center,33,0,TAU,48,Color("#fff0ad") if active else Color("#b4bfc4"),4.0 if active else 1.5,true)
		draw_string(font,center+Vector2(-25,-17),str(i+1),HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color.WHITE)
		if item_ids[i]!=0 and amounts[i]>0: draw_item_icon(center,item_ids[i],amounts[i],true)
		if i<durability_fraction.size() and durability_fraction[i]>=0.0 and amounts[i]>0:
			var wear_meter:=Rect2(center+Vector2(-19,35),Vector2(38,4))
			draw_rect(wear_meter,Color("#283134"))
			var fraction: float=durability_fraction[i]
			draw_rect(Rect2(wear_meter.position,Vector2(wear_meter.size.x*fraction,4)),Color("#e3a548").lerp(Color("#75c793"),fraction))

func draw_item_icon(center: Vector2,item: int,amount: int,show_name: bool) -> void:
	var font := ThemeDB.fallback_font
	if item in SPECIES.EXTRA_ITEMS and amount>0:
		var sp:=SPECIES.species_of(item)
		var label:=SPECIES.wood_name(item).replace(" de "," ")
		var p:=center+Vector2(0,-10)
		if item in SPECIES.EXTRA_FULL_BLOCKS:
			var top:=SPECIES.tile(item,true)-1
			var side:=SPECIES.tile(item,false)-1
			textured_face(PackedVector2Array([p+Vector2(0,-10),p+Vector2(20,2),p+Vector2(0,14),p+Vector2(-20,2)]),top,1.0)
			textured_face(PackedVector2Array([p+Vector2(-20,2),p+Vector2(0,14),p+Vector2(0,31),p+Vector2(-20,19)]),side,.76)
			textured_face(PackedVector2Array([p+Vector2(0,14),p+Vector2(20,2),p+Vector2(20,19),p+Vector2(0,31)]),side,.9)
		elif item in SPECIES.EXTRA_DOORS:
			var tile:=SPECIES.door_tile(item)-1
			textured_face(PackedVector2Array([p+Vector2(-13,-12),p+Vector2(13,-12),p+Vector2(13,31),p+Vector2(-13,31)]),tile,1.0)
			draw_rect(Rect2(p+Vector2(-13,-12),Vector2(26,43)),Color("#42372b"),false,2)
			draw_circle(p+Vector2(8,10),3,Color("#d8d8ce") if sp==1 else Color("#605342"))
		else:
			draw_line(p+Vector2(0,27),p+Vector2(0,-12),Color("#9a7548"),5,true)
			if sp==2:
				for row:Array in [[17,18],[7,13],[-3,8]]:
					draw_colored_polygon(PackedVector2Array([p+Vector2(0,float(row[0])-15),p+Vector2(-float(row[1]),float(row[0])),p+Vector2(float(row[1]),float(row[0]))]),Color("#487760"))
			else:
				for offset:Vector2 in [Vector2(-12,3),Vector2(12,3),Vector2(0,-9)]:draw_circle(p+offset,12,Color("#9aaf55"))
		draw_string(font,center+Vector2(-20,27),amount_label(amount),HORIZONTAL_ALIGNMENT_RIGHT,40,14,Color.WHITE)
		if show_name:draw_string(font,center+Vector2(-38,54),label,HORIZONTAL_ALIGNMENT_CENTER,76,11,Color.WHITE)
	elif item in [44,45] and amount>0:
		var p:=center+Vector2(0,-2)
		if item==44:
			for off in [Vector2(-10,-4),Vector2(1,6),Vector2(10,-6)]:
				draw_circle(p+off,6.0,Color("#d5ba74"))
				draw_circle(p+off+Vector2(1,-1),3.4,Color("#95804a"))
		else:
			draw_colored_polygon(PackedVector2Array([p+Vector2(-17,17),p+Vector2(5,-17),p+Vector2(19,-5)]),Color("#e98236"))
			draw_line(p+Vector2(10,-12),p+Vector2(20,-23),Color("#75ba61"),4,true)
			draw_line(p+Vector2(10,-12),p+Vector2(4,-24),Color("#9bc96b"),4,true)
			draw_line(p+Vector2(-4,1),p+Vector2(2,5),Color("#b9672b"),2,true)
		draw_string(font,center+Vector2(-20,27),amount_label(amount),HORIZONTAL_ALIGNMENT_RIGHT,40,14,Color.WHITE)
		if show_name: draw_string(font,center+Vector2(-38,54),"Sem. cenoura" if item==44 else "Cenoura",HORIZONTAL_ALIGNMENT_CENTER,76,14,Color.WHITE)
	elif item in [67,68,69,70,71] and amount>0:
		var p:=center+Vector2(0,-3)
		var fur:=Color("#82766b")
		var cuff:=Color("#d0c4b5")
		if item==67:
			draw_colored_polygon(PackedVector2Array([p+Vector2(-10,-25),p+Vector2(10,-25),p+Vector2(12,-13),p+Vector2(24,-11),p+Vector2(15,0),p+Vector2(21,14),p+Vector2(10,17),p+Vector2(4,26),p+Vector2(-5,24),p+Vector2(-10,16),p+Vector2(-23,14),p+Vector2(-15,0),p+Vector2(-23,-11),p+Vector2(-11,-13)]),fur)
			draw_line(p+Vector2(0,-18),p+Vector2(0,19),cuff,6,true)
		elif item==68:
			draw_rect(Rect2(p+Vector2(-18,-17),Vector2(36,25)),fur)
			draw_rect(Rect2(p+Vector2(-21,5),Vector2(42,8)),cuff)
		elif item==69:
			draw_rect(Rect2(p+Vector2(-13,-21),Vector2(26,43)),fur)
			for side:float in [-1.0,1.0]:
				draw_rect(Rect2(p+Vector2(side*18-5,-18),Vector2(10,32)),fur)
				draw_rect(Rect2(p+Vector2(side*18-5,10),Vector2(10,5)),cuff)
			draw_line(p+Vector2(0,-20),p+Vector2(0,20),cuff,3)
		elif item==70:
			draw_rect(Rect2(p+Vector2(-19,-22),Vector2(38,9)),cuff)
			for side:float in [-1.0,1.0]:draw_rect(Rect2(p+Vector2(side*10-8,-13),Vector2(16,37)),fur)
		else:
			for side:float in [-1.0,1.0]:
				draw_rect(Rect2(p+Vector2(side*11-8,-15),Vector2(16,26)),fur)
				draw_rect(Rect2(p+Vector2(side*11-8,-15),Vector2(16,6)),cuff)
				draw_rect(Rect2(p+Vector2(side*11-10,9),Vector2(20,9)),fur.darkened(.25))
		draw_string(font,center+Vector2(-20,27),amount_label(amount),HORIZONTAL_ALIGNMENT_RIGHT,40,14,Color.WHITE)
		if show_name:draw_string(font,center+Vector2(-38,54),["Couro lobo","Gorro","Jaqueta","Calça","Botas"][item-67],HORIZONTAL_ALIGNMENT_CENTER,76,13,Color.WHITE)
	elif item==66 and amount>0:
		var p:=center+Vector2(0,-3)
		var outer:=PackedVector2Array([p+Vector2(-8,-23),p+Vector2(8,-23),p+Vector2(11,-13),p+Vector2(21,-15),p+Vector2(20,-4),p+Vector2(12,-1),p+Vector2(21,12),p+Vector2(17,21),p+Vector2(8,16),p+Vector2(5,24),p+Vector2(-8,22),p+Vector2(-12,15),p+Vector2(-21,19),p+Vector2(-22,10),p+Vector2(-13,-2),p+Vector2(-21,-6),p+Vector2(-20,-15),p+Vector2(-11,-12)])
		draw_colored_polygon(outer,Color("#825334"))
		var inner:=PackedVector2Array()
		for point:Vector2 in outer:inner.append(p+(point-p)*.79)
		draw_colored_polygon(inner,Color("#c39a6e"))
		draw_line(p+Vector2(-2,-17),p+Vector2(2,17),Color("#e8cda7"),3,true)
		draw_string(font,center+Vector2(-20,27),amount_label(amount),HORIZONTAL_ALIGNMENT_RIGHT,40,14,Color.WHITE)
		if show_name: draw_string(font,center+Vector2(-38,54),"Couro coelho",HORIZONTAL_ALIGNMENT_CENTER,76,13,Color.WHITE)
	elif item==65 and amount>0:
		var p:=center+Vector2(0,-2)
		if atlas!=null: draw_texture_rect_region(atlas,Rect2(p-Vector2(20,20),Vector2(40,40)),Rect2(416,0,32,32))
		else: draw_rect(Rect2(p-Vector2(20,20),Vector2(40,40)),Color("#c99a35"))
		draw_string(font,center+Vector2(-20,27),amount_label(amount),HORIZONTAL_ALIGNMENT_RIGHT,40,14,Color.WHITE)
		if show_name: draw_string(font,center+Vector2(-38,54),"Palha",HORIZONTAL_ALIGNMENT_CENTER,76,13,Color.WHITE)
	elif item in [58,59,60,61,62] and amount>0:
		var p:=center+Vector2(0,-3)
		var label: String=""
		if item==58:
			for off: Vector2 in [Vector2(-10,-3),Vector2(4,7),Vector2(10,-10)]:
				draw_colored_polygon(PackedVector2Array([p+off+Vector2(-6,3),p+off+Vector2(-1,-8),p+off+Vector2(5,-2),p+off+Vector2(0,7)]),Color("#c9d88e"))
			label="Sem. trigo"
		elif item==59:
			for i in range(3):
				var x:=float(i-1)*12.0
				var top:=float(i%2)*4.0-22.0
				draw_line(p+Vector2(x,20),p+Vector2(x,top),Color("#a49657"),2.5,true)
				for k in range(4):
					var y:=top+float(k)*5.5+5.0
					for sign_value:float in [-1.0,1.0]:
						var base:=p+Vector2(x,y+3)
						var tip:=p+Vector2(x+sign_value*5.5,y-5)
						var a:=base+Vector2(sign_value*6.3,-1)
						var b:=base+Vector2(0,-5.0)
						draw_colored_polygon(PackedVector2Array([base,a,tip,b]),Color("#efd386"))
						draw_polyline(PackedVector2Array([base,a,tip,b,base]),Color("#a47639"),.8,true)
			label="Trigo"
		elif item in [60,61]:
			var scale_factor:=.72 if item==60 else 1.0
			var points:=PackedVector2Array()
			for pt:Vector2 in [Vector2(-20,4),Vector2(-16,-10),Vector2(-5,-16),Vector2(10,-14),Vector2(18,-7),Vector2(21,4),Vector2(14,13),Vector2(-1,16),Vector2(-15,12)]:
				points.append(p+pt*scale_factor)
			draw_colored_polygon(points,Color("#be9256"))
			var outline:=points.duplicate()
			outline.append(points[0])
			draw_polyline(outline,Color("#795339"),1.5,true)
			for off:Vector2 in [Vector2(-9,5),Vector2(4,-6),Vector2(13,5)]:
				draw_circle(p+off*scale_factor,2.4*scale_factor,Color("#805a35"))
				draw_circle(p+(off+Vector2(1,-1))*scale_factor,1.0*scale_factor,Color("#e1c18b"))
			if item==60:
				draw_line(p+Vector2(0,-8),p+Vector2(5,-20),Color("#90c56c"),4,true)
				draw_line(p+Vector2(5,-20),p+Vector2(10,-23),Color("#b9d99a"),3,true)
			label="Sem. batata" if item==60 else "Batata"
		else:
			draw_colored_polygon(PackedVector2Array([p+Vector2(-21,10),p+Vector2(-20,-5),p+Vector2(-10,-14),p+Vector2(10,-14),p+Vector2(20,-5),p+Vector2(21,10)]),Color("#d9a563"))
			for x: float in [-10,0,10]: draw_line(p+Vector2(x,-9),p+Vector2(x-4,0),Color("#80542e"),3,true)
			label="Pão"
		draw_string(font,center+Vector2(-20,27),amount_label(amount),HORIZONTAL_ALIGNMENT_RIGHT,40,14,Color.WHITE)
		if show_name: draw_string(font,center+Vector2(-38,54),label,HORIZONTAL_ALIGNMENT_CENTER,76,12,Color.WHITE)
	elif item in [73,74] and amount>0:
		var p:=center+Vector2(0,-3)
		# Open rim and recessed interior, with visible chunky ingredients
		# only on the filled icon (shape/texture, not solely color).
		var rim:=PackedVector2Array([p+Vector2(-23,-8),p+Vector2(-15,-16),p+Vector2(15,-16),p+Vector2(23,-8),p+Vector2(15,13),p+Vector2(-15,13)])
		draw_colored_polygon(rim,Color("#a36c3b"))
		var top:=PackedVector2Array([p+Vector2(-23,-8),p+Vector2(-15,-16),p+Vector2(15,-16),p+Vector2(23,-8),p+Vector2(15,0),p+Vector2(-15,0)])
		draw_colored_polygon(top,Color("#e9bf87"))
		draw_rect(Rect2(p+Vector2(-15,-11),Vector2(30,8)),Color("#734725") if item==73 else Color("#c98b45"))
		if item==74:
			for off:Vector2 in [Vector2(-10,-10),Vector2(5,-9),Vector2(-2,-5)]:draw_rect(Rect2(p+off,Vector2(5,4)),Color("#f18132"))
			for off:Vector2 in [Vector2(-2,-10),Vector2(-12,-4),Vector2(9,-5)]:draw_rect(Rect2(p+off,Vector2(6,4)),Color("#f8e1a8"))
		draw_line(p+Vector2(-13,8),p+Vector2(13,8),Color("#754a2b"),2,true)
		draw_string(font,center+Vector2(-20,27),amount_label(amount),HORIZONTAL_ALIGNMENT_RIGHT,40,14,Color.WHITE)
		if show_name:draw_string(font,center+Vector2(-38,54),"Gamela" if item==73 else "Ensopado",HORIZONTAL_ALIGNMENT_CENTER,76,14,Color.WHITE)
	elif item==43 and amount>0:
		var p:=center+Vector2(0,-3)
		draw_colored_polygon(PackedVector2Array([p+Vector2(-19,6),p+Vector2(-10,-14),p+Vector2(15,-14),p+Vector2(22,6)]),Color("#c5cfd5"))
		draw_colored_polygon(PackedVector2Array([p+Vector2(-19,6),p+Vector2(22,6),p+Vector2(16,16),p+Vector2(-14,16)]),Color("#82949e"))
		draw_line(p+Vector2(-9,-11),p+Vector2(13,-11),Color("#ecf2f5"),2.0,true)
		draw_string(font,center+Vector2(-20,27),amount_label(amount),HORIZONTAL_ALIGNMENT_RIGHT,40,14,Color.WHITE)
		if show_name: draw_string(font,center+Vector2(-38,54),"Lingote",HORIZONTAL_ALIGNMENT_CENTER,76,14,Color.WHITE)
	elif item in [1,2,3,5,6,10,15,40,41,46] and amount>0:
		var top: int=12 if item==46 else (10 if item==40 else (11 if item==41 else TILES[item]))
		var side: int=4 if item==1 else (8 if item==15 else top)
		var p := center+Vector2(0,-10)
		textured_face(PackedVector2Array([p+Vector2(0,-10),p+Vector2(20,2),p+Vector2(0,14),p+Vector2(-20,2)]),top,1.0)
		textured_face(PackedVector2Array([p+Vector2(-20,2),p+Vector2(0,14),p+Vector2(0,31),p+Vector2(-20,19)]),side,.76)
		textured_face(PackedVector2Array([p+Vector2(0,14),p+Vector2(20,2),p+Vector2(20,19),p+Vector2(0,31)]),side,.9)
		draw_string(font,center+Vector2(-20,27),amount_label(amount),HORIZONTAL_ALIGNMENT_RIGHT,40,14,Color.WHITE)
		var display_name: String=SPECIES.wood_name(item).replace(" de "," ") if item in [5,6,10] else ("Areia" if item==46 else ("Min. carvão" if item==40 else ("Min. ferro" if item==41 else NAMES[item])))
		if show_name: draw_string(font,center+Vector2(-38,54),display_name,HORIZONTAL_ALIGNMENT_CENTER,76,13,Color.WHITE)

	elif item==47 and amount>0:
		var p:=center+Vector2(0,-3)
		var rect:=Rect2(p-Vector2(17,17),Vector2(34,34))
		draw_rect(rect,Color(.58,.86,.98,.34),true)
		draw_rect(rect,Color("#a4dce7"),false,3)
		draw_line(p+Vector2(-9,7),p+Vector2(8,-10),Color(.92,1,1,.85),2,true)
		draw_line(p+Vector2(2,11),p+Vector2(11,2),Color(.92,1,1,.65),2,true)
		draw_string(font,center+Vector2(-20,27),amount_label(amount),HORIZONTAL_ALIGNMENT_RIGHT,40,14,Color.WHITE)
		if show_name: draw_string(font,center+Vector2(-38,54),"Vidro",HORIZONTAL_ALIGNMENT_CENTER,76,14,Color.WHITE)
	elif item in [48,49] and amount>0:
		var p:=center+Vector2(0,-4)
		var wood:=Color("#c4a271")
		var side:=Color("#977442")
		if item==48:
			draw_colored_polygon(PackedVector2Array([p+Vector2(-20,-5),p+Vector2(0,-15),p+Vector2(20,-5),p+Vector2(0,5)]),wood)
			draw_colored_polygon(PackedVector2Array([p+Vector2(-20,-5),p+Vector2(0,5),p+Vector2(0,16),p+Vector2(-20,6)]),side)
			draw_colored_polygon(PackedVector2Array([p+Vector2(0,5),p+Vector2(20,-5),p+Vector2(20,6),p+Vector2(0,16)]),wood.darkened(.1))
		else:
			draw_colored_polygon(PackedVector2Array([p+Vector2(-21,15),p+Vector2(1,-20),p+Vector2(21,-8),p+Vector2(-1,24)]),wood)
			draw_colored_polygon(PackedVector2Array([p+Vector2(-21,15),p+Vector2(-1,24),p+Vector2(-1,27),p+Vector2(-21,18)]),side)
			draw_line(p+Vector2(-11,0),p+Vector2(9,10),side,2,true)
		draw_string(font,center+Vector2(-20,27),amount_label(amount),HORIZONTAL_ALIGNMENT_RIGHT,40,14,Color.WHITE)
		if show_name: draw_string(font,center+Vector2(-38,54),"Meia laje" if item==48 else "Telhado",HORIZONTAL_ALIGNMENT_CENTER,76,14,Color.WHITE)
	elif item==57 and amount>0:
		var p:=center+Vector2(0,-3)
		draw_rect(Rect2(p+Vector2(-3,-2),Vector2(6,23)),Color("#8d6038"))
		draw_rect(Rect2(p+Vector2(-21,-20),Vector2(42,25)),Color("#c9a672"))
		draw_rect(Rect2(p+Vector2(-21,-20),Vector2(42,25)),Color("#765431"),false,2)
		for y in [-13,-6]: draw_line(p+Vector2(-13,y),p+Vector2(12,y),Color("#493623"),2.5,true)
		draw_string(font,center+Vector2(-20,27),amount_label(amount),HORIZONTAL_ALIGNMENT_RIGHT,40,14,Color.WHITE)
		if show_name: draw_string(font,center+Vector2(-38,54),"Placa",HORIZONTAL_ALIGNMENT_CENTER,76,14,Color.WHITE)
	elif item==8 and amount>0:
		var p:=center+Vector2(0,1)
		draw_circle(p+Vector2(2,3),17,Color("#592220"))
		draw_circle(p+Vector2(-4,0),14,Color("#c43d32"))
		draw_circle(p+Vector2(5,0),14,Color("#e15443"))
		draw_circle(p+Vector2(-7,-8),4,Color("#ffb19d"))
		draw_line(p+Vector2(0,-10),p+Vector2(3,-21),Color("#76512a"),3)
		draw_colored_polygon(PackedVector2Array([p+Vector2(2,-16),p+Vector2(12,-22),p+Vector2(9,-13)]),Color("#8ab65a"))
		draw_string(font,center+Vector2(-20,27),amount_label(amount),HORIZONTAL_ALIGNMENT_RIGHT,40,14,Color.WHITE)
		if show_name: draw_string(font,center+Vector2(-38,54),NAMES[item],HORIZONTAL_ALIGNMENT_CENTER,76,14,Color.WHITE)

	elif item==9 and amount>0:
		var p:=center+Vector2(0,2)
		draw_line(p+Vector2(0,18),p+Vector2(0,-22),Color("#61452e"),5,true)
		draw_line(p+Vector2(-1,17),p+Vector2(-1,-21),Color("#c0a06a"),1.5,true)
		for pair: Array in [[Vector2(0,5),Vector2(-22,-6),7.0],[Vector2(0,1),Vector2(22,-9),7.0],[Vector2(0,-8),Vector2(-17,-19),6.0],[Vector2(0,-11),Vector2(17,-23),6.0],[Vector2(0,-18),Vector2(-5,-27),3.5]]:
			var base:Vector2=p+pair[0]
			var tip:Vector2=p+pair[1]
			var axis:Vector2=tip-base
			var tangent:=Vector2(-axis.y,axis.x).normalized()*float(pair[2])
			var middle:=base+axis*.56
			var a:=base+axis*.28+tangent*.8
			var b:=base+axis*.65+tangent
			var c:=base+axis*.65-tangent
			var d:=base+axis*.28-tangent*.8
			draw_colored_polygon(PackedVector2Array([base,a,b,tip,middle]),Color("#70984b"))
			draw_colored_polygon(PackedVector2Array([base,middle,tip,c,d]),Color("#a8c66e"))
			draw_polyline(PackedVector2Array([base,a,b,tip,c,d,base]),Color("#365339"),1.25,true)
			draw_line(base,tip,Color("#e0d69c"),1.25,true)
		draw_string(font,center+Vector2(-20,27),amount_label(amount),HORIZONTAL_ALIGNMENT_RIGHT,40,14,Color.WHITE)
		if show_name: draw_string(font,center+Vector2(-38,54),NAMES[item],HORIZONTAL_ALIGNMENT_CENTER,76,14,Color.WHITE)

	elif item==11 and amount>0:
		var p:=center+Vector2(0,-1)
		draw_line(p+Vector2(-15,15),p+Vector2(12,-18),Color("#473520"),7,true)
		draw_line(p+Vector2(-15,15),p+Vector2(12,-18),Color("#bc965f"),4.5,true)
		draw_line(p+Vector2(-5,17),p+Vector2(19,-9),Color("#795532"),5,true)
		draw_string(font,center+Vector2(-20,27),amount_label(amount),HORIZONTAL_ALIGNMENT_RIGHT,40,14,Color.WHITE)
		if show_name: draw_string(font,center+Vector2(-38,54),NAMES[item],HORIZONTAL_ALIGNMENT_CENTER,76,14,Color.WHITE)

	elif item in [12,13,63,64] and amount>0:
		var p:=center+Vector2(0,-1)
		var iron:=item in [63,64]
		draw_arc(p+Vector2(0,-8),19,PI,TAU,18,Color("#bb9975"),3,true)
		draw_colored_polygon(PackedVector2Array([p+Vector2(-18,-11),p+Vector2(18,-11),p+Vector2(12,18),p+Vector2(-12,18)]),Color("#b1bec5") if iron else Color("#9e7345"))
		draw_colored_polygon(PackedVector2Array([p+Vector2(-18,-11),p+Vector2(18,-11),p+Vector2(12,-4),p+Vector2(-12,-4)]),(Color("#52636e") if iron else Color("#5c4229")) if item in [12,63] else Color("#48a7d7"))
		for x in ([] if iron else [-8,0,8]): draw_line(p+Vector2(x,-2),p+Vector2(x*.7,16),Color("#72512f"),1.5,true)
		draw_line(p+Vector2(-15,10),p+Vector2(15,10),Color("#e0e8ec") if iron else Color("#d0b18b"),2,true)
		draw_string(font,center+Vector2(-20,27),amount_label(amount),HORIZONTAL_ALIGNMENT_RIGHT,40,14,Color.WHITE)
		if show_name: draw_string(font,center+Vector2(-38,54),("Balde F." if iron else "Balde M.") if item in [12,63] else ("Água F." if iron else "Água M."),HORIZONTAL_ALIGNMENT_CENTER,76,14,Color.WHITE)

	elif item==14 and amount>0:
		var p:=center+Vector2(0,-2)
		draw_line(p+Vector2(-16,17),p+Vector2(12,-15),Color("#634127"),8,true)
		draw_line(p+Vector2(-12,12),p+Vector2(12,-15),Color("#ac7b46"),5,true)
		draw_circle(p+Vector2(12,-15),10,Color("#805531"))
		draw_circle(p+Vector2(10,-17),7,Color("#b1844f"))
		draw_line(p+Vector2(-17,17),p+Vector2(-9,8),Color("#563a27"),4,true)
		draw_string(font,center+Vector2(-20,27),amount_label(amount),HORIZONTAL_ALIGNMENT_RIGHT,40,14,Color.WHITE)
		if show_name: draw_string(font,center+Vector2(-38,54),NAMES[item],HORIZONTAL_ALIGNMENT_CENTER,76,14,Color.WHITE)

	elif item==76 and amount>0:
		var p:=center+Vector2(0,-1)
		draw_line(p+Vector2(-15,18),p+Vector2(9,-11),Color("#634127"),7,true)
		draw_line(p+Vector2(-13,15),p+Vector2(9,-11),Color("#ad7c49"),4,true)
		draw_polyline(PackedVector2Array([p+Vector2(-3,-20),p+Vector2(21,-5),p+Vector2(17,3)]),Color("#c8a572"),7,true)
		draw_string(font,center+Vector2(-20,27),amount_label(amount),HORIZONTAL_ALIGNMENT_RIGHT,40,14,Color.WHITE)
		if show_name:draw_string(font,center+Vector2(-38,54),"Enxada",HORIZONTAL_ALIGNMENT_CENTER,76,14,Color.WHITE)
	elif (item>=17 and item<=22 or item==72) and amount>0:
		var p:=center+Vector2(0,-1)
		var head:=Color("#effaff") if item==72 else (Color("#a2a7ac") if item in [18,20,22] else Color("#c8a572"))
		draw_line(p+Vector2(-15,18),p+Vector2(9,-11),Color("#634127"),7,true)
		draw_line(p+Vector2(-13,15),p+Vector2(9,-11),Color("#ad7c49"),4,true)
		if item in [17,18,72]:
			draw_polyline(PackedVector2Array([p+Vector2(-13,-17),p+Vector2(-7,-22),p+Vector2(8,-17),p+Vector2(20,-4),p+Vector2(18,2)]),head,6,true)
			if item==72:draw_line(p+Vector2(3,-15),p+Vector2(12,-6),Color("#425667"),4,true)
		elif item in [19,20]:
			draw_colored_polygon(PackedVector2Array([p+Vector2(1,-6),p+Vector2(3,-20),p+Vector2(20,-15),p+Vector2(24,0),p+Vector2(12,3)]),head)
		else:
			draw_colored_polygon(PackedVector2Array([p+Vector2(0,-10),p+Vector2(7,-24),p+Vector2(22,-18),p+Vector2(22,-6),p+Vector2(10,-1)]),head)
		draw_string(font,center+Vector2(-20,27),amount_label(amount),HORIZONTAL_ALIGNMENT_RIGHT,40,14,Color.WHITE)
		if show_name: draw_string(font,center+Vector2(-38,54),"Picareta F." if item==72 else NAMES[item],HORIZONTAL_ALIGNMENT_CENTER,76,14,Color.WHITE)

	elif item in [37,77] and amount>0:
		var p:=center+Vector2(0,-3)
		var leather:=item==77
		draw_rect(Rect2(p+Vector2(-21,3),Vector2(42,9)),Color("#9b693f"))
		draw_rect(Rect2(p+Vector2(-19,-10),Vector2(38,15)),Color("#b49a86") if leather else Color("#d4ad55"))
		if leather:
			draw_rect(Rect2(p+Vector2(-17,-8),Vector2(24,11)),Color("#d0b59c"))
			for x:float in [-12.0,-5.0,2.0]:draw_line(p+Vector2(x,-6),p+Vector2(x+2,-5),Color("#a48a74"),1.0)
		else:
			for x:float in [-15.0,-11.0,-7.0,-3.0,1.0,5.0]:draw_line(p+Vector2(x,-9),p+Vector2(x+2,4),Color("#b78b3e"),1.0)
			for x:float in [-10.0,2.0]:draw_rect(Rect2(p+Vector2(x,-10),Vector2(2,15)),Color("#805a33"))
		draw_rect(Rect2(p+Vector2(8,-10),Vector2(11,12)),Color("#efdfcb") if leather else Color("#ead6a6"))
		draw_rect(Rect2(p+Vector2(-19,11),Vector2(5,7)),Color("#69492b"))
		draw_rect(Rect2(p+Vector2(14,11),Vector2(5,7)),Color("#69492b"))
		draw_string(font,center+Vector2(-20,27),amount_label(amount),HORIZONTAL_ALIGNMENT_RIGHT,40,14,Color.WHITE)
		if show_name: draw_string(font,center+Vector2(-38,54),"Cama couro" if leather else "Cama feno",HORIZONTAL_ALIGNMENT_CENTER,76,13,Color.WHITE)
	elif item==36 and amount>0:
		var p:=center+Vector2(0,-1)
		draw_colored_polygon(PackedVector2Array([p+Vector2(-19,8),p+Vector2(-14,-14),p+Vector2(3,-21),p+Vector2(19,-9),p+Vector2(16,15),p+Vector2(-5,20)]),Color("#393633"))
		draw_line(p+Vector2(-12,-9),p+Vector2(5,-16),Color("#77716a"),3,true)
		draw_string(font,center+Vector2(-20,27),amount_label(amount),HORIZONTAL_ALIGNMENT_RIGHT,40,14,Color.WHITE)
		if show_name: draw_string(font,center+Vector2(-38,54),"Carvão veg.",HORIZONTAL_ALIGNMENT_CENTER,76,13,Color.WHITE)
	elif item==83 and amount>0:
		var p:=center+Vector2(0,-1)
		draw_colored_polygon(PackedVector2Array([p+Vector2(-25,-10),p+Vector2(11,-23),p+Vector2(25,7),p+Vector2(-11,19)]),Color("#9c795b"))
		draw_colored_polygon(PackedVector2Array([p+Vector2(-20,-9),p+Vector2(10,-18),p+Vector2(20,6),p+Vector2(-10,14)]),Color("#d9c4ab"))
		for i:int in range(4):draw_line(p+Vector2(-15+7*i,-9),p+Vector2(-7+7*i,8),Color("#baa38c"),1.3)
		draw_string(font,center+Vector2(-20,27),amount_label(amount),HORIZONTAL_ALIGNMENT_RIGHT,40,14,Color.WHITE)
		if show_name:draw_string(font,center+Vector2(-38,54),"Tapete",HORIZONTAL_ALIGNMENT_CENTER,76,13,Color.WHITE)
	elif item==79 and amount>0:
		var p:=center+Vector2(0,-1)
		draw_rect(Rect2(p+Vector2(-14,-24),Vector2(28,43)),Color("#ad8a54"))
		draw_rect(Rect2(p+Vector2(-10,-20),Vector2(20,19)),Color("#5a4128"))
		draw_rect(Rect2(p+Vector2(-7,-17),Vector2(14,13)),Color("#b8e7fa"))
		draw_line(p+Vector2(-5,-7),p+Vector2(4,-15),Color.WHITE,2,true)
		draw_circle(p+Vector2(8,5),3,Color("#45423d"))
		draw_string(font,center+Vector2(-20,27),amount_label(amount),HORIZONTAL_ALIGNMENT_RIGHT,40,14,Color.WHITE)
		if show_name:draw_string(font,center+Vector2(-38,54),"P. janela",HORIZONTAL_ALIGNMENT_CENTER,76,13,Color.WHITE)
	elif item in [24,26,27,29,30,31,32,35] and amount>0:
		var p:=center+Vector2(0,-1)
		var wood:=Color("#ad8a54")
		var dark:=Color("#664725")
		match item:
			24:
				draw_rect(Rect2(p+Vector2(-13,-24),Vector2(26,43)),wood)
				for x in [-5,4]: draw_line(p+Vector2(x,-24),p+Vector2(x,19),dark,2)
				draw_circle(p+Vector2(8,0),3,Color("#504c46"))
			26,27:
				for x in [-17,17]: draw_rect(Rect2(p+Vector2(x-3,-20),Vector2(6,40)),dark)
				for y in [-10,8]: draw_rect(Rect2(p+Vector2(-18,y-3),Vector2(36,6)),wood)
				if item==27:
					draw_line(p+Vector2(-12,9),p+Vector2(11,-10),dark,4,true)
					draw_rect(Rect2(p+Vector2(10,-3),Vector2(6,5)),Color("#c4c2b9"))
			29:
				for x in [-12,12]: draw_line(p+Vector2(x,-23),p+Vector2(x,21),dark,5)
				for y in [-16,-4,8,20]: draw_line(p+Vector2(-12,y),p+Vector2(12,y),wood,4)
			30:
				draw_rect(Rect2(p+Vector2(-20,-13),Vector2(40,33)),wood)
				draw_rect(Rect2(p+Vector2(-21,-18),Vector2(42,9)),dark)
				draw_rect(Rect2(p+Vector2(-4,-9),Vector2(8,8)),Color("#c4c2b9"))
			31:
				draw_rect(Rect2(p+Vector2(-18,-20),Vector2(36,40)),Color("#888e91"))
				draw_rect(Rect2(p+Vector2(-12,-3),Vector2(24,16)),Color("#30343a"))
			32:
				draw_line(p+Vector2(-4,18),p+Vector2(3,-12),dark,7)
				draw_circle(p+Vector2(4,-14),10,Color("#f2a44b"))
				draw_circle(p+Vector2(4,-17),6,Color("#ffdf77"))
			35:
				draw_colored_polygon(PackedVector2Array([p+Vector2(-21,18),p+Vector2(21,18),p+Vector2(21,-20),p+Vector2(1,-20),p+Vector2(1,-1),p+Vector2(-21,-1)]),wood)
		draw_string(font,center+Vector2(-20,27),amount_label(amount),HORIZONTAL_ALIGNMENT_RIGHT,40,14,Color.WHITE)
		if show_name: draw_string(font,center+Vector2(-38,54),NAMES[item],HORIZONTAL_ALIGNMENT_CENTER,76,14,Color.WHITE)

	elif item>=50 and item<=56 and amount>0:
		var p:=center+Vector2(0,-1)
		var steel:=Color("#a9b7bf")
		var edge:=Color("#586c77")
		var timber:=Color("#ab824e")
		match item:
			50:
				draw_rect(Rect2(p+Vector2(-19,-20),Vector2(38,20)),steel)
				for side: float in [-1.0,1.0]: draw_rect(Rect2(p+Vector2(13*side-5,-4),Vector2(10,14)),edge)
				draw_rect(Rect2(p+Vector2(-13,-8),Vector2(26,6)),edge)
			51:
				draw_colored_polygon(PackedVector2Array([p+Vector2(-24,-20),p+Vector2(-10,-23),p+Vector2(0,-15),p+Vector2(10,-23),p+Vector2(24,-20),p+Vector2(16,-3),p+Vector2(12,19),p+Vector2(-12,19),p+Vector2(-16,-3)]),steel)
				draw_line(p+Vector2(-12,10),p+Vector2(12,10),edge,3)
			52,53:
				for side: float in [-1.0,1.0]:
					draw_rect(Rect2(p+Vector2(side*10-7,-17 if item==52 else -6),Vector2(14,35 if item==52 else 24)),steel)
					if item==53: draw_rect(Rect2(p+Vector2(side*10-8,12),Vector2(16,8)),edge)
				if item==52: draw_rect(Rect2(p+Vector2(-17,-20),Vector2(34,8)),edge)
			54:
				draw_colored_polygon(PackedVector2Array([p+Vector2(-20,-22),p+Vector2(20,-22),p+Vector2(17,6),p+Vector2(0,22),p+Vector2(-17,6)]),edge)
				draw_colored_polygon(PackedVector2Array([p+Vector2(-15,-17),p+Vector2(15,-17),p+Vector2(12,4),p+Vector2(0,15),p+Vector2(-12,4)]),timber)
				draw_circle(p,6,steel)
			55:
				draw_polyline(PackedVector2Array([p+Vector2(-12,-22),p+Vector2(8,-14),p+Vector2(18,0),p+Vector2(8,14),p+Vector2(-12,22)]),timber,6,true)
				draw_line(p+Vector2(-12,-22),p+Vector2(-12,22),Color("#d6cbac"),2)
			56:
				draw_line(p+Vector2(-15,18),p+Vector2(15,-18),timber,4,true)
				draw_colored_polygon(PackedVector2Array([p+Vector2(8,-17),p+Vector2(20,-24),p+Vector2(16,-12)]),steel)
		draw_string(font,center+Vector2(-20,27),amount_label(amount),HORIZONTAL_ALIGNMENT_RIGHT,40,14,Color.WHITE)
		if show_name: draw_string(font,center+Vector2(-38,54),["Capacete","Peitoral","Calças","Botas","Escudo","Arco","Flechas"][item-50],HORIZONTAL_ALIGNMENT_CENTER,76,14,Color.WHITE)

	elif item in [16,23] and amount>0:
		var p:=center+Vector2(0,-1)
		draw_colored_polygon(PackedVector2Array([p+Vector2(-9,5),p+Vector2(15,-21),p+Vector2(20,-12),p+Vector2(-2,11)]),Color("#a2a7ac") if item==23 else Color("#c8a572"))
		draw_line(p+Vector2(-13,1),p+Vector2(3,14),Color("#795333"),5,true)
		draw_line(p+Vector2(-7,9),p+Vector2(-17,21),Color("#654426"),7,true)
		draw_string(font,center+Vector2(-20,27),amount_label(amount),HORIZONTAL_ALIGNMENT_RIGHT,40,14,Color.WHITE)
		if show_name: draw_string(font,center+Vector2(-38,54),NAMES[item],HORIZONTAL_ALIGNMENT_CENTER,76,14,Color.WHITE)

