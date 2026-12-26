extends RefCounted
# Small native vector pictograms, accessible without relying on emoji fonts.
# Every symbol is distinctive even in grayscale, text remains selectable.
static func icon(name:String)->Texture2D:
	var shapes:=""
	match name:
		"flame":shapes='<path d="M33 5 Q45 20 43 29 Q48 28 51 22 Q59 40 48 51 Q41 60 32 60 Q10 60 10 41 Q10 31 23 19 Q24 28 29 31 Q36 21 33 5Z M32 38 Q19 50 32 56 Q45 50 32 38Z" fill="none"/>'
		"play":shapes='<path d="M23 12 L49 32 L23 52 Z" fill="#f6e2a6" stroke="#f6e2a6"/>'
		"world":shapes='<circle cx="32" cy="32" r="22" fill="none"/><ellipse cx="32" cy="32" rx="11" ry="22" fill="none"/><path d="M11 24h42M11 40h42"/>'
		"new":shapes='<circle cx="25" cy="32" r="18" fill="none"/><path d="M7 32h36M25 14v36M49 9v22M38 20h22"/>'
		"save":shapes='<path d="M11 12h37l5 6v34H11Z M19 12v18h24V12 M19 51V37h26v14" fill="none"/>'
		"host":shapes='<path d="M7 27h27v22H7Z M43 34h15v15H43Z M20 49v6M13 55h14M32 43h11M22 13Q36 2 49 13 M27 19Q36 12 44 19" fill="none"/>'
		"join":shapes='<circle cx="18" cy="21" r="8"/><circle cx="46" cy="21" r="8"/><path d="M5 49v-9q0-9 13-9t13 9v9 M33 49v-9q0-9 13-9t13 9v9 M23 55h18" fill="none"/>'
		"home":shapes='<path d="M8 30L32 9 56 30 M15 27v27h34V27 M26 54V37h12v17" fill="none"/>'
		"gear":shapes='<path d="M25 6h14l2 8 8 4 8-2 5 12-6 5-2 9 4 7-10 8-7-4-9 2-5 6-13-5v-8L8 41l-6-3V25l8-3 5-8-1-6 11-2Z" fill="none"/><circle cx="32" cy="32" r="9" fill="none"/>'
		"download":shapes='<path d="M32 9v32M20 29l12 12 12-12M10 43v11h44V43" fill="none"/>'
		"exit":shapes='<path d="M31 10H9v44h22 M24 32h30 M44 21l11 11-11 11" fill="none"/>'
		"dice":shapes='<rect x="12" y="11" width="40" height="42" rx="7" fill="none"/><circle cx="22" cy="21" r="3"/><circle cx="42" cy="21" r="3"/><circle cx="32" cy="32" r="3"/><circle cx="22" cy="43" r="3"/><circle cx="42" cy="43" r="3"/>'
		"back":shapes='<path d="M53 32H12M25 17L10 32l15 15" fill="none"/>'
		_:shapes='<circle cx="32" cy="32" r="17"/>'
	var image:=Image.new()
	image.load_svg_from_string('<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64" viewBox="0 0 64 64"><g fill="#f6e2a6" stroke="#f6e2a6" stroke-width="3.4" stroke-linejoin="round" stroke-linecap="round">'+shapes+'</g></svg>')
	return ImageTexture.create_from_image(image)

static func box(fill:Color,line:Color,radius:int=9,margin:float=10,border:int=2)->StyleBoxFlat:
	var style:=StyleBoxFlat.new()
	style.bg_color=fill
	style.border_color=line
	style.set_border_width_all(border)
	style.set_corner_radius_all(radius)
	style.content_margin_left=margin
	style.content_margin_right=margin
	style.content_margin_top=margin
	style.content_margin_bottom=margin
	return style

static func panel(node:PanelContainer)->void:
	var style:=box(Color("#1c2929"),Color("#cfad65"),14,19,2)
	style.shadow_color=Color(0,0,0,.65)
	style.shadow_size=12
	style.shadow_offset=Vector2(0,6)
	node.add_theme_stylebox_override("panel",style)

static func button(node:Button,name:String,min_height:float=54)->void:
	node.custom_minimum_size.y=min_height
	node.icon=icon(name)
	node.expand_icon=true
	node.add_theme_constant_override("icon_max_width",34)
	node.add_theme_constant_override("h_separation",13)
	node.add_theme_font_size_override("font_size",20)
	node.add_theme_color_override("font_color",Color("#f7f3e3"))
	node.add_theme_color_override("font_hover_color",Color.WHITE)
	node.add_theme_color_override("font_pressed_color",Color.WHITE)
	node.add_theme_stylebox_override("normal",box(Color("#304344"),Color("#768986"),8,12,1))
	node.add_theme_stylebox_override("hover",box(Color("#405657"),Color("#f6e2a6"),8,12,2))
	node.add_theme_stylebox_override("pressed",box(Color("#253536"),Color("#ffffff"),8,12,2))
	node.add_theme_stylebox_override("disabled",box(Color("#252d2e"),Color("#536060"),8,12,1))
	var focused:=box(Color(0,0,0,0),Color.WHITE,8,12,3)
	focused.draw_center=false
	node.add_theme_stylebox_override("focus",focused)
	node.size_flags_horizontal=Control.SIZE_EXPAND_FILL

static func label(node:Label,big:bool=false)->void:
	node.add_theme_font_size_override("font_size",28 if big else 17)
	node.add_theme_color_override("font_color",Color("#f6e2a6") if big else Color("#e6ebe3"))
