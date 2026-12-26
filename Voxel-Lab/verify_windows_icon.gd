extends SceneTree
# Read-only build verification. Parses PE resources as data; never starts
# the executable. Compares the default icon group's decoded images to our ICO.
const REQUIRED:=[16,32,48,64,128,256]
const ICO_PATH:="res://branding/reino-goblin.ico"

func _initialize()->void:
	var args:=OS.get_cmdline_user_args()
	var exe:=args[0] if not args.is_empty() else "res://../voxel-dist/Clareira-Voxel-Lab.exe"
	var expected:=FileAccess.get_file_as_bytes(ICO_PATH)
	var raw:=FileAccess.get_file_as_bytes(exe)
	if verify_pe(raw,expected):
		print("WINDOWS ICON PE OK: default icon group matches all six Reino Goblin frames")
		quit(0)
	else:
		printerr("WINDOWS ICON PE FAIL: default icon resource not the approved ICO")
		quit(1)

static func valid_span(raw:PackedByteArray,offset:int,length:int)->bool:
	return offset>=0 and length>=0 and offset<=raw.size() and length<=raw.size()-offset

static func ico_entries(raw:PackedByteArray)->Array:
	if not valid_span(raw,0,6) or raw.decode_u16(0)!=0 or raw.decode_u16(2)!=1:return []
	var count:=raw.decode_u16(4)
	if count<1 or count>64 or not valid_span(raw,6,count*16):return []
	var rows:Array=[]
	for i in range(count):
		var base:=6+i*16
		var w:=256 if raw[base]==0 else int(raw[base])
		var h:=256 if raw[base+1]==0 else int(raw[base+1])
		var amount:=raw.decode_u32(base+8)
		var offset:=raw.decode_u32(base+12)
		if amount<=0 or not valid_span(raw,offset,amount):return []
		rows.append({"w":w,"h":h,"header":raw.slice(base,base+12),"data":raw.slice(offset,offset+amount)})
	return rows

static func icon_image(payload:PackedByteArray,w:int,h:int)->Image:
	if w<=0 or h<=0 or w>256 or h>256:return null
	var img:=Image.new()
	if valid_span(payload,0,8) and payload.decode_u32(0)==0x474e5089:
		if img.load_png_from_buffer(payload)!=OK or img.get_width()!=w or img.get_height()!=h:return null
		img.convert(Image.FORMAT_RGBA8)
		return img
	# The Windows exporter can store a raw DIB rather than a PNG. Decode
	# ordinary 32-bit or 24-bit BGRA/BGR icons with their AND mask.
	if not valid_span(payload,0,40):return null
	var header:=int(payload.decode_u32(0))
	var bits:=int(payload.decode_u16(14))
	var stored_height:=payload.decode_s32(8)
	if header<40 or payload.decode_s32(4)!=w or absi(stored_height)!=h*2 or payload.decode_u32(16)!=0 or bits not in [24,32]:return null
	var stride:=((w*bits+31)/32)*4
	var mask_stride:=((w+31)/32)*4
	var pixels:=stride*h
	var mask:=header+pixels
	if not valid_span(payload,header,pixels):return null
	var rgba:=PackedByteArray();rgba.resize(w*h*4)
	var any_alpha:=false
	for y in range(h):
		var source_y:=h-1-y if stored_height>0 else y
		for x in range(w):
			var src:=header+source_y*stride+x*(bits/8)
			var dst:=(y*w+x)*4
			rgba[dst]=payload[src+2];rgba[dst+1]=payload[src+1];rgba[dst+2]=payload[src]
			rgba[dst+3]=payload[src+3] if bits==32 else 255
			any_alpha=any_alpha or rgba[dst+3]>0
	for y in range(h):
		var source_y:=h-1-y if stored_height>0 else y
		for x in range(w):
			var dst:=(y*w+x)*4+3
			if valid_span(payload,mask+source_y*mask_stride+x/8,1) and (payload[mask+source_y*mask_stride+x/8] & (0x80>>(x%8)))!=0:
				rgba[dst]=0
			elif bits==32 and not any_alpha:
				rgba[dst]=255
	return Image.create_from_data(w,h,false,Image.FORMAT_RGBA8,rgba)

static func same_pixels(a:Image,b:Image)->bool:
	if a==null or b==null or a.get_size()!=b.get_size():return false
	var av:=a.get_data();var bv:=b.get_data()
	if av.size()!=bv.size():return false
	for i in range(0,av.size(),4):
		if av[i+3]!=bv[i+3]:return false
		# Transparent pixels may be zeroed by a different ICO encoder.
		if av[i+3]>0 and (av[i]!=bv[i] or av[i+1]!=bv[i+1] or av[i+2]!=bv[i+2]):return false
	return true

static func expected_images(ico:PackedByteArray)->Dictionary:
	var expected:Dictionary={}
	for row:Dictionary in ico_entries(ico):
		var w:=int(row.w);var h:=int(row.h)
		if w==h and w in REQUIRED:
			var img:=icon_image(row.data,w,h)
			if img==null:return {}
			expected[w]=img
	return expected if expected.size()==REQUIRED.size() else {}

