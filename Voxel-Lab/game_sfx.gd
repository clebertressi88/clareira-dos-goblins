extends Node
# Entirely original procedural sound effects. No music, recordings, external
# assets, network traffic, or per-entity audio nodes. PCM buffers are cached.
const RATE:=16000
const LOCAL_VOICES:=2
const WORLD_VOICES:=4
const SETTINGS_PATH:="user://reino_sfx.cfg"
const DEFAULT_LEVEL:=.65
# duration seconds, cooldown ms, gain linear, audible radius (0 = local).
const EVENTS:={
	"pain":[.31,180,.68,0],
	"wolf":[.78,3600,.66,12],
	"goblin":[.67,4300,.66,13],
	"stone":[.21,65,.60,13],
	"sand":[.25,65,.50,11],
	"grass":[.20,65,.48,11],
	"dirt":[.22,65,.52,11],
	"wood":[.28,65,.60,13],
	"leaves":[.19,65,.42,10],
	"glass":[.28,65,.50,12],
	"water_scoop":[.32,100,.55,12],
	"water_pour":[.45,100,.55,12],
	"chew":[.16,100,.49,0],
	"bird":[.31,7000,.17,15],
	"wind":[.75,8500,.12,15],
	"stream":[.60,6500,.17,12]
}
const ALTERNATE_EVENTS:=["wolf","goblin","chew"]
static var streams:Dictionary={}
static var alternates:Dictionary={}
var use_alternate:Dictionary={}
var local_players:Array[AudioStreamPlayer]=[]
var world_players:Array[AudioStreamPlayer3D]=[]
var recent:Dictionary={}
var played_counts:Dictionary={}
var level:=DEFAULT_LEVEL
var random:=RandomNumberGenerator.new()

static func read_level(path:String=SETTINGS_PATH)->float:
	var file:=ConfigFile.new()
	if file.load(path)!=OK:return DEFAULT_LEVEL
	var value:Variant=file.get_value("audio","effects",DEFAULT_LEVEL)
	if not (value is int or value is float) or not is_finite(float(value)):return DEFAULT_LEVEL
	return clampf(float(value),0.0,1.0)

func set_level(value:float,persist:bool=true,path:String=SETTINGS_PATH)->bool:
	if not is_finite(value):return false
	var next:=clampf(value,0.0,1.0)
	if persist:
		var file:=ConfigFile.new();file.set_value("audio","effects",next)
		if file.save(path)!=OK:return false
	level=next
	for voice:Node in local_players+world_players:
		if level<=0.0:voice.stop()
		else:voice.volume_db=linear_to_db(maxf(.001,float(voice.get_meta("gain",.5))*level))
	return true

func _ready()->void:
	level=read_level()
	random.randomize()
	for i in range(LOCAL_VOICES):
		var p:=AudioStreamPlayer.new();p.name="LocalSFX"+str(i);add_child(p);local_players.append(p)
	for i in range(WORLD_VOICES):
		var p:=AudioStreamPlayer3D.new()
		p.name="NearbySFX"+str(i);p.unit_size=3.0;p.max_distance=15.0
		p.attenuation_model=AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		p.max_db=-3.0;p.doppler_tracking=AudioStreamPlayer3D.DOPPLER_TRACKING_DISABLED
		add_child(p);world_players.append(p)
	warmup()

func _exit_tree()->void:
	# A world switch must not retain playing spatial voices or stale streams.
	# Only the bounded static PCM cache lives across scenes.
	for voice:Node in local_players+world_players:
		if is_instance_valid(voice):
			voice.stop()
			voice.stream=null

static func warmup()->void:
	if streams.size()==EVENTS.size() and alternates.size()==ALTERNATE_EVENTS.size():return
	for event:String in EVENTS:
		if not streams.has(event):streams[event]=synthesize(event)
	for event:String in ALTERNATE_EVENTS:
		if not alternates.has(event):alternates[event]=synthesize(event,1)

