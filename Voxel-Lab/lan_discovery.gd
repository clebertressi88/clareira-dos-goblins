extends Node
const STORE=preload("res://lan_store.gd")
# Apenas anúncios UDP locais. O jogo ENet continua ligado ao IP privado escolhido.
signal hosts_changed(hosts: Array)
const GAME_PORT := 24863
const PORT := 24864
const PROTOCOL := 42
const MAX_PLAYERS := 8
const MARKER := "clareira-voxel-lan"
const TTL_MS := 4000
const MAX_HOSTS := 32
var receiver: PacketPeerUDP
var sender: PacketPeerUDP
var hosts: Dictionary={}
var advertising := false
var advert_address := ""
var dest_address := "255.255.255.255"
var advert_timer := 0.0
var advert_pvp := false
var advert_ready := false
var advert_players := 1
var advert_capacity := MAX_PLAYERS
var advert_terrain_generation:=1
var advert_host_name:=""

static func private_address(address: String) -> bool:
	var pieces:=address.split(".")
	if pieces.size()!=4: return false
	for piece in pieces:
		if not piece.is_valid_int() or int(piece)<0 or int(piece)>255: return false
	var a:=int(pieces[0])
	var b:=int(pieces[1])
	return a==10 or a==127 or (a==192 and b==168) or (a==172 and b>=16 and b<=31)

func start_listening() -> bool:
	stop_listening()
	receiver=PacketPeerUDP.new()
	if receiver.bind(PORT,"0.0.0.0")!=OK:
		receiver.close()
		receiver=null
		return false
	return true

func stop_listening() -> void:
	if receiver!=null: receiver.close(); receiver=null
	if not hosts.is_empty(): hosts.clear(); hosts_changed.emit([])

func start_advertising(address: String,pvp: bool,target: String="255.255.255.255",terrain_generation: int=1,host_name:String="") -> bool:
	stop_advertising()
	if not private_address(address) or terrain_generation not in [1,2,3,4,5,6,7,8,9,10,11,12]: return false
	advert_terrain_generation=terrain_generation
	advert_host_name=STORE.clean_name(host_name)
	sender=PacketPeerUDP.new()
	if sender.bind(0,address)!=OK:
		sender.close(); sender=null
		return false
	sender.set_broadcast_enabled(true)
	if sender.set_dest_address(target,PORT)!=OK:
		sender.close(); sender=null
		return false
	advert_address=address
	dest_address=target
	advert_pvp=pvp
	advertising=true
	advert_timer=0.0
	return true

func stop_advertising() -> void:
	advertising=false
	advert_ready=false
	if sender!=null: sender.close(); sender=null

func set_available(available: bool,players: int=1,capacity: int=MAX_PLAYERS) -> void:
	var valid:=capacity==MAX_PLAYERS and players>=1 and players<capacity
	if available and valid and (not advert_ready or advert_players!=players): advert_timer=0.0
	advert_players=clampi(players,1,MAX_PLAYERS)
	advert_capacity=MAX_PLAYERS
	advert_ready=available and valid

func set_pvp(enabled:bool)->void:
	if advert_pvp==enabled:return
	advert_pvp=enabled
	advert_timer=0.0
	broadcast_now()

func broadcast_now() -> void:
	if sender==null or not advertising or not advert_ready: return
	var data: Dictionary={"app":MARKER,"protocol":PROTOCOL,"port":GAME_PORT,"address":advert_address,"pvp":advert_pvp,"players":advert_players,"capacity":advert_capacity,"terrain_generation":advert_terrain_generation,"host_name":advert_host_name}
	sender.put_packet(JSON.stringify(data).to_utf8_buffer())

func ingest(packet: PackedByteArray,source: String,time_ms: int) -> bool:
	if packet.size()>512 or not private_address(source): return false
	var parser:=JSON.new()
	if parser.parse(packet.get_string_from_utf8())!=OK: return false
	var info: Variant=parser.data
	if not info is Dictionary or info.get("app")!=MARKER or info.get("protocol")!=PROTOCOL or info.get("port")!=GAME_PORT or info.get("address")!=source or not info.get("pvp") is bool: return false
	var terrain: Variant=info.get("terrain_generation",1)
	if not (terrain is int or terrain is float) or not is_finite(float(terrain)) or int(terrain) not in [1,2,3,4,5,6,7,8,9,10,11,12] or float(terrain)!=float(int(terrain)): return false
	var count: Variant=info.get("players")
	if (not count is int and not count is float) or not is_finite(float(count)) or floorf(float(count))!=float(count) or int(count)<1 or int(count)>=MAX_PLAYERS or info.get("capacity")!=MAX_PLAYERS: return false
	if not hosts.has(source) and hosts.size()>=MAX_HOSTS: return false
	var raw_name:Variant=info.get("host_name","")
	if not raw_name is String:return false
	var host_name:=STORE.clean_name(raw_name)
	var changed: bool=not hosts.has(source) or bool(hosts[source]["pvp"])!=bool(info["pvp"]) or int(hosts[source]["players"])!=int(count) or int(hosts[source].get("terrain_generation",1))!=int(terrain) or str(hosts[source].get("host_name",""))!=host_name
	hosts[source]={"address":source,"pvp":info["pvp"],"players":int(count),"capacity":MAX_PLAYERS,"terrain_generation":int(terrain),"host_name":host_name,"seen":time_ms}
	return changed

func list_hosts() -> Array:
	var addresses: Array=hosts.keys()
	addresses.sort()
	var result: Array=[]
	for address: String in addresses:
		result.append({"address":address,"pvp":hosts[address]["pvp"],"players":hosts[address]["players"],"capacity":hosts[address]["capacity"],"terrain_generation":int(hosts[address].get("terrain_generation",1)),"host_name":str(hosts[address].get("host_name",""))})
	return result

func _process(dt: float) -> void:
	if advertising and advert_ready:
		advert_timer-=dt
		if advert_timer<=0.0:
			advert_timer=1.0
			broadcast_now()
	if receiver==null: return
	var now:=Time.get_ticks_msec()
	var changed:=false
	for i in range(mini(receiver.get_available_packet_count(),32)):
		var packet:=receiver.get_packet()
		changed=ingest(packet,receiver.get_packet_ip(),now) or changed
	for address: String in hosts.keys():
		if now-int(hosts[address]["seen"])>TTL_MS:
			hosts.erase(address)
			changed=true
	if changed: hosts_changed.emit(list_hosts())

func _exit_tree() -> void:
	stop_listening()
	stop_advertising()
