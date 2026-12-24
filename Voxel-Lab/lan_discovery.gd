extends Node
# Apenas anúncios UDP locais. O jogo ENet continua ligado ao IP privado escolhido.
signal hosts_changed(hosts: Array)
const GAME_PORT := 24863
const PORT := 24864
const PROTOCOL := 2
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

func start_advertising(address: String,pvp: bool,target: String="255.255.255.255") -> bool:
	stop_advertising()
	if not private_address(address): return false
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

func set_available(available: bool) -> void:
	if available and not advert_ready: advert_timer=0.0
	advert_ready=available

func broadcast_now() -> void:
	if sender==null or not advertising or not advert_ready: return
	var data: Dictionary={"app":MARKER,"protocol":PROTOCOL,"port":GAME_PORT,"address":advert_address,"pvp":advert_pvp}
	sender.put_packet(JSON.stringify(data).to_utf8_buffer())

func ingest(packet: PackedByteArray,source: String,time_ms: int) -> bool:
	if packet.size()>512 or not private_address(source): return false
	var info: Variant=JSON.parse_string(packet.get_string_from_utf8())
	if not info is Dictionary or info.get("app")!=MARKER or info.get("protocol")!=PROTOCOL or info.get("port")!=GAME_PORT or info.get("address")!=source or not info.get("pvp") is bool: return false
	if not hosts.has(source) and hosts.size()>=MAX_HOSTS: return false
	var changed: bool=not hosts.has(source) or bool(hosts[source]["pvp"])!=bool(info["pvp"])
	hosts[source]={"address":source,"pvp":info["pvp"],"seen":time_ms}
	return changed

func list_hosts() -> Array:
	var addresses: Array=hosts.keys()
	addresses.sort()
	var result: Array=[]
	for address: String in addresses:
		result.append({"address":address,"pvp":hosts[address]["pvp"]})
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