# The same effect is generated deterministically once, then pitched slightly
# at playback. Short shaped noise bursts / resonances are SFX, not loops.
static func synthesize(event:String,variant:int=0)->AudioStreamWAV:
	var config:Array=EVENTS[event]
	var duration:=float(config[0])
	var n:=roundi(RATE*duration)
	var raw:=PackedByteArray();raw.resize(n*2)
	var rng:=RandomNumberGenerator.new();rng.seed=hash("reino-original-sfx-v1:"+event+(":alt" if variant else ""))
	var slow:=0.0;var medium:=0.0;var phase:=0.0
	for i in range(n):
		var t:=float(i)/RATE
		var u:=float(i)/maxi(1,n-1)
		var noise:=rng.randf_range(-1.0,1.0)
		slow+=(noise-slow)*.085
		medium+=(noise-medium)*.26
		var hiss:=noise-medium
		var mid:=medium-slow
		var value:=0.0
		match event:
			"pain":
				phase+=TAU*(155.0-65.0*u+5.0*sin(t*82.0))/RATE
				var voice:=sin(phase)*.40+sin(phase*2.0)*.16+sin(phase*5.0)*.11+sin(phase*9.0)*.045
				value=(voice+mid*.48+slow*.18)*exp(-u*2.8)*(1.0+.12*sin(t*81.0))
			"wolf":
				phase+=TAU*(48.0+5.0*variant+13.0*sin(t*9.0+float(variant)*.8)+4.0*slow)/RATE
				var rough:=sin(phase)*.24+sin(phase*2.0)*.12+sin(phase*5.0)*.08+sin(phase*11.0)*.05
				var pulse:=.55+.45*absf(sin(phase*.54+float(variant)*.65))
				value=(rough+slow*.78+mid*.62+hiss*.10)*pulse*sin(PI*u)
			"goblin":
				var split:=.46 if variant==0 else .42
				var second:=u>split
				var v:=fposmod(u,split)/split
				phase+=TAU*((142.0 if second else 98.0)+7.0*variant-43.0*v+8.0*sin(t*22.0))/RATE
				var throat:=sin(phase)*.22+sin(phase*3.0)*.14+sin(phase*6.0)*.14+sin(phase*10.0)*.07
				value=(throat+slow*.65+mid*.65+hiss*.12)*sin(PI*v)*(1.0-.35*u)*(1.0+.12*sin(t*57.0))
			"stone":
				value=((hiss*.53+mid*.38+sin(t*TAU*910.0)*.17+sin(t*TAU*1750.0)*.11)*exp(-t*33.0)+mid*.22*exp(-absf(t-.045)*95.0))
			"sand":
				var grit:=.62+.38*absf(sin(t*99.0+12.0*slow))
				value=(hiss*.28+mid*.49+slow*.21)*grit*sin(PI*u)*exp(-u*1.2)
			"grass":
				value=(hiss*.45+mid*.34+slow*.12)*(.5+.5*absf(sin(t*118.0)))*exp(-u*2.7)
			"dirt":
				value=(slow*.81+mid*.31+sin(t*TAU*105.0)*.23)*exp(-t*22.0)+hiss*.18*exp(-t*38.0)
			"wood":
				value=(hiss*.38+mid*.31+sin(t*TAU*325.0)*.21+sin(t*TAU*116.0)*.20)*exp(-t*21.0)+mid*.30*exp(-absf(t-.07)*100.0)
			"leaves":
				value=(hiss*.43+mid*.44)*(.45+.55*absf(sin(t*151.0+10.0*slow)))*sin(PI*u)
			"glass":
				value=(hiss*.35+sin(t*TAU*2140.0)*.17+sin(t*TAU*3360.0)*.14+sin(t*TAU*4580.0)*.10)*exp(-t*19.0)
				value+=hiss*.14*exp(-absf(t-.055)*130.0)
			"water_scoop","water_pour","stream":
				var scoop:=event=="water_scoop"
				var stream:=event=="stream"
				var ripple:=.55+.45*sin(t*(75.0 if scoop else 45.0)+18.0*slow)
				phase+=TAU*(270.0+220.0*absf(sin(t*24.0))+80.0*slow)/RATE
				var bubbles:=sin(phase)*.10+sin(phase*1.67)*.045
				var shape:=sin(PI*u) if scoop or stream else exp(-u*1.7)
				value=(mid*.40+slow*.56+hiss*.16+bubbles)*ripple*shape
				if not scoop and not stream:value+=mid*.27*exp(-absf(t-.14)*27.0)
			"chew":
				var crunch:=exp(-t*(39.0+float(variant)*8.0))+.42*exp(-absf(t-(.065 if variant==0 else .047))*75.0)
				value=(mid*.58+hiss*.32+slow*.24)*crunch+slow*.19*sin(PI*u)
			"bird":
				var v:=fposmod(u,.5)*2.0
				phase+=TAU*(2200.0+950.0*sin(PI*v))/RATE
				value=(sin(phase)*.26+sin(phase*2.0)*.04+mid*.1)*sin(PI*v)*sin(PI*u)
			"wind":
				value=(slow*.7+mid*.12)*sin(PI*u)*(.65+.35*sin(t*9.0))
		# Soft peak limiting and fades keep transients audible without clicks.
		var fade:=minf(1.0,minf(t/.004,(duration-t)/.014))
		var sample:=roundi(clampf(tanh(value*1.25)*maxf(0.0,fade),-.82,.82)*32767.0)
		raw.encode_s16(i*2,sample)
	var clip:=AudioStreamWAV.new()
	clip.format=AudioStreamWAV.FORMAT_16_BITS;clip.mix_rate=RATE
	clip.stereo=false;clip.loop_mode=AudioStreamWAV.LOOP_DISABLED;clip.data=raw
	return clip

