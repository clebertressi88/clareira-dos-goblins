extends Node

# Experimental two-player LAN session. No UPnP, relay, or offline save writes.
const PORT := 24863
const BLOCKS := [1,2,3,5,6]
const MAX_EDITS := 20000
var game
var ready_for_play := false
var pvp := false
var hosting := false
var status := "LAN: desconectado"
var avatars: Dictionary = {}
var positions: Dictionary = {}
var rotations: Dictionary = {}
var inventories: Dictionary = {}
var last_actions: Dictionary = {}
var last_hits: Dictionary = {}
var pose_timer := 0.0

static func private_address(address: String) -> bool:
	var pieces := address.split(".")
	if pieces.size()!=4: return false
	for part in pieces:
		if not part.is_valid_int() or int(part)<0 or int(part)>255: return false
	var a:=int(pieces[0])
	var b:=int(pieces[1])
	return a==10 or a==127 or (a==192 and b==168) or (a==172 and b>=16 and b<=31)

static func local_addresses() -> PackedStringArray:
	var result:=PackedStringArray()
	for address in IP.get_local_addresses():
		if private_address(address) and not address.begins_with("127."): result.append(address)
	return result

func start(world: Node, host: bool, address: String, allow_pvp: bool=false) -> bool:
	game=world
	hosting=host
	pvp=allow_pvp if host else false
	if not private_address(address):
		status="LAN: endereço IPv4 privado inválido."
		return false
	if host and address not in IP.get_local_addresses() and address!="127.0.0.1":
		status="LAN: endereço não pertence a este computador."
		return false
	multiplayer.peer_connected.connect(_peer_joined)
	multiplayer.peer_disconnected.connect(_peer_left)
	multiplayer.connected_to_server.connect(_connected)
	multiplayer.connection_failed.connect(_failed)
	multiplayer.server_disconnected.connect(_failed)
	var peer:=ENetMultiplayerPeer.new()
	var error: Error
	if host:
		peer.set_bind_ip(address)
		error=peer.create_server(PORT,1)
	else:
		error=peer.create_client(address,PORT)
	if error!=OK:
		status="LAN: falha de conexão (%s)" % error_string(error)
		return false
	multiplayer.multiplayer_peer=peer
	if host:
		inventories[1]={}
		positions[1]=game.player.position
		rotations[1]=game.player.rotation.y
		ready_for_play=true
		status="LAN: hospedando %s:%d | PvP %s | aguardando Davi" % [address,PORT,"ligado" if pvp else "desligado"]
	else:
		status="LAN: conectando a %s:%d" % [address,PORT]
	return true

func _connected() -> void:
	status="LAN: conectado; sincronizando terreno."

func _failed() -> void:
	ready_for_play=false
	status="LAN: conexão encerrada. Use /lan sair para voltar ao solo."
	for avatar in avatars.values():
		if is_instance_valid(avatar): avatar.queue_free()
	avatars.clear()

func _peer_joined(id: int) -> void:
	if not multiplayer.is_server(): return
	inventories[id]={}
	last_actions.erase(id)
	last_hits.erase(id)
	var batch: Array=[]
	for cell: Vector3i in game.changes:
		batch.append([cell,int(game.changes[cell])])
		if batch.size()>=256:
			_snapshot.rpc_id(id,batch)
			batch=[]
	if not batch.is_empty(): _snapshot.rpc_id(id,batch)
	_snapshot_end.rpc_id(id,pvp)
	status="LAN: dois jogadores | PvP %s" % ("ligado" if pvp else "desligado")

func _peer_left(id: int) -> void:
	inventories.erase(id)
	positions.erase(id)
	rotations.erase(id)
	last_actions.erase(id)
	last_hits.erase(id)
	_remove_avatar(id)
	if hosting: status="LAN: aguardando outro jogador."

func _remove_avatar(id: int) -> void:
	if avatars.has(id):
		var avatar: Node=avatars[id]
		if is_instance_valid(avatar): avatar.queue_free()
		avatars.erase(id)