static func pe_sections(raw:PackedByteArray)->Dictionary:
	if not valid_span(raw,0,64) or raw.decode_u16(0)!=0x5a4d:return {}
	var pe:=raw.decode_u32(0x3c)
	if not valid_span(raw,pe,24) or raw.decode_u32(pe)!=0x4550:return {}
	var sections:=int(raw.decode_u16(pe+6));var opt_size:=int(raw.decode_u16(pe+20))
	var optional:=pe+24
	if sections<1 or sections>96 or not valid_span(raw,optional,opt_size):return {}
	var magic:=raw.decode_u16(optional)
	var directory:=112 if magic==0x20b else (96 if magic==0x10b else -1)
	if directory<0 or opt_size<directory+24:return {}
	var resource_rva:=raw.decode_u32(optional+directory+16)
	var resource_size:=raw.decode_u32(optional+directory+20)
	var section_base:=optional+opt_size
	if resource_rva==0 or resource_size<16 or not valid_span(raw,section_base,sections*40):return {}
	var table:Array=[]
	for i in range(sections):
		var off:=section_base+i*40
		table.append([raw.decode_u32(off+12),raw.decode_u32(off+16),raw.decode_u32(off+20)])
	var base:=rva_offset(raw,table,resource_rva,resource_size)
	if base<0:return {}
	return {"base":base,"size":resource_size,"sections":table}

static func rva_offset(raw:PackedByteArray,table:Array,rva:int,length:int)->int:
	for section:Array in table:
		var offset:=rva-int(section[0])
		if offset>=0 and offset<=int(section[1]) and length<=int(section[1])-offset:
			var result:=int(section[2])+offset
			if valid_span(raw,result,length):return result
	return -1

static func directory_rows(raw:PackedByteArray,info:Dictionary,relative:int)->Array:
	var base:=int(info.base)+relative
	var limit:=int(info.size)
	if relative<0 or relative>limit-16 or not valid_span(raw,base,16):return []
	var count:=int(raw.decode_u16(base+12))+int(raw.decode_u16(base+14))
	if count<1 or count>4096 or relative+16+count*8>limit:return []
	var rows:Array=[]
	for i in range(count):
		var offset:=base+16+i*8
		var name:=raw.decode_u32(offset);var target:=raw.decode_u32(offset+4)
		rows.append({"id":int(name & 0x7fffffff),"named":bool(name&0x80000000),"directory":bool(target&0x80000000),"target":int(target&0x7fffffff)})
	return rows

static func resource_payload(raw:PackedByteArray,info:Dictionary,relative:int)->PackedByteArray:
	if relative<0 or relative>int(info.size)-16:return PackedByteArray()
	var data:=int(info.base)+relative
	var rva:=raw.decode_u32(data);var amount:=raw.decode_u32(data+4)
	if amount<=0 or amount>4000000:return PackedByteArray()
	var offset:=rva_offset(raw,info.sections,rva,amount)
	return raw.slice(offset,offset+amount) if offset>=0 else PackedByteArray()

static func resource_group(raw:PackedByteArray,info:Dictionary,type_id:int)->Array:
	# Return ID + payload for each language. Directory order is preserved,
	# including the first/default group used by the Windows shell.
	var result:Array=[]
	for kind:Dictionary in directory_rows(raw,info,0):
		if kind.named or int(kind.id)!=type_id or not kind.directory:continue
		for named:Dictionary in directory_rows(raw,info,int(kind.target)):
			if not named.directory:continue
			for lang:Dictionary in directory_rows(raw,info,int(named.target)):
				if lang.directory:continue
				var payload:=resource_payload(raw,info,int(lang.target))
				if not payload.is_empty():result.append({"id":named.id,"data":payload})
		break
	return result

static func verify_pe(raw:PackedByteArray,ico:PackedByteArray)->bool:
	var expected:=expected_images(ico)
	if expected.is_empty():return false
	var info:=pe_sections(raw)
	if info.is_empty():return false
	var groups:=resource_group(raw,info,14) # RT_GROUP_ICON
	var icons:=resource_group(raw,info,3) # RT_ICON
	if groups.is_empty() or icons.is_empty():return false
	var group:PackedByteArray=groups[0].data
	if not valid_span(group,0,6) or group.decode_u16(0)!=0 or group.decode_u16(2)!=1:return false
	var count:=group.decode_u16(4)
	if count<1 or count>64 or not valid_span(group,6,count*14):return false
	var found:Dictionary={}
	for i in range(count):
		var off:=6+i*14
		var w:=256 if group[off]==0 else int(group[off])
		var h:=256 if group[off+1]==0 else int(group[off+1])
		var id:=group.decode_u16(off+12)
		if w!=h or not expected.has(w):continue
		for icon:Dictionary in icons:
			if int(icon.id)!=id:continue
			var img:=icon_image(icon.data,w,h)
			if same_pixels(img,expected[w]):found[w]=true;break
	return found.size()==REQUIRED.size()