func play(event:String,source:Variant=null,listener:Vector3=Vector3.ZERO)->bool:
	if level<=0.0 or not EVENTS.has(event):return false
	var config:Array=EVENTS[event]
	var spatial:=source is Vector3
	if spatial:
		var pos:Vector3=source
		if not pos.is_finite() or not listener.is_finite():return false
		var radius:=float(config[3])
		if radius<=0.0:radius=12.0
		if pos.distance_squared_to(listener)>radius*radius:return false
	var now:=Time.get_ticks_msec()
	if now-int(recent.get(event,-100000))<int(config[1]):return false
	var pool:Array=world_players if spatial else local_players
	var voice:Node=null
	for candidate:Node in pool:
		if not candidate.playing:
			voice=candidate;break
	# Real local pain has priority over a chewing sound, never a new node.
	if voice==null and event=="pain" and not spatial:
		voice=pool[0];voice.stop()
	if voice==null:return false
	warmup()
	var alternate:=bool(use_alternate.get(event,false)) and alternates.has(event)
	voice.stream=alternates[event] if alternate else streams[event]
	voice.set_meta("variant",1 if alternate else 0)
	if alternates.has(event):use_alternate[event]=not alternate
	voice.pitch_scale=random.randf_range(.93,1.07)
	voice.set_meta("gain",float(config[2]))
	voice.volume_db=linear_to_db(maxf(.001,level*float(config[2])))
	if spatial:
		voice.global_position=source
		voice.max_distance=maxf(1.0,float(config[3]) if float(config[3])>0.0 else 12.0)
	voice.play()
	# Nearby animal calls remain spaced and do not repeat at an exact rhythm.
	var jitter:=random.randi_range(250,1400) if event in ["wolf","goblin"] else 0
	recent[event]=now+jitter
	played_counts[event]=int(played_counts.get(event,0))+1
	return true

static func break_event(kind:int)->String:
	# Stable block IDs include the new typed timbers/foliage produced by the
	# independent species registry. No need to load the future registry here.
	if kind in [3,4,40,41,31]:return "stone"
	if kind==46:return "sand"
	if kind==1:return "grass"
	if kind in [2,75]:return "dirt"
	if kind in [6,86,90]:return "leaves"
	if kind==47:return "glass"
	if kind in [5,10,15,24,25,26,27,28,29,30,32,33,34,35,37,38,48,49,57,77,78,79,80,81,82,84,85,88,89,92,93,94,95,96,97,98,99]:return "wood"
	return "dirt"