@rpc("authority","call_remote","reliable")
func _snapshot(batch: Array) -> void:
	for row in batch:
		if row is Array and row.size()==2 and row[0] is Vector3i:
			var cell: Vector3i=row[0]
			game.ensure_dynamic_tree(game.sector_at(cell))
			game.changes[cell]=int(row[1])

@rpc("authority","call_remote","reliable")
func _snapshot_end(enabled: bool) -> void:
	pvp=enabled
	# Apply existing edits before the first visible interaction.
	game.recompute_water({},true)
	for key: Vector2i in game.chunks.keys(): game.build_sector(key)
	ready_for_play=true
	status="LAN: conectado | PvP %s" % ("ligado" if pvp else "desligado")

func _process(dt: float) -> void:
	if not ready_for_play or not is_instance_valid(game) or not is_instance_valid(game.player): return
	pose_timer+=dt
	if pose_timer<.10: return
	pose_timer=0.0
	var pos: Vector3=game.player.position
	var yaw: float=game.player.rotation.y
	if multiplayer.is_server():
		positions[1]=pos
		rotations[1]=yaw
		var snapshot: Array=[]
		for id: int in positions:
			snapshot.append([id,positions[id],rotations.get(id,0.0)])
			if id!=1: _update_avatar(id,positions[id],float(rotations.get(id,0.0)))
		if multiplayer.get_peers().size()>0: _render_poses.rpc(snapshot)
	else:
		_submit_pose.rpc_id(1,pos,yaw)

func pose_valid(pos: Vector3, yaw: float) -> bool:
	return pos.is_finite() and is_finite(yaw) and absf(pos.x)<100000.0 and absf(pos.z)<100000.0 and pos.y>-40.0 and pos.y<80.0

@rpc("any_peer","call_remote","unreliable_ordered")
func _submit_pose(pos: Vector3, yaw: float) -> void:
	if not multiplayer.is_server() or not pose_valid(pos,yaw): return
	var id:=multiplayer.get_remote_sender_id()
	if not inventories.has(id): return
	positions[id]=pos
	rotations[id]=yaw

@rpc("authority","call_remote","unreliable_ordered")
func _render_poses(snapshot: Array) -> void:
	var active: Dictionary={}
	for row in snapshot:
		if not row is Array or row.size()!=3: continue
		var id:=int(row[0])
		if id==multiplayer.get_unique_id(): continue
		if row[1] is Vector3:
			active[id]=true
			_update_avatar(id,row[1],float(row[2]))
	for id: int in avatars.keys():
		if not active.has(id): _remove_avatar(id)

func _update_avatar(id: int,pos: Vector3,yaw: float) -> void:
	var avatar: StaticBody3D
	if not avatars.has(id):
		avatar=StaticBody3D.new()
		avatar.collision_layer=2
		avatar.collision_mask=0
		avatar.set_meta("lan_peer",id)
		var shape:=CapsuleShape3D.new()
		shape.radius=.29
		shape.height=1.65
		var collider:=CollisionShape3D.new()
		collider.shape=shape
		collider.position.y=.825
		avatar.add_child(collider)
		var body_mesh:=CapsuleMesh.new()
		body_mesh.radius=.29
		body_mesh.height=1.65
		var mesh:=MeshInstance3D.new()
		mesh.mesh=body_mesh
		mesh.position.y=.825
		var material:=StandardMaterial3D.new()
		material.albedo_color=Color("#d28a37") if id==1 else Color("#497cc6")
		mesh.material_override=material
		avatar.add_child(mesh)
		var tag:=Label3D.new()
		tag.text="Anfitrião" if id==1 else "Jogador"
		tag.position.y=1.95
		tag.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		tag.font_size=32
		avatar.add_child(tag)
		add_child(avatar)
		avatars[id]=avatar
	else:
		avatar=avatars[id]
	avatar.global_position=pos
	avatar.rotation.y=yaw

