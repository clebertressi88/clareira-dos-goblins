extends SceneTree
const VERIFY=preload("res://verify_windows_icon.gd")
var errors:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->void:
	if ok:print("REINO ICON OK: "+label)
	else:errors+=1;printerr("REINO ICON FAIL: "+label)

# Synthetic PE only for verifying the resource parser against a known set
# of image bytes. CI separately checks the actual exported Windows file.
func mock_pe(ico:PackedByteArray,wrong:bool=false,omit_last:bool=false)->PackedByteArray:
	var frames:=VERIFY.ico_entries(ico)
	if omit_last:frames.pop_back()
	var n:=frames.size()
	var data:=PackedByteArray();data.resize(512)
	data.encode_u16(14,2)
	for i in range(2):
		data.encode_u32(16+i*8,3 if i==0 else 14)
		data.encode_u32(20+i*8,0x80000000|(32 if i==0 else 96))
	data.encode_u16(32+14,n);data.encode_u16(96+14,1)
	data.encode_u32(112,1);data.encode_u32(116,0x80000000|264)
	data.encode_u16(264+14,1)
	data.encode_u32(280,1033);data.encode_u32(284,384)
	var group:=PackedByteArray();group.resize(6+n*14)
	group.encode_u16(2,1);group.encode_u16(4,n)
	for i in range(n):
		var frame:Dictionary=frames[i]
		var id:=500+i;var lang:=120+i*24;var entry:=288+i*16
		data.encode_u32(48+i*8,id);data.encode_u32(52+i*8,0x80000000|lang)
		data.encode_u16(lang+14,1);data.encode_u32(lang+16,1033);data.encode_u32(lang+20,entry)
		var payload:PackedByteArray=frame.data
		if wrong and i==0:
			var bad:=Image.create_empty(int(frame.w),int(frame.h),false,Image.FORMAT_RGBA8)
			bad.fill(Color("#ff00ff"));payload=bad.save_png_to_buffer()
		var position:=data.size()
		data.append_array(payload)
		while data.size()%4!=0:data.append(0)
		data.encode_u32(entry,0x1000+position);data.encode_u32(entry+4,payload.size())
		var header:PackedByteArray=frame.header
		for j in range(12):group[6+i*14+j]=header[j]
		group.encode_u32(6+i*14+8,payload.size())
		group.encode_u16(6+i*14+12,id)
	var gp:=data.size();data.append_array(group)
	data.encode_u32(384,0x1000+gp);data.encode_u32(388,group.size())
	var raw:=PackedByteArray();raw.resize(512)
	raw.encode_u16(0,0x5a4d);raw.encode_u32(0x3c,0x80);raw.encode_u32(0x80,0x4550)
	raw.encode_u16(0x86,1);raw.encode_u16(0x94,240);raw.encode_u16(0x98,0x20b)
	raw.encode_u32(0x98+112+16,0x1000);raw.encode_u32(0x98+112+20,data.size())
	var section:=0x98+240
	raw.encode_u32(section+12,0x1000);raw.encode_u32(section+16,data.size());raw.encode_u32(section+20,512)
	raw.append_array(data)
	return raw

func run()->void:
	var raw:=FileAccess.get_file_as_bytes(VERIFY.ICO_PATH)
	var expected:=VERIFY.expected_images(raw)
	check(expected.size()==6,"six native ICO sizes 16/32/48/64/128/256")
	for size:int in VERIFY.REQUIRED:
		if not expected.has(size):continue
		var img:Image=expected[size]
		var darkest:=1.0;var lightest:=0.0;var opaque:=0
		for x in range(size):
			for y in range(size):
				var pixel:=img.get_pixel(x,y)
				if pixel.a<.9:continue
				opaque+=1;darkest=minf(darkest,pixel.get_luminance());lightest=maxf(lightest,pixel.get_luminance())
		check(img.get_pixel(0,0).a<.05 and opaque>size*size*.6 and lightest-darkest>.40,"transparent corners and strong luminance contrast "+str(size))
	var png:Image=Image.load_from_file("res://branding/reino-goblin.png")
	check(png!=null and png.get_size()==Vector2i(512,512) and FileAccess.file_exists("res://branding/reino-goblin.svg"),"master SVG and 512px app PNG")
	check(str(ProjectSettings.get_setting("application/config/icon"))=="res://branding/reino-goblin.png" and str(ProjectSettings.get_setting("application/config/windows_native_icon"))==VERIFY.ICO_PATH,"native window and application branding configured")
	var cfg:=ConfigFile.new();var loaded:=cfg.load("res://export_presets.cfg")
	check(loaded==OK and bool(cfg.get_value("preset.0.options","application/modify_resources",false)) and str(cfg.get_value("preset.0.options","application/icon",""))==VERIFY.ICO_PATH and str(cfg.get_value("preset.0","export_path",""))=="../voxel-dist/Clareira-Voxel-Lab.exe","Windows resource modification enabled, updater filename preserved")
	check(VERIFY.verify_pe(mock_pe(raw),raw),"PE parser verifies six actual matching image resources")
	check(not VERIFY.verify_pe(mock_pe(raw,true),raw),"reject same-size unrelated icon")
	check(not VERIFY.verify_pe(mock_pe(raw,false,true),raw),"reject missing native size")
	check(not VERIFY.verify_pe(PackedByteArray([77,90]),raw),"reject malformed file")
	print("REINO ICON TEST ERRORS ",errors);quit(1 if errors else 0)