func request_block(placing: bool,cell: Vector3i,kind: int) -> void:
	if not ready_for_play: return
	if hosting: _apply_request(1,placing,cell,kind)
	else: _block_request.rpc_id(1,placing,cell,kind)

@rpc("any_peer","call_remote","reliable")
func _block_request(placing: bool,cell: Vector3i,kind: int) -> void:
	if multiplayer.is_server():
		_apply_request(multiplayer.get_remote_sender_id(),placing,cell,kind)

func _apply_request(id: int,placing: bool,cell: Vector3i,kind: int) -> void:
	if not inventories.has(id) or not positions.has(id): return
	var pos: Vector3=positions[id]
	if (Vector3(cell)+Vector3.ONE*.5).distance_to(pos+Vector3.UP*.8)>6.0: return
	if absi(cell.x)>=100000 or absi(cell.z)>=100000 or cell.y<=-12 or cell.y>24: return
	if not game.changes.has(cell) and game.changes.size()>=MAX_EDITS: return
	var now:=Time.get_ticks_msec()
	if now-int(last_actions.get(id,-1000))<80: return
	last_actions[id]=now
	game.ensure_dynamic_tree(game.sector_at(cell))
	var old: int=game.block_at(cell)
	var inventory: Dictionary=inventories[id]
	var next:=0
	var stock_kind:=old
	var delta:=1
	if placing:
		if kind not in BLOCKS or old!=0 or int(inventory.get(kind,0))<=0: return
		var bounds:=AABB(Vector3(cell),Vector3.ONE)
		for peer_pos: Vector3 in positions.values():
			if bounds.intersects(AABB(peer_pos+Vector3(-.29,.02,-.29),Vector3(.58,1.61,.58))): return
		next=kind
		stock_kind=kind
		delta=-1
	elif old not in BLOCKS: return
	inventory[stock_kind]=int(inventory.get(stock_kind,0))+delta
	inventories[id]=inventory
	_apply_block(cell,next,id,stock_kind,delta)
	if multiplayer.get_peers().size()>0: _commit_block.rpc(cell,next,id,stock_kind,delta)

@rpc("authority","call_remote","reliable")
func _commit_block(cell: Vector3i,kind: int,id: int,stock_kind: int,delta: int) -> void:
	_apply_block(cell,kind,id,stock_kind,delta)

func _apply_block(cell: Vector3i,kind: int,id: int,stock_kind: int,delta: int) -> void:
	game.ensure_dynamic_tree(game.sector_at(cell))
	game.changes[cell]=kind
	game.rebuild_around(cell)
	if id==multiplayer.get_unique_id():
		game.change_stock(stock_kind,delta)
		game.hit_text="LAN: colocou bloco." if delta<0 else "LAN: coletou "+game.item_name(stock_kind)
		game.hud_update()

func request_attack(target: int) -> void:
	if not ready_for_play or not pvp: return
	if hosting: _apply_attack(1,target)
	else: _attack_request.rpc_id(1,target)

@rpc("any_peer","call_remote","reliable")
func _attack_request(target: int) -> void:
	if multiplayer.is_server(): _apply_attack(multiplayer.get_remote_sender_id(),target)

func _apply_attack(attacker: int,target: int) -> void:
	if not pvp or attacker==target or not positions.has(attacker) or not positions.has(target): return
	var start: Vector3=positions[attacker]+Vector3.UP
	var end: Vector3=positions[target]+Vector3.UP
	if start.distance_to(end)>3.0: return
	for i in range(1,10):
		var point:=start.lerp(end,float(i)/10.0)
		var cell:=Vector3i(floori(point.x),floori(point.y),floori(point.z))
		if game.solid_at(cell)!=0: return
	var now:=Time.get_ticks_msec()
	if now-int(last_hits.get(attacker,-1000))<450: return
	last_hits[attacker]=now
	if target==1: game.apply_damage(20,"Golpe de jogador")
	else: _take_hit.rpc_id(target)

@rpc("authority","call_remote","reliable")
func _take_hit() -> void:
	game.apply_damage(20,"Golpe de jogador")

