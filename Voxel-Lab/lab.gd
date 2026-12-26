extends Node3D
const GAME_SFX=preload("res://game_sfx.gd")
var game_sfx:Node
var sfx_volume_choice:OptionButton
var sfx_nearby_tick:=0.0
var sfx_ambient_tick:=0.0
# Finite prototype; each 16x16 sector is one mesh and one collision body.
# Procedural layers and edits are data, never a Node per block.
const WALK_SPEED := 5.7
const RUN_SPEED := 7.5
const AIR_SPEED := 3.3
const SIZE := 16
const ATLAS_WIDTH := 736
const BED_PELT_TILE := 15
const MIN_X := -100000
const MAX_X := 100000
const MIN_Z := -100000
const MAX_Z := 100000
const STREAM_RADIUS := 3 # permanent collision and simulation radius
const GRAPHICS_PREFS=preload("res://graphics_preferences.gd")
const MIN_Y := -12
const MAX_Y := 24
const AIR := 0
const GRASS := 1
const GRASS_TUFT_RULES=preload("res://grass_tufts.gd")
var removed_grass_tufts:Dictionary={}
var grass_tuft_material:=StandardMaterial3D.new()
const DIRT := 2
const STONE := 3
const BEDROCK := 4
const WOOD := 5
const LEAVES := 6
const WATER := 7
const INFERNO_MOBS=preload("res://inferno_mobs.gd")
const LAVA:=INFERNO_MOBS.LAVA
var lava_meshes:Dictionary={}
var lava_surfaces:Dictionary={}
var lava_lights:Array[OmniLight3D]=[]
var lava_light_tick:=0.0
var lava_material:=ShaderMaterial.new()
var lava_elapsed:=0.0
var goblin_lava_elapsed:=0.0
const ITEM_APPLE := 8
const ITEM_SAPLING := 9
const PLANKS := 10
const WOOD_IPE:=84
const PLANKS_IPE:=85
const LEAVES_IPE:=86
const ITEM_SAPLING_IPE:=87
const WOOD_PINE:=88
const PLANKS_PINE:=89
const LEAVES_PINE:=90
const ITEM_SAPLING_PINE:=91
var species_sapling_meshes:Dictionary={}
const ITEM_STICK := 11
const ITEM_BUCKET := 12
const ITEM_WATER_BUCKET := 13
const ITEM_CLUB := 14
const WORKBENCH := 15
const ITEM_WOOD_SWORD := 16
const ITEM_SEED := 44
const ITEM_CARROT := 45
const ITEM_WHEAT_SEED := 58
const ITEM_WHEAT := 59
const ITEM_POTATO_SEED := 60
const ITEM_POTATO := 61
const ITEM_BREAD := 62
const ITEM_IRON_BUCKET := 63
const ITEM_IRON_WATER_BUCKET := 64
const HAY_BLOCK := 65
const ITEM_RABBIT_HIDE := 66
const WOLF=preload("res://wolf_clothing.gd")
const EQUIP=preload("res://armor_equipment.gd")
const ITEM_WOLF_HIDE:=67
const FARMLAND:=75
const ITEM_WOOD_HOE:=76
const FARMLAND_HEIGHT:=.875
const WOLF_ARMOR_ITEMS:=[68,69,70,71]
const BUCKET_ITEMS := [ITEM_BUCKET,ITEM_WATER_BUCKET,ITEM_IRON_BUCKET,ITEM_IRON_WATER_BUCKET]
const CROP_SEEDS := [ITEM_SEED,ITEM_WHEAT_SEED,ITEM_POTATO_SEED]
const NEW_FARM_ITEMS := [ITEM_WHEAT_SEED,ITEM_WHEAT,ITEM_POTATO_SEED,ITEM_POTATO,ITEM_BREAD,ITEM_WOOD_BOWL,ITEM_VEGETABLE_STEW]
const CROP_FOOD := {ITEM_SEED:ITEM_CARROT,ITEM_WHEAT_SEED:ITEM_WHEAT,ITEM_POTATO_SEED:ITEM_POTATO}
const EDIBLE_CROPS := [ITEM_CARROT,ITEM_POTATO,ITEM_BREAD,ITEM_VEGETABLE_STEW]
const SAND := 46
const GLASS := 47
const WOOD_SLAB := 48
const WOOD_ROOF := 49
const WOOD_SIGN := 57
var sign_texts:Dictionary={}
var sign_nodes:Dictionary={}
var sign_timer:=0.0
var sign_dialog:ConfirmationDialog
var sign_entry:LineEdit
var editing_sign:=Vector3i(0,-999,0)
var glass_material:=StandardMaterial3D.new()
var seed_count := 0
var carrot_count := 0
var farm_stock: Dictionary={}
var rabbit_hide_count:=0
var wolf_hide_count:=0
var wolf_hide_mesh:ArrayMesh
var rabbit_hide_mesh:ArrayMesh
var crop_growth: Dictionary={}
var crop_kinds: Dictionary={}
var crop_variant_meshes: Dictionary={}
var wheat_stage_meshes: Array[ArrayMesh]=[]
var carrot_stage_meshes: Array[ArrayMesh]=[]
var potato_stage_meshes: Array[ArrayMesh]=[]
var farm_drop_meshes: Dictionary={}
var crop_nodes: Dictionary={}
var crop_tick := 0.0
var crop_mesh: ArrayMesh
var crop_material:=StandardMaterial3D.new()
var seed_drop_mesh: ArrayMesh
var seed_drop_material:=StandardMaterial3D.new()
var carrot_drop_mesh: ArrayMesh
var carrot_drop_material:=StandardMaterial3D.new()
const COAL_ORE := 40
const IRON_ORE := 41
const ITEM_IRON_INGOT := 43
var iron_ingot_count := 0
var iron_ingot_mesh: ArrayMesh
var iron_ingot_material:=StandardMaterial3D.new()
var coal_ore_count := 0
var iron_ore_count := 0
const ITEM_WOOD_PICK := 17
const ITEM_STONE_PICK := 18
const ITEM_IRON_PICK := 72
const ITEM_WOOD_BOWL := 73
const ITEM_VEGETABLE_STEW := 74
const ITEM_WOOD_AXE := 19
const ITEM_STONE_AXE := 20
const ITEM_WOOD_SHOVEL := 21
const ITEM_STONE_SHOVEL := 22
const ITEM_STONE_SWORD := 23
const ITEM_HELMET := 50
const ITEM_CHESTPLATE := 51
const ITEM_LEGGINGS := 52
const ITEM_BOOTS := 53
const ITEM_SHIELD := 54
const ITEM_BOW := 55
const ITEM_ARROW := 56
const ARMOR_ITEMS := [ITEM_HELMET,ITEM_CHESTPLATE,ITEM_LEGGINGS,ITEM_BOOTS]
const ALL_ARMOR_ITEMS:=ARMOR_ITEMS+WOLF_ARMOR_ITEMS
const GEAR_ITEMS := [ITEM_HELMET,ITEM_CHESTPLATE,ITEM_LEGGINGS,ITEM_BOOTS,ITEM_SHIELD,ITEM_BOW]+WOLF_ARMOR_ITEMS
var worn_armor: Dictionary={}
var armor_buttons: Array[Button]=[]
var arrow_count:=0
var bow_cooldown:=0.0
var bow_projectiles: Array[Dictionary]=[]
var lan_bow_visuals:Dictionary={}
var arrow_drop_mesh: ArrayMesh
var shot_mesh:=BoxMesh.new()
var shot_material:=StandardMaterial3D.new()
const DOOR := 24
const DOOR_OPEN := 25
const WOOD_FENCE := 26
const WOOD_GATE := 27
const WOOD_GATE_OPEN := 28
const WOOD_LADDER := 29
const CHEST := 30
const FURNACE := 31
const TORCH := 32
const TORCH_RULES=preload("res://lan_store.gd")
const TORCH_RAY_LAYER:=8
const DOOR_TOP := 33
const DOOR_TOP_OPEN := 34
const RABBIT_RUG:=TORCH_RULES.RABBIT_RUG
const WINDOW_DOOR:=TORCH_RULES.WINDOW_DOOR
const WINDOW_DOOR_OPEN:=TORCH_RULES.WINDOW_DOOR_OPEN
const WINDOW_DOOR_TOP:=TORCH_RULES.WINDOW_DOOR_TOP
const WINDOW_DOOR_TOP_OPEN:=TORCH_RULES.WINDOW_DOOR_TOP_OPEN
const DOOR_ITEMS:=TORCH_RULES.DOOR_ITEMS
const DOOR_PARTS:=TORCH_RULES.DOOR_PARTS
const WOOD_STAIRS := 35
const BED := 37
const BED_HEAD := 38
# The old IDs remain valid and now render as the ordinary hay bed.
const BED_LEATHER := TORCH_RULES.BED_LEATHER
const BED_LEATHER_HEAD := TORCH_RULES.BED_LEATHER_HEAD
const BED_ITEMS := [BED,BED_LEATHER]
const BED_PARTS := [BED,BED_HEAD,BED_LEATHER,BED_LEATHER_HEAD]
const NO_BED_SPAWN := Vector3i(0,-999,0)
var bed_respawn := NO_BED_SPAWN
var lan_sleeping:=false
const SLEEP_POSE=preload("res://sleep_pose.gd")
# Presentation transforms are not the canonical aim/body, checkpoint or
# authoritative eye used for survival and reach.
var sleep_rest_camera:=Transform3D.IDENTITY
var sleep_camera_from:=Transform3D.IDENTITY
var sleep_camera_target:=Transform3D.IDENTITY
var sleep_camera_wake_from:=Transform3D.IDENTITY
var sleep_body_origin:=Vector3.ZERO
# Sleep presentation never overwrites canonical look_pitch or player pose.
var sleep_overlay:ColorRect
var sleep_count_label:Label
var sleep_count_state:=Vector2i(-1,-1)
var sleep_visual_blend:=0.0
var sleep_phase:=0 # 0 awake, 1 lie down, 2 hold, 3 fade, 4 black, 5 wake
var sleep_elapsed:=0.0
var sleep_alpha:=0.0
var sleep_wake_from:=Vector2.ZERO
var sleep_round_token:=0
var sleep_cancel_sent:=false
var sleep_dawn_committed:=false
const SLEEP_VIEW_PITCH:=SLEEP_POSE.VIEW_PITCH
const SLEEP_LIE_SECONDS:=SLEEP_POSE.LIE_SECONDS
const SLEEP_HOLD_SECONDS:=1.5
const SLEEP_FADE_SECONDS:=.85
const SLEEP_WAKE_SECONDS:=SLEEP_POSE.WAKE_SECONDS

const ITEM_CHARCOAL := 36
var charcoal_count:=0
const CHEST_LAYOUT=preload("res://chest_slots.gd")
const BAG_LAYOUT=preload("res://bag_slots.gd")
var backpack_slots:Array=[]
var chest_slot_layouts:Dictionary={}
var chest_contents: Dictionary={}
var furnace_states: Dictionary={}
# Materials are escrowed in three shared/local stacks, each capped at 64.
const FURNACE_QUEUE=preload("res://furnace_queue.gd")
const SUFFOCATION=preload("res://suffocation.gd")
const HUNGER_RULES=preload("res://hunger_rules.gd")
var furnace_input_slot: Button
var furnace_fuel_slot: Button
var furnace_output_slot: Button
var furnace_progress: ProgressBar
var furnace_available_buttons: Dictionary={}
var furnace_pending_cell:=Vector3i(0,-999,0)
var furnace_pending_serial:=0
var furnace_next_serial:=1
var furnace_pending_until:=0
var furnace_fire_nodes: Dictionary={}
var furnace_fire_timer:=0.0
var furnace_fire_mesh: QuadMesh
var furnace_fire_material: StandardMaterial3D
var storage_panel: PanelContainer
var storage_heading: Label
var storage_summary: Label
var storage_select: OptionButton
var storage_buttons: HBoxContainer
# Two item grids for the chest. Counts are always read from the inventory and
# the last authoritative chest snapshot; drag previews never hold actual stock.
var chest_grid_panel: HBoxContainer
var chest_slot_grid: GridContainer
var chest_inventory_buttons: Dictionary={}
var station_inventory_views:Dictionary={}
var station_inventory_page:=0
var chest_item_buttons: Array[Button]=[]
var chest_page_controls: HBoxContainer
var chest_page_label: Label
var chest_previous_page: Button
var chest_next_page: Button
var chest_page:=0
var furnace_buttons: HBoxContainer
var active_storage_cell:=Vector3i(0,-999,0)
var active_storage_kind:=AIR
var storage_refresh_timer:=0.0
var charcoal_mesh: ArrayMesh
var charcoal_material:=StandardMaterial3D.new()
const STRUCTURE_ITEMS := [DOOR,WINDOW_DOOR,RABBIT_RUG,WOOD_FENCE,WOOD_GATE,WOOD_LADDER,CHEST,FURNACE,TORCH,WOOD_STAIRS,BED,BED_LEATHER,SAND,GLASS,HAY_BLOCK,WOOD_SLAB,WOOD_ROOF,WOOD_SIGN]+SPECIES.EXTRA_DOORS
const STRUCTURE_BLOCKS := [DOOR,DOOR_OPEN,RABBIT_RUG,WINDOW_DOOR,WINDOW_DOOR_OPEN,WINDOW_DOOR_TOP,WINDOW_DOOR_TOP_OPEN,WOOD_FENCE,WOOD_GATE,WOOD_GATE_OPEN,WOOD_LADDER,CHEST,FURNACE,TORCH,DOOR_TOP,DOOR_TOP_OPEN,WOOD_STAIRS,BED,BED_HEAD,BED_LEATHER,BED_LEATHER_HEAD,WOOD_SLAB,WOOD_ROOF,WOOD_SIGN]+SPECIES.EXTRA_DOOR_PARTS
var structure_counts: Dictionary={}
var structure_orientation: Dictionary={}
var chest_lids: Dictionary={}
var open_chest_cells: Dictionary={}
var chest_lid_mesh: ArrayMesh
var chest_lid_shape: Shape3D
var chest_lid_tick:=0.0
var torch_cells: Dictionary={}
var torch_lights: Dictionary={}
var torch_timer:=0.0
var dropped_structure_meshes: Dictionary={}
const NEW_TOOLS := [ITEM_WOOD_PICK,ITEM_STONE_PICK,ITEM_IRON_PICK,ITEM_WOOD_AXE,ITEM_STONE_AXE,ITEM_WOOD_SHOVEL,ITEM_STONE_SHOVEL,ITEM_STONE_SWORD,ITEM_HELMET,ITEM_CHESTPLATE,ITEM_LEGGINGS,ITEM_BOOTS,ITEM_SHIELD,ITEM_BOW]+WOLF_ARMOR_ITEMS+[ITEM_WOOD_HOE]
var tool_durability: Dictionary={}
var dropped_tool_meshes: Dictionary={}
var dropped_tool_material:=StandardMaterial3D.new()
var mining_cell:=Vector3i(0,-999,0)
var mining_elapsed:=0.0
var mining_item:=0
var mining_network_tool:=0
var mining_network_token:=0
var mining_rebuild_ms:=-10000
var mining_gap_elapsed:=0.0
const MINING_RAY_GRACE_MS:=140
const MINING_SAME_TICKET_RETRIES:=3
var mining_kind:=0
# A hold is armed only by an initial block-mining click. Reuse it after a
# completed block; a new cell always starts a new independent timing ticket.
var mining_hold_active:=false
var mining_hold_item:=0
var mining_hold_slot:=0
var mining_finish_pending: Dictionary={}
const MINING_CONFIRM_TIMEOUT:=3.0
const MINING_RETRY_COOLDOWN:=.35
# One fresh timeout retry per aimed block; a second timeout suppresses that
# target until the aim changes or a new click. Never replay an old finish.
var mining_retry_cell:=Vector3i.ZERO
var mining_retry_kind:=0
var mining_retry_count:=0
var mining_retry_cooldown:=0.0
# Local-only cosmetic feedback. These nodes never own collision or inventory.
const CRACK_STAGES := 5
const FOOD_EAT_DURATION:=1.32
const FOOD_EAT_BEATS:=[.23,.67,1.11]
var food_eat_kind:=0
var food_eat_slot:=0
var food_eat_elapsed:=0.0
var food_eat_beats:=0
const MINING_VIEW_IDLE := Vector3(.43,-.56,-.78)
const VISIBLE_MINING_TOOLS := [ITEM_WOOD_HOE,ITEM_BUCKET,ITEM_WATER_BUCKET,ITEM_IRON_BUCKET,ITEM_IRON_WATER_BUCKET,ITEM_WOOD_PICK,ITEM_STONE_PICK,ITEM_IRON_PICK,ITEM_WOOD_AXE,ITEM_STONE_AXE,ITEM_WOOD_SHOVEL,ITEM_STONE_SHOVEL,ITEM_WOOD_SWORD,ITEM_STONE_SWORD,ITEM_CLUB]
var crack_meshes: Array[ArrayMesh]=[]
var crack_overlay: MeshInstance3D
var crack_stage: int=-1
var mining_view: Node3D
var mining_view_arm: MeshInstance3D
var mining_view_tool: MeshInstance3D
var mining_view_kind: int=-1
# Camera-local, visual-only pose. Collision clearance never feeds into the
# real player, camera, aim or mining/weapon transaction.
const VIEW_WALL_RETRACT_Y:=.22
const VIEW_WALL_MIN_VISIBLE:=.18
var mining_view_pose_position:=MINING_VIEW_IDLE
var mining_view_pose_rotation:=Vector3.ZERO
var mining_view_clearance:=1.0
var mining_view_local_bounds:=AABB()
var mining_view_wall_box:=BoxShape3D.new()
var mining_view_wall_query:=PhysicsShapeQueryParameters3D.new()
var mining_view_wall_ray:=PhysicsRayQueryParameters3D.new()
const VIEW_WALL_FULL_BLOCKS:=[GRASS,DIRT,STONE,BEDROCK,WOOD,LEAVES,PLANKS,WORKBENCH,COAL_ORE,IRON_ORE,SAND,GLASS,HAY_BLOCK]+SPECIES.EXTRA_FULL_BLOCKS
# Short-lived local break FX; pooled meshes share the existing block atlas.
const DEBRIS_POOL_GROUPS:=3
const DEBRIS_GROUP_CAPACITY:=18
const DEBRIS_BURST_COUNT:=9
var mining_debris_nodes: Array[MultiMeshInstance3D]=[]
var mining_debris_groups: Array[Dictionary]=[]
var mining_debris_serial:=0
var mining_debris_glass_mesh:=BoxMesh.new()
var workbench_count := 0
var sword_durability: Array[int]=[]
var dropped_sword_mesh: ArrayMesh
var dropped_sword_material:=StandardMaterial3D.new()
var craft_at_bench := false
var craft_cells: Array[int]=[]
# Craft stacks and held cursor are virtual reservations. Inventory remains
# untouched until a valid craft commits; closing simply clears reservations.
const CRAFT_STACK_LIMIT:=64
var craft_amounts: Array[int]=[]
var craft_amount_kinds: Array[int]=[]
var craft_cursor_kind:=AIR
var craft_cursor_count:=0
var craft_hotbar_reserved:Dictionary={}
var craft_bag_reserved:Dictionary={}
var craft_cursor_icon: Control
var craft_brush_seen: Dictionary={}
var craft_brush_order: Array[int]=[]
var craft_brush_original:=0
var craft_brush_start:=Vector2.ZERO
var craft_brush_dragged:=false
var craft_brush_return_source:=false
var craft_right_handled:=false
var craft_left_handled:=false
var craft_left_origin:=-1
var craft_hotbar_shortcut:=false
const CRAFT_INGREDIENTS := [WOOD,PLANKS,ITEM_STICK,STONE,LEAVES,ITEM_CHARCOAL,COAL_ORE,ITEM_IRON_INGOT,ITEM_WHEAT,HAY_BLOCK,ITEM_RABBIT_HIDE,ITEM_WOLF_HIDE,ITEM_CARROT,ITEM_POTATO,ITEM_WOOD_BOWL,GLASS]+SPECIES.EXTRA_MATERIALS
var craft_brush_kind:=AIR
var craft_shift_click:=false
var craft_icons: Array[Control]=[]
var craft_grid: GridContainer
var craft_result_icon: Control
var craft_result_button: Button
var craft_heading: Label
const CLUB_MAX_DURABILITY := 40
var club_durability: Array[int]=[]
var drop_club_durability: Dictionary={}
var dropped_club_mesh: ArrayMesh
var dropped_club_material:=StandardMaterial3D.new()
# Old save counters are compatibility aliases for the actual per-bucket wear.
var bucket_count: int:
	get: return tool_durability.get(ITEM_BUCKET,[]).size()
	set(value): resize_bucket_stock(ITEM_BUCKET,value)
var water_bucket_count: int:
	get: return tool_durability.get(ITEM_WATER_BUCKET,[]).size()
	set(value): resize_bucket_stock(ITEM_WATER_BUCKET,value)
var craft_bucket_button: Button
var custom_water_sources: Dictionary={}
var renewable_water_sources: Dictionary={}
var removed_water_sources: Dictionary={}
var custom_water_columns: Dictionary={}
var dropped_bucket_mesh: ArrayMesh
var dropped_full_bucket_mesh: ArrayMesh
var dropped_iron_bucket_mesh: ArrayMesh
var dropped_full_iron_bucket_mesh: ArrayMesh
var empty_bucket_mat:=StandardMaterial3D.new()
var full_bucket_mat:=StandardMaterial3D.new()
var plank_count := 0
var stick_count := 0
var craft_plank_button: Button
var craft_stick_button: Button
var dropped_stick_mesh := BoxMesh.new()
var dropped_stick_material := StandardMaterial3D.new()
const POND := Vector2i(-10,-7)
const FACE_DATA := [
	[Vector3i(0,0,1),Vector3.RIGHT,Vector3.UP],
	[Vector3i(0,0,-1),Vector3.LEFT,Vector3.UP],
	[Vector3i(1,0,0),Vector3.FORWARD,Vector3.UP],
	[Vector3i(-1,0,0),Vector3.BACK,Vector3.UP],
	[Vector3i(0,1,0),Vector3.RIGHT,Vector3.FORWARD],
	[Vector3i(0,-1,0),Vector3.RIGHT,Vector3.BACK]
]
const COLORS := [Color.TRANSPARENT,Color("#79984d"),Color("#94704c"),Color("#7f878b"),Color("#3f4447"),Color("#916337"),Color("#63864d"),Color("#428fbc")]
var changes: Dictionary = {}
var chunks: Dictionary = {}
var feature_blocks: Dictionary = {}
var tree_records: Dictionary = {}
const TREE_LOOT=preload("res://tree_loot.gd")
var sapling_tree_sites: Dictionary={} # Only touched natural trees and planted lives.
var falling_trees: Array[Dictionary]=[]
var leaf_tree_owner: Dictionary = {}
var trunk_tree_owner: Dictionary = {}
var suppressed_trees: Dictionary = {}
var dynamic_trees: Dictionary = {}
# Separate 1.3s cadence per tree; the flat queue is a compatibility view.
const LEAF_DECAY_INTERVAL:=1.3
const LEAF_DECAY_PER_FRAME:=3
const LEAF_DECAY_SCAN_LIMIT:=32
var decay_queue: Array[Vector3i] = []
var decay_marked: Dictionary = {}
var decay_timer := 0.0
var decay_groups:Dictionary={}
var decay_order:Array[Vector2i]=[]
var decay_cursor:=0
var decay_clock:=0.0
var grass_timer := 0.0
var health := 100
var hunger := 100.0
# Local host activity is known directly; guest activity is derived from poses.
var lan_hunger_activity:=HUNGER_RULES.IDLE
var regeneration_timer:=-HUNGER_RULES.DAMAGE_DELAY
# Cosmetic state follows the existing grounded Shift movement, never swimming.
var lan_crouching:=false
var lan_last_clear_position:=Vector3.INF
var lan_last_clear_ms:=0
var lan_blocked_placement:=Vector3i(0,-999,0)
var lan_blocked_candidates:Array[Vector3i]=[]
var oxygen := 100.0
var drown_timer := 0.0
var suffocation_timer:=0.0
var starving_timer := 0.0
var fall_tracking := false
var edge_anchor := false
var last_edge_safe := Vector3.ZERO
var edge_safe_valid := false
var fall_origin := 0.0
var hit_flash := 0.0
var grass_queue: Array[Vector3i] = []
var grass_marked: Dictionary = {}
var height_cache: Dictionary = {}
var stream_queue: Array[Vector2i] = []
var stream_center := Vector2i(999999,999999)
var stream_job: Dictionary = {}
var stream_slice_ms := 0.0
var view_distance_radius:int=GRAPHICS_PREFS.DEFAULT_RADIUS
var view_distance_choice:OptionButton
var water_overlay: ColorRect
var water_meshes: Dictionary = {}
var water_material := ShaderMaterial.new()
var flooded: Dictionary = {}
var flooded_by_sector: Dictionary = {}
var water_target: Dictionary = {}
var pending_fill: Array[Vector3i] = []
var draining: Dictionary = {}
var water_timer := 0.0
var void_overlay: ColorRect
var void_red := 0.0
const WATER_RANGE := 16
const FLOW_REACH := 6
var water_level: Dictionary = {}
var target_levels: Dictionary = {}
var material := StandardMaterial3D.new()
var player: CharacterBody3D
var camera: Camera3D
var local_camera_view: Node3D
const LOCAL_CAMERA_VIEW=preload("res://local_camera_view.gd")
var hud: Label
var stone_count := 0
var dirt_count := 0
var grass_count := 0
var wood_count := 0
var leaf_count := 0
var apple_count := 0
var sapling_count := 0
var hotbar_clear_click:=false
var slot_items: Array[int]=[AIR,AIR,AIR,AIR,AIR,AIR]
var slot_amounts: Array[int]=[0,0,0,0,0,0]
var hotbar_syncing:=false
var inventory_open := false
var inventory_panel: PanelContainer
var inventory_items: GridContainer
const INVENTORY_PAGE_SIZE:=20
var inventory_page:=0
var inventory_page_label: Label
var inventory_prev_page: Button
var inventory_next_page: Button
var inventory_slot: OptionButton
var inventory_search: LineEdit
var inventory_count_label: Label
var recipe_picker: OptionButton # Internal recipe index; image book is the visible UI.
var recipe_book_button: Button
var recipe_filter_button: Button
var recipe_only_available:=false
var recipe_preview_index:=0
var recipe_preview_pattern: Array[int]=[]
var recipe_book_panel: ScrollContainer
var recipe_book_grid: GridContainer
var recipe_unavailable_material: ShaderMaterial
var recipe_availability_queued:=false
var recipe_book_detail_index:=0
var recipe_book_shift_click:=false
var active_bench_cell:=Vector3i(0,-999,0)
var recipe_crafting_row: HBoxContainer
var recipe_feedback: Label
var recipe_patterns: Array=[]
var planted_origins: Dictionary = {}
var planted_species:Dictionary={} # origin → species index, oak omitted
var sapling_species:Dictionary={} # cell → species index, oak omitted
var planted_canopies:Dictionary={} # Dense-tree accepted canopy (including shared cells); legacy rows omit it.
var plantings: Dictionary = {}
var sapling_nodes: Dictionary = {}
var sprout_mesh: ArrayMesh
var sprout_material := StandardMaterial3D.new()
var drop_kinds: Dictionary = {}
var drop_pickup_delay: Dictionary = {}
var drop_lifetime: Dictionary = {}
var drop_amounts: Dictionary = {}
var drop_batches: Dictionary = {}
var dropped_block_mesh := BoxMesh.new()
var dropped_block_materials: Dictionary = {}
var last_place_tick := -1
var airborne_support_placed := false
var apple_drops: Dictionary = {}
var apple_nodes: Dictionary = {}
var next_apple_id := 1
var apple_mesh: ArrayMesh
var torch_drop_mesh: ArrayMesh
var bed_drop_mesh: ArrayMesh
var bed_leather_drop_mesh: ArrayMesh
var dropped_block_meshes: Dictionary={}
var apple_material := StandardMaterial3D.new()
var swimming := false
var look_pitch := 0.0
var mesh_ms := 0.0
const PERF_LOGGER=preload("res://performance_log.gd")
var performance_logger:=PERF_LOGGER.new()
var performance_button:Button
var hit_text := ""
var hud_timer := 0.0
const DAY_SECONDS := 1200.0
const NIGHT_SECONDS := 400.0
var day_clock := 0.0
var daylight_update_timer := 0.0
var cave_exposure_target:=1.0
var cave_exposure_current:=1.0
var cave_fog_target:=1.0
var cave_fog_current:=1.0
const CAVE_EXPOSURE_RATE:=1.8 # complete open-to-closed transition in ~0.56 seconds
var day_environment: Environment
var day_sun: DirectionalLight3D
var selected := GRASS
var target_text := "—"
var goblin: CharacterBody3D
var goblin_model: Node3D
var goblin_target := Vector3.ZERO
var goblin_clock := 0.0
var goblin_idle_phase := 0.0
const GOBLIN_SWING_TIME := .42
var goblin_attack_pending := false
var goblin_prey_id:=-1
const GOBLIN_PREY_RADIUS:=14.0
const GOBLIN_PLAYER_PRIORITY_RANGE:=20.0
var goblin_nav_clock := 0.0
var goblin_failed_steps: Dictionary = {}
var goblin_blocked_seconds := 0.0
var goblin_route_waiting := false
var goblin_jump_step := Vector3i.ZERO
var goblin_jump_attempts := 0
var goblin_exit_probe := Vector3.INF
var goblin_swim_probe := Vector3.INF
var goblin_swim_waypoint := Vector3.INF
var goblin_swim_refresh := 0.0
var mob_manager: Node3D
var pending_rabbit_rows:Array=[]
var lan_goblin_target_id:=1
var lan_goblin_target_pos:=Vector3.INF
var lan_goblin_from:=Vector3.ZERO
var lan_goblin_to:=Vector3.ZERO
var lan_goblin_yaw_from:=0.0
var lan_goblin_yaw_to:=0.0
var lan_goblin_pose_elapsed:=0.0
var lan_goblin_remote: Array=[]
var lan_mob_snapshot_age:=999.0
const CREATURES = preload("res://creatures.gd")
var goblin_health := 100
var goblin_hurt_timer := 0.0
var player_knockback_timer := 0.0
const LAN_PLAYER_BODY_LAYER:=16
const LAN_CONTACT_PUSH_MAX:=1.25
var lan_contact_target:=Vector3.ZERO
var lan_contact_velocity:=Vector3.ZERO
var lan_contact_ttl:=0.0
var player_knockback := Vector3.ZERO
var goblin_knockback := Vector3.ZERO
var goblin_palette: StandardMaterial3D
var goblin_attack_timer := 0.0
var goblin_player_hit_timer := 0.0
var goblin_attack_flash := 0.0
const GOBLIN_NIGHT_RESPAWN_SECONDS:=60.0
const GOBLIN_DAY_RESPAWN_SECONDS:=180.0
const GOBLIN_SPAWN_MIN_DISTANCE:=30.0
const GOBLIN_ACTIVITY_RADIUS:=44.0
const GOBLIN_SPAWN_TORCH_RADIUS:=8.0
const GOBLIN_SPAWN_BUILD_RADIUS:=6
const GOBLIN_SPAWN_FENCE_SCAN:=32
const GOBLIN_SPAWN_RETRY_SECONDS:=5.0
var goblin_respawn_timer := 0.0
var goblin_death_cooldown:=GOBLIN_NIGHT_RESPAWN_SECONDS
var goblin_waiting_spawn:=false
var goblin_spawn_retry:=0.0
var goblin_spawn_sequence:=0
var goblin_spawn_origin:=Vector3.INF
var goblin_chasing := false
const GOBLIN_FLOAT_DEPTH:=1.10 # capsule is 1.62 m; shoulders/head stay above a deep surface
const GOBLIN_MAX_SHORE_RISE:=1.20
var goblin_swimming := false
var goblin_entry_timer := 0.0
var goblin_exit_target := Vector3.INF
var goblin_exit_refresh := 0.0
var goblin_rethink := 0.0
var goblin_head: Node3D
var goblin_arms: Array[Node3D] = []
var goblin_legs: Array[Node3D] = []
var goblin_elbows: Array[Node3D] = []
var goblin_knees: Array[Node3D] = []
const GOBLIN_MODEL = preload("res://goblin.glb")
var hotbar: Control
const HOTBAR = preload("res://hotbar.gd")
var pause_panel: PanelContainer
var menu_subtitle:Label
var resume_menu_button:Button
var lan_rules_button:Button
var lan_rules_panel:PanelContainer
var lan_rules_pvp_button:Button
var lan_rules_players:VBoxContainer
var session_boot_args:=PackedStringArray()
var update_label: Label
var install_button: Button
var updater: Node
@export var startup_front_menu:=false
var front_menu_only:=false
var inferno_menu:PanelContainer
var inferno_entry_button:Button
var world_menu_inferno:=false
var lan_menu_inferno:=false
var world_menu_heading:Label
var world_menu_info:Label
var lan_menu_heading:Label
var scene_switch_pending:=false
var menu_open := false
var saved_player_position := Vector3.INF
var saved_player_yaw := 0.0
var saved_player_pitch := 0.0
var command_open := false
var command_history: Array[String]=[]
var history_index := 0
var history_draft := ""
var command_panel: PanelContainer
var command_entry: LineEdit
var command_hint: Label
const SAVE_PATH := "user://voxel_lab_save.json"
const SOLO_STORE = preload("res://solo_store.gd")
var solo_save_compatible := true
var solo_save_notice := ""
var unsaved_exit_button: Button
const BIOMES_SAVE_PATH := "user://voxel_lab_biomas_save.json"
const CAVERN_V2_SAVE_PATH := "user://voxel_lab_cavernas_v2_save.json"
const CAVERN_GENERATOR = preload("res://cavern_generator.gd")
# Terrain profile 0 means a LAN guest has not received the host descriptor.
var terrain_generation:=1
var terrain_seed:=0
const SEEDS=preload("res://world_seeds.gd")
const INFERNO=preload("res://inferno_generator.gd")
var inferno_columns:Dictionary={}
var inferno_spring_regions:Dictionary={}
var cavern_mask_cache: Dictionary={}
var cavern_tile_cache: Dictionary={}
const CAVERN_CACHE_LIMIT:=40000
const CAVERN_TILE_CACHE_LIMIT:=1024
var world_biomes := false
const BIOME_WATER = preload("res://biome_water.gd")
const RIVER_VALLEYS=preload("res://river_valleys.gd")
const DISTRIBUTED_WATER=preload("res://distributed_water.gd")
var distributed_water:RefCounted
var distributed_active:Dictionary={}
const SPECIES=preload("res://wood_species.gd")
const TREE_SHAPE=preload("res://tree_species_shape.gd")
const BIOME_V4=preload("res://biome_transition_prototype.gd")
const VILLAGE_GENERATOR=preload("res://village_generator.gd")
var village_region_cache:Dictionary={}
var village_sector_cache:Dictionary={}
var biome_water_beds:Dictionary={}
var biome_water_regions:Dictionary={}
var biome_water_levels:Dictionary={}
var biome_river_banks:Dictionary={}

func prepare_biome_water() -> void:
	inferno_columns.clear()
	inferno_spring_regions.clear()
	biome_water_beds.clear()
	biome_water_regions.clear()
	biome_water_levels.clear()
	biome_river_banks.clear()
	distributed_active.clear()
	distributed_water=DISTRIBUTED_WATER.new(variant_seed()) if terrain_generation in [9,10] else null
	if terrain_generation in [9,10]:return
	if terrain_generation not in [3,4,5,6,7,8]: return
	var geometry:=RIVER_VALLEYS.prepare(variant_seed()) if terrain_generation in [6,7,8] else BIOME_WATER.prepare(variant_seed())
	if terrain_generation in [6,7,8]:
		biome_water_levels=geometry["levels"]
		biome_river_banks=geometry["banks"]
	biome_water_beds=geometry["beds"]
	biome_water_regions=geometry["regions"]
var biome_save_compatible := true
var biome_cache: Dictionary={}
var dynamic_camps: Dictionary={}
var camp_centers: Dictionary={}
var mission_index := 0
const BIOME_MISSIONS := [{"title":"Lenha para o acampamento","need":WOOD,"amount":8,"reward":ITEM_APPLE,"reward_amount":4},{"title":"Reparos de pedra","need":STONE,"amount":12,"reward":TORCH,"reward_amount":4},{"title":"Alimento para a viagem","need":ITEM_CARROT,"amount":4,"reward":ITEM_SAPLING,"reward_amount":4}]
const UPDATER = preload("res://updater.gd")
const LAN_SESSION = preload("res://lan_session.gd")
const LAN_DISCOVERY = preload("res://lan_discovery.gd")
var lan_menu: PanelContainer
var lan_host_options: VBoxContainer
var lan_join_options: VBoxContainer
var lan_address_list: OptionButton
var lan_world_choice: OptionButton
var lan_seed_input:LineEdit
var lan_seed_row:HBoxContainer
var lan_new_world_title:LineEdit
var lan_rename_row:HBoxContainer
var lan_saved_world_title:LineEdit
var lan_world_rename:Button
var world_menu:PanelContainer
var world_seed_input:LineEdit
var world_new_title:LineEdit
var world_saved_title:LineEdit
var world_rename_button:Button
var active_lan_name_row:HBoxContainer
var active_lan_title_field:LineEdit
var active_lan_rename_button:Button
const WORLD_NAMES=preload("res://world_names.gd")
var world_list:OptionButton
var world_status:Label
var world_continue_button:Button
const MENU_STYLE=preload("res://game_menu_style.gd")
const BOOT_ARGS_META:="reino_world_boot_args"
const RETURN_SOLO_META:="reino_return_solo_args"
var lan_pvp_option: CheckBox
var lan_start_button: Button
var lan_host_list: OptionButton
var lan_join_button: Button
var lan_manual_ip: LineEdit
var lan_nickname: LineEdit
var player_name_entry: LineEdit
var player_name_status: Label
const PLAYER_NAME_PATH := "user://voxel_player_name.cfg"
var lan_manual_button: Button
var lan_menu_status: Label
var lan_discovery: Node
var lan_mode := false
var lan_exit_pending := false
var lan_disconnected:=false
var lan_disconnect_banner:Label
var lan: Node


func active_save_path() -> String:
	if terrain_generation in [5,6,7,8,9,10,11,12]:return SEEDS.path_for(terrain_seed,false,terrain_generation)
	if terrain_generation==2: return CAVERN_V2_SAVE_PATH
	return BIOMES_SAVE_PATH if world_biomes else SAVE_PATH

func variant_seed()->int:
	return terrain_seed if terrain_generation in [5,6,7,8,9,10,11,12] else 0

func accepts_world_category(value:int)->bool:
	return not (("--inferno-only" in session_boot_args and value not in [11,12]) or ("--normal-only" in session_boot_args and value in [11,12]))
func lan_prepare_generation(value: int,seed:int=0) -> bool:
	if not lan_mode or not accepts_world_category(value) or value not in [1,2,3,4,5,6,7,8,9,10,11,12] or (value in [5,6,7,8,9,10,11,12] and not SEEDS.valid(seed)): return false
	# A host has already selected and generated its explicit map before loading
	# edits. A guest starts at 0: never change a previously configured world.
	if terrain_generation==value: return value not in [5,6,7,8,9,10,11,12] or terrain_seed==seed
	if terrain_generation!=0 or not chunks.is_empty() or not changes.is_empty(): return false
	terrain_generation=value
	terrain_seed=seed if value in [5,6,7,8,9,10,11,12] else 0
	update_menu_subtitle()
	world_biomes=value in [3,4,5,6,7,8,9,10,11,12]
	prepare_biome_water()
	biome_cache.clear()
	village_region_cache.clear()
	village_sector_cache.clear()
	height_cache.clear()
	cavern_mask_cache.clear()
	cavern_tile_cache.clear()
	make_trees()
	recompute_water({},true)
	return true

func inferno_column(x:int,z:int)->Vector4i:
	var pos:=Vector2i(x,z)
	if not inferno_columns.has(pos):
		if inferno_columns.size()>=32768:inferno_columns.clear()
		inferno_columns[pos]=INFERNO.describe_column(x,z,variant_seed())
	return inferno_columns[pos]

func inferno_lava_cell(p:Vector3i)->bool:
	return terrain_generation in [11,12] and INFERNO.lava_at(p.y,inferno_column(p.x,p.z))

func biome_at(x: int,z: int) -> int:
	if terrain_generation in [11,12]:return inferno_column(x,z).z
	# The classic profile always follows the original height, ore and tree generation.
	if not world_biomes or (terrain_generation not in [4,5,6,7,8,9,10] and absi(x)<32 and absi(z)<32): return 0
	var pos:=Vector2i(x,z)
	if biome_cache.has(pos): return int(biome_cache[pos])
	if terrain_generation in [4,5,6,7,8,9,10]:
		var current:int=BIOME_V4.dominant(x,z,variant_seed())
		if biome_cache.size()>16000: biome_cache.clear()
		biome_cache[pos]=current
		return current
	var warmth:=sin(float(x)*.007)+cos(float(z)*.008)
	var moisture:=cos(float(x)*.012)+sin(float(z)*.009)
	var kind:=0
	if warmth<-.65: kind=4
	elif warmth>.75 and moisture<.15: kind=3
	elif moisture>.50: kind=1
	elif moisture<-.50: kind=2
	if biome_cache.size()>16000: biome_cache.clear()
	biome_cache[pos]=kind
	return kind

func biome_name(kind: int) -> String:
	if terrain_generation in [11,12]:return INFERNO.NAMES[clampi(kind,0,3)]
	if terrain_generation in [3,4,5,6,7,8,9,10]:
		return ["Planície","Floresta densa","Serra rochosa","Deserto","Campo gelado"][clampi(kind,0,4)]
	return ["Planície","Floresta","Serra","Campo seco","Campo gelado"][clampi(kind,0,4)]

func biome_tint(kind: int) -> Color:
	return [Color.WHITE,Color("#82b47b"),Color("#a4b1a0"),Color("#d4aa67"),Color("#adc5dc")][clampi(kind,0,4)]

func height_at(x: int,z: int) -> int:
	if terrain_generation in [11,12]:return inferno_column(x,z).x
	var p := Vector2i(x,z)
	if height_cache.has(p): return int(height_cache[p])
	var natural := 1+floori(sin(float(x)*.15)*1.8+cos(float(z)*.14)*1.8+sin(float(x+z)*.11)*.8)
	if terrain_generation in [4,5,6,7,8,9,10]:
		natural=BIOME_V4.smooth_height(x,z,variant_seed())
	elif world_biomes:
		match biome_at(x,z):
			1: natural+=roundi(sin(float(x+z)*.09)*1.4)
			2: natural+=3+roundi(sin(float(x)*.08)*2.5+cos(float(z)*.07)*2.5)
			3: natural=mini(natural,2)
			4: natural+=2+roundi(sin(float(x-z)*.075)*1.8)
	var d := Vector2(x-POND.x,z-POND.y).length()
	var result := natural
	if d<2.7: result=mini(natural,-3)
	elif d<4.8: result=mini(natural,-1)
	elif d<6.0: result=maxi(natural,0)
	if terrain_generation in [3,4,5,6,7,8,9,10] and biome_water_beds.has(p): result=mini(result,int(biome_water_beds[p]))
	if terrain_generation in [6,7,8] and biome_river_banks.has(p):result=mini(result,int(biome_river_banks[p]))
	if terrain_generation in [9,10]:
		var plan:Dictionary=distributed_water.geometry(DISTRIBUTED_WATER.key_for(p))
		result=mini(mini(result,int(plan["beds"].get(p,99))),int(plan["banks"].get(p,99)))
	if height_cache.size()>16000: height_cache.clear()
	height_cache[p]=result
	return result

const SPAWN_TREES: Array[Vector2i]=[Vector2i(-6,5),Vector2i(8,6),Vector2i(16,0),Vector2i(-20,8),Vector2i(8,-15),Vector2i(-17,-14),Vector2i(18,15),Vector2i(-21,21)]

# Profile 7: determine the natural tree site without using the loaded tree
# record, so the soil is identical before/after streaming, felling and save.
# Narrow grid prefilter avoids expensive biome/village work for other columns.
func natural_tree_site_v3(pos:Vector2i,top:int)->bool:
	if pos.x<MIN_X+2 or pos.x>=MAX_X-2 or pos.y<MIN_Z+2 or pos.y>=MAX_Z-2 or top<=MIN_Y or top+7>MAX_Y:return false
	var key:=sector_at(Vector3i(pos.x,top,pos.y))
	if key.x>=-2 and key.x<2 and key.y>=-2 and key.y<2:
		if pos not in SPAWN_TREES:return false
	else:
		if posmod(pos.x,SIZE) not in [3,12] or posmod(pos.y,SIZE) not in [3,12]:return false
		var roll:=posmod(hash(Vector3i(pos.x,terrain_seed,pos.y)),10000)/10000.0
		var density:=BIOME_V4.tree_density(pos.x,pos.y,variant_seed())
		if terrain_generation==10 and biome_at(pos.x,pos.y)==3:density=maxf(.035,density*.5)
		if roll>=density:return false
	if village_wet_at(pos) or BIOME_V4.surface_kind(pos.x,pos.y,top,variant_seed())==SAND:return false
	return not VILLAGE_GENERATOR.reserves_tree(village_plan(VILLAGE_GENERATOR.sector_region(key)),pos)

func add_tree(pos: Vector2i,planted_base: int=-999,clear_old_air: bool=false,authority_plant:bool=false) -> void:
	var planted := planted_base!=-999
	if tree_records.has(pos) or (not planted and (suppressed_trees.has(pos) or planted_origins.has(pos))): return
	var base := planted_base if planted else height_at(pos.x,pos.y)+1
	if not planted and terrain_generation in [11,12] and not INFERNO.tree_site(pos.x,pos.y,variant_seed(),inferno_column(pos.x,pos.y)):return
	if not planted and terrain_generation in [7,8,9,10] and not natural_tree_site_v3(pos,base-1):return
	if not planted:
		for p: Vector3i in changes:
			if int(changes[p])>AIR and absi(p.x-pos.x)<=3 and absi(p.z-pos.y)<=3 and p.y>=base-1 and p.y<=base+8:
				suppressed_trees[pos]=true
				return
	if not planted and terrain_generation==12:
		add_dry_inferno_tree(pos,base)
		return
	var species:int=int(planted_species.get(pos,0)) if planted else (TREE_SHAPE.natural_species(pos,biome_at(pos.x,pos.y),variant_seed()) if terrain_generation==10 else 0)
	var typed:=species>0 or (terrain_generation==10 and not planted)
	var conifer:=terrain_generation in [3,4,5,6,7,8,9] and not planted and biome_at(pos.x,pos.y)==4
	var tall := TREE_SHAPE.height(pos,species) if typed else (5+absi(hash(pos))%2 if conifer else 3+absi(hash(pos))%3)
	if not planted:
		# Natural streaming must never reclaim a later planted life.
		for y in range(base,base+tall):
			var p:=Vector3i(pos.x,y,pos.y)
			if (leaf_tree_owner.has(p) and planted_origins.has(leaf_tree_owner[p])) or (trunk_tree_owner.has(p) and planted_origins.has(trunk_tree_owner[p])):
				suppressed_trees[pos]=true
				return
	var trunks: Array[Vector3i] = []
	var leaves: Array[Vector3i] = []
	for y in range(base,base+tall):
		var p := Vector3i(pos.x,y,pos.y)
		feature_blocks[p]=SPECIES.WOODS[species]
		trunk_tree_owner[p]=pos
		leaf_tree_owner.erase(p)
		if clear_old_air and int(changes.get(p,-1))==AIR: changes.erase(p)
		trunks.append(p)
	for dy in range(-3 if conifer or species==2 else -1,2):
		for dz in range(-2,3):
			for dx in range(-2,3):
				var edge := absi(dx)+absi(dz)+absi(dy)
				if typed:
					if not TREE_SHAPE.canopy_has(pos,base,species,Vector3i(pos.x+dx,base+tall-1+dy,pos.y+dz)):continue
				elif conifer:
					# Four stacked tapered layers; silhouette is recognisable without color.
					var radius:=0 if dy==1 else 1 if dy>=-1 else 2
					if absi(dx)+absi(dz)>radius: continue
				elif edge>3: continue
				var p := Vector3i(pos.x+dx,base+tall-1+dy,pos.y+dz)
				if not typed and not conifer and edge==3 and absi(hash(p))%5==0: continue
				if (not authority_plant or p not in trunks) and ((authority_plant and planted) or not feature_blocks.has(p) or (planted and solid_at(p)==AIR)) and (planted or p.y>height_at(p.x,p.z)):
					feature_blocks[p]=SPECIES.LEAVES[species]
					leaf_tree_owner[p]=pos
					trunk_tree_owner.erase(p)
					if clear_old_air and int(changes.get(p,-1))==AIR: changes.erase(p)
					leaves.append(p)
	tree_records[pos]={"trunks":trunks,"leaves":leaves,"base":base,"species":species}
	if planted:
		var old:Dictionary=sapling_tree_sites.get(pos,{})
		if clear_old_air or old.is_empty() or int(old.get("base",-999))!=base or int(old.get("life",0))==0:
			var life:=mini(2000000000,int(old.get("life",0))+1)
			sapling_tree_sites[pos]={"base":base,"life":life,"sites":TREE_LOOT.select_sites(pos,base,life,leaves),"species":species}
	queue_tree_decay(pos)

# Profile 12: all natural Inferno wood is leafless; ordinary wood remains
# the harvested item and player-planted trees keep their established shape.
func add_dry_inferno_tree(origin:Vector2i,base:int)->void:
	var cells:Array[Vector3i]=INFERNO.dry_tree_cells(origin,base,variant_seed())
	if cells.is_empty():return
	for p:Vector3i in cells:
		if feature_blocks.has(p):return
	for p:Vector3i in cells:
		feature_blocks[p]=WOOD
		trunk_tree_owner[p]=origin
	tree_records[origin]={"trunks":cells,"leaves":[],"base":base,"species":0}

# A trunk outranks a generated leaf. Canopy cells shared by planted
# neighbours have one owner and one loot roll; earlier planted owner wins.
# A planted canopy outranks a natural leaf, so unloading a natural sector
# cannot remove a planted wall's shared foliage.
func add_dense_tree_record(pos:Vector2i,base:int,canopy:Array[Vector3i],fresh:bool)->void:
	var species:=int(planted_species.get(pos,0))
	var tall:=TREE_SHAPE.height(pos,species)
	var trunks:Array[Vector3i]=[]
	var leaves:Array[Vector3i]=[]
	for y in range(base,base+tall):
		var p:=Vector3i(pos.x,y,pos.y)
		feature_blocks[p]=SPECIES.WOODS[species]
		trunk_tree_owner[p]=pos
		leaf_tree_owner.erase(p)
		if fresh and int(changes.get(p,-1))==AIR:changes.erase(p)
		trunks.append(p)
	for p:Vector3i in canopy:
		if trunk_tree_owner.has(p):
			# On a snapshot the natural tree may have been generated before
			# replaying historical edits. The saved accepted shape proves the
			# cell was clear at growth; an existing planted trunk never loses.
			if fresh or planted_origins.has(trunk_tree_owner[p]):continue
			trunk_tree_owner.erase(p)
			feature_blocks.erase(p)
		var previous:Variant=leaf_tree_owner.get(p)
		if previous!=null and planted_origins.has(previous) and previous!=pos:continue
		if feature_blocks.has(p) and previous==null:continue
		feature_blocks[p]=SPECIES.LEAVES[species]
		leaf_tree_owner[p]=pos
		if fresh and previous==null and int(changes.get(p,-1))==AIR:changes.erase(p)
		leaves.append(p)
	tree_records[pos]={"trunks":trunks,"leaves":leaves,"base":base,"species":species}
	var old:Dictionary=sapling_tree_sites.get(pos,{})
	if fresh or old.is_empty() or int(old.get("base",-999))!=base or int(old.get("life",0))==0:
		var life:=mini(2000000000,int(old.get("life",0))+1)
		sapling_tree_sites[pos]={"base":base,"life":life,"sites":TREE_LOOT.select_sites(pos,base,life,leaves),"species":species}
	queue_tree_decay(pos)

func make_trees() -> void:
	for pos: Vector2i in SPAWN_TREES:
		add_tree(pos)
	for pos: Vector2i in planted_origins:
		if planted_canopies.has(pos):
			var base:=int(planted_origins[pos])
			lan_prepare_tree_space(Vector3i(pos.x,base,pos.y))
			add_dense_tree_record(pos,base,planted_canopies[pos],false)
		else:add_tree(pos,int(planted_origins[pos]))

func is_camp_sector(key: Vector2i) -> bool:
	if terrain_generation in [11,12]:return false
	if terrain_generation in [4,5,6,7,8,9,10]: return false # new world has microvillages, not scattered camps
	if not world_biomes or (absi(key.x)<3 and absi(key.y)<3) or absi(hash(key+Vector2i(413,719)))%13!=0: return false
	if terrain_generation==3:
		# Do not generate a campground on a lakebed/river or its bank.
		var center:=key*SIZE+Vector2i(8,8)
		for dz in range(-2,3):
			for dx in range(-2,3):
				if biome_water_regions.has(center+Vector2i(dx,dz)): return false
	return true

func ensure_dynamic_camp(key: Vector2i) -> void:
	if not is_camp_sector(key) or dynamic_camps.has(key): return
	var x:=key.x*SIZE+8
	var z:=key.y*SIZE+8
	var y:=MIN_Y
	for dx in range(-2,3):
		for dz in range(-2,3):
			y=maxi(y,height_at(x+dx,z+dz)+1)
	if y+4>MAX_Y: return
	var planned: Dictionary={}
	for dx in range(-2,3):
		for dz in range(-2,3):
			planned[Vector3i(x+dx,y,z+dz)]=PLANKS
			planned[Vector3i(x+dx,y+4,z+dz)]=PLANKS
	for dx: int in [-2,2]:
		for dz: int in [-2,2]:
			for support in range(height_at(x+dx,z+dz)+1,y+4):
				if support!=y: planned[Vector3i(x+dx,support,z+dz)]=WOOD
	for dx in range(-1,2):
		planned[Vector3i(x+dx,y+1,z+2)]=WOOD
		planned[Vector3i(x+dx,y+2,z+2)]=PLANKS
	var bench:=Vector3i(x,y+1,z)
	planned[bench]=WORKBENCH
	var cells: Array[Vector3i]=[]
	for p: Vector3i in planned:
		# Explicit edits are respected by solid_at. Never overwrite owned trees/plants.
		if trunk_tree_owner.has(p) or leaf_tree_owner.has(p) or plantings.has(p) or crop_growth.has(p): continue
		feature_blocks[p]=planned[p]
		cells.append(p)
	dynamic_camps[key]=cells
	if feature_blocks.get(bench)==WORKBENCH: camp_centers[key]=bench

# Profile4 village plans are pure base terrain, never edits/history. The
# region cache includes absent villages; sector lookups avoid per-voxel planning.
func village_wet_at(p:Vector2i) -> bool:
	return biome_water_regions.has(p) or (terrain_generation in [9,10] and distributed_water.region_level(p)>-999) or Vector2(p-POND).length()<7.0

func village_plan(region:Vector2i) -> Dictionary:
	if terrain_generation not in [4,5,6,7,8,9,10]: return {}
	if not village_region_cache.has(region):
		if village_region_cache.size()>=32:
			village_region_cache.clear()
			village_sector_cache.clear()
		village_region_cache[region]=VILLAGE_GENERATOR.plan_region(region,height_at,village_wet_at,biome_at,func(x:int,z:int):return BIOME_V4.stable_climate(x,z,variant_seed()),variant_seed(),terrain_generation in [8,9,10])
	return village_region_cache[region]

func village_sector_blocks(key:Vector2i) -> Dictionary:
	if not village_sector_cache.has(key):
		if village_sector_cache.size()>=256: village_sector_cache.clear()
		var plan:=village_plan(VILLAGE_GENERATOR.sector_region(key))
		village_sector_cache[key]=VILLAGE_GENERATOR.sector_blocks(plan,key)
	return village_sector_cache[key]

# Generated roof turns are immutable terrain data, not written into the
# player's edit/orientation dictionary or saved as network metadata.
func village_roof_turn(p:Vector3i)->int:
	if terrain_generation in [8,9,10] and not changes.has(p):
		return int(village_plan(VILLAGE_GENERATOR.sector_region(sector_at(p))).get("roof_turns",{}).get(p,0))
	return int(structure_orientation.get(p,0))

func village_kind_at(p:Vector3i,top:int) -> int:
	if terrain_generation not in [4,5,6,7,8,9,10] or p.y<top or p.y>top+10: return AIR
	# This lookup is independent of which adjacent chunk was streamed first;
	# generated blocks are never placed into `changes` or saved as edits.
	return int(village_sector_blocks(sector_at(p)).get(p,AIR))

func ensure_dynamic_tree(key: Vector2i) -> void:
	if terrain_generation in [11,12]:
		if dynamic_trees.has(key):return
		var positions:Array[Vector2i]=[]
		for dx:int in [3,12]:
			for dz:int in [3,12]:
				var origin:=key*SIZE+Vector2i(dx,dz)
				if INFERNO.tree_site(origin.x,origin.y,variant_seed(),inferno_column(origin.x,origin.y)):
					positions.append(origin)
		dynamic_trees[key]=positions
		for origin:Vector2i in positions:
			if not planted_origins.has(origin):add_tree(origin)
		return
	if key.x>=-2 and key.x<2 and key.y>=-2 and key.y<2: return
	if dynamic_trees.has(key): return
	var h := absi(hash(key))
	if world_biomes:
		var region:=biome_at(key.x*SIZE+8,key.y*SIZE+8)
		var positions: Array[Vector2i]=[]
		if terrain_generation in [4,5,6,7,8,9,10]:
			var plan:=village_plan(VILLAGE_GENERATOR.sector_region(key))
			for dz in [3,12]:
				for dx in [3,12]:
					var origin:=Vector2i(key.x*SIZE+dx,key.y*SIZE+dz)
					var roll:=posmod(hash(Vector3i(origin.x,terrain_seed if terrain_generation in [5,6,7,8,9,10] else BIOME_V4.SEED,origin.y)),10000)/10000.0
					if terrain_generation in [7,8,9,10]:
						if natural_tree_site_v3(origin,height_at(origin.x,origin.y)):positions.append(origin)
					elif roll<BIOME_V4.tree_density(origin.x,origin.y,variant_seed()) and not village_wet_at(origin) and not VILLAGE_GENERATOR.reserves_tree(plan,origin): positions.append(origin)
			dynamic_trees[key]=positions
			for tree_pos:Vector2i in positions:
				if not planted_origins.has(tree_pos): add_tree(tree_pos)
			return
		if is_camp_sector(key):
			dynamic_trees[key]=positions
			ensure_dynamic_camp(key)
			return
		if terrain_generation==3:
			# Fixed interior offsets keep every tree inside the generating sector.
			# Forest/planície/deserto differ in tree density even in monochrome.
			if region==1:
				for dz in [3,12]:
					for dx in [3,12]:
						var origin:=Vector2i(key.x*SIZE+dx,key.y*SIZE+dz)
						if biome_at(origin.x,origin.y)==1 and not biome_water_regions.has(origin): positions.append(origin)
			elif region==4 or (region==0 and h%2==0) or (region==2 and h%5==0):
				var origin:=Vector2i(key.x*SIZE+4+h%8,key.y*SIZE+4+floori(float(h)/8.0)%8)
				if biome_at(origin.x,origin.y)!=3 and not biome_water_regions.has(origin): positions.append(origin)
		elif region==1:
			positions=[Vector2i(key.x*SIZE+3,key.y*SIZE+3),Vector2i(key.x*SIZE+12,key.y*SIZE+12)]
		elif region==0 or region==4 or (region>=2 and h%3==0):
			positions=[Vector2i(key.x*SIZE+4+h%8,key.y*SIZE+4+floori(float(h)/8.0)%8)]
		dynamic_trees[key]=positions
		for tree_pos: Vector2i in positions:
			if not planted_origins.has(tree_pos): add_tree(tree_pos)
		return
	var pos := Vector2i(key.x*SIZE+4+h%8,key.y*SIZE+4+floori(float(h)/8.0)%8)
	if planted_origins.has(pos): return
	dynamic_trees[key]=pos
	add_tree(pos)

func tree_has_live_trunk(pos: Vector2i) -> bool:
	if not tree_records.has(pos): return false
	var record: Dictionary=tree_records[pos]
	for p: Vector3i in record["trunks"]:
		if trunk_tree_owner.get(p)==pos and not changes.has(p) and block_at(p) in SPECIES.WOODS: return true
	return false

func remove_tree_record(pos: Vector2i) -> void:
	var record: Dictionary=tree_records.get(pos,{})
	for p: Vector3i in record.get("trunks",[]):
		if trunk_tree_owner.get(p)==pos:
			trunk_tree_owner.erase(p)
			feature_blocks.erase(p)
	for p: Vector3i in record.get("leaves",[]):
		if leaf_tree_owner.get(p)==pos:
			leaf_tree_owner.erase(p)
			feature_blocks.erase(p)
	tree_records.erase(pos)

func _queue_decay_cell(origin:Vector2i,p:Vector3i)->void:
	if changes.has(p) or decay_marked.has(p):return
	if not decay_groups.has(origin):
		decay_groups[origin]={"cells":[],"due":decay_clock+LEAF_DECAY_INTERVAL}
		decay_order.append(origin)
	decay_groups[origin]["cells"].append(p)
	decay_marked[p]=true
	decay_queue.append(p)

func queue_tree_decay(pos: Vector2i) -> void:
	if not tree_records.has(pos) or tree_has_live_trunk(pos): return
	var record: Dictionary=tree_records[pos]
	for p: Vector3i in record["leaves"]:
		if leaf_tree_owner.get(p)==pos:_queue_decay_cell(pos,p)

# LAN edits are authoritative. If a canopy overlaps a living neighbour, its
# natural leaves belong to the combined canopy until that neighbour is cut too.
func tree_canopy_contains(origin:Vector2i,p:Vector3i)->bool:
	if terrain_generation==12 and not planted_origins.has(origin):return false
	if planted_canopies.has(origin):return p in planted_canopies[origin]
	if not tree_records.has(origin):return false
	var trunks:Array=tree_records[origin]["trunks"]
	if trunks.is_empty():return false
	var top:Vector3i=trunks.back()
	var horizontal:=absi(p.x-origin.x)+absi(p.z-origin.y)
	var dy:=p.y-top.y
	var species:=int(tree_records[origin].get("species",0))
	if species>0 or (terrain_generation==10 and not planted_origins.has(origin)):return TREE_SHAPE.canopy_has(origin,int(tree_records[origin]["base"]),species,p)
	var conifer:=terrain_generation in [3,4,5,6,7,8,9] and not planted_origins.has(origin) and biome_at(origin.x,origin.y)==4
	if conifer:
		var radius:=0 if dy==1 else (1 if dy>=-1 else 2)
		return dy>=-3 and dy<=1 and horizontal<=radius
	var edge:=horizontal+absi(dy)
	return absi(dy)<=1 and edge<=3 and not (edge==3 and absi(hash(p))%5==0)

func lan_leaf_supported(p: Vector3i,except:Vector2i=Vector2i(2147483647,2147483647)) -> bool:
	for x in range(p.x-2,p.x+3):
		for z in range(p.z-2,p.z+3):
			var origin:=Vector2i(x,z)
			if origin!=except and tree_canopy_contains(origin,p) and tree_has_live_trunk(origin):return true
	return false

func lan_queue_tree_decay_after_edit(cell: Vector3i) -> void:
	if not trunk_tree_owner.has(cell): return
	var origin: Vector2i=trunk_tree_owner[cell]
	if tree_has_live_trunk(origin): return
	queue_tree_decay(origin)
	# Shared leaves may have been generated by another, now dead tree.
	# Revisit this canopy when its last supporting trunk is cut.
	var trunks: Array=tree_records.get(origin,{}).get("trunks",[])
	if trunks.is_empty(): return
	var top: Vector3i=trunks.back()
	for dy in range(-3,2):
		for dx in range(-2,3):
			for dz in range(-2,3):
				var leaf:=top+Vector3i(dx,dy,dz)
				if not tree_canopy_contains(origin,leaf) or not leaf_tree_owner.has(leaf) or changes.has(leaf) or decay_marked.has(leaf): continue
				if int(feature_blocks.get(leaf,AIR)) not in SPECIES.LEAVES: continue
				if tree_has_live_trunk(leaf_tree_owner[leaf]): continue
				# The last supporting trunk starts this canopy’s own cadence.
				_queue_decay_cell(origin,leaf)

func lan_resume_tree_decay() -> void:
	# Saved world edits have now all been loaded. No new save schema is needed:
	# remaining natural leaves are queued from their absent trunks.
	for origin: Vector2i in tree_records.keys():
		queue_tree_decay(origin)

func _remove_decay_group(origin:Vector2i,index:int)->void:
	decay_groups.erase(origin)
	decay_order.remove_at(index)
	if index<decay_cursor:decay_cursor-=1
	if decay_cursor>=decay_order.size():decay_cursor=0

func lan_next_leaf_decay(dt: float) -> Variant:
	decay_clock+=maxf(0.0,dt)
	# Round robin even when deadlines coincide. No lag catch-up bursts.
	var attempts:=mini(LEAF_DECAY_SCAN_LIMIT,decay_order.size())
	for i in range(attempts):
		if decay_order.is_empty():return null
		decay_cursor=posmod(decay_cursor,decay_order.size())
		var index:=decay_cursor
		var origin:Vector2i=decay_order[index]
		decay_cursor=(index+1)%decay_order.size()
		var group:Dictionary=decay_groups.get(origin,{})
		var cells:Array=group.get("cells",[])
		if cells.is_empty():
			_remove_decay_group(origin,index)
			continue
		if decay_clock<float(group["due"]):continue
		var p:Vector3i=cells.pop_front()
		group["due"]=decay_clock+LEAF_DECAY_INTERVAL
		if cells.is_empty():_remove_decay_group(origin,index)
		if not decay_marked.has(p):continue
		# Recreate missing origin and neighbouring support sectors as needed.
		ensure_dynamic_tree(sector_at(Vector3i(origin.x,0,origin.y)))
		var nearby:Dictionary={}
		for dx:int in [-2,2]:
			for dz:int in [-2,2]:nearby[sector_at(p+Vector3i(dx,0,dz))]=true
		for key:Vector2i in nearby:ensure_dynamic_tree(key)
		decay_marked.erase(p)
		decay_queue.erase(p)
		if not leaf_tree_owner.has(p) or changes.has(p) or int(feature_blocks.get(p,AIR)) not in SPECIES.LEAVES:return null
		if tree_has_live_trunk(leaf_tree_owner[p]) or lan_leaf_supported(p):return null
		return p
	return null

func tree_sapling_selection(origin:Vector2i) -> Dictionary:
	if sapling_tree_sites.has(origin): return sapling_tree_sites[origin]
	var record:Dictionary=tree_records.get(origin,{})
	if record.is_empty(): return {"base":0,"life":0,"sites":[]}
	var base:=int(record.get("base",0))
	var owned:Array[Vector3i]=[]
	for leaf:Vector3i in record["leaves"]:
		if leaf_tree_owner.get(leaf)==origin and int(feature_blocks.get(leaf,AIR)) in SPECIES.LEAVES: owned.append(leaf)
	# Include removed natural cells in the ranking. Never reroll unbroken
	# leaves after edits or a chunk reload.
	return {"base":base,"life":0,"sites":TREE_LOOT.select_sites(origin,base,0,owned),"species":int(record.get("species",0))}

func natural_leaf_loot(p:Vector3i) -> Array[int]:
	var has_sapling:=false
	if leaf_tree_owner.has(p) and int(feature_blocks.get(p,AIR)) in SPECIES.LEAVES:
		var origin:Vector2i=leaf_tree_owner[p]
		has_sapling=p in tree_sapling_selection(origin)["sites"]
	var species:=SPECIES.LEAVES.find(int(feature_blocks.get(p,AIR)))
	return LAN_SESSION.STORE.natural_leaf_loot(p,has_sapling,maxi(0,species))

func remember_tree_sapling_sites(p:Vector3i) -> void:
	if not leaf_tree_owner.has(p): return
	var origin:Vector2i=leaf_tree_owner[p]
	if not sapling_tree_sites.has(origin) and tree_records.has(origin):
		sapling_tree_sites[origin]=tree_sapling_selection(origin)

func lan_tree_sapling_rows() -> Array:
	return TREE_LOOT.encode(sapling_tree_sites)

func lan_load_tree_sapling_rows(rows:Array) -> void:
	if TREE_LOOT.valid_rows(rows): sapling_tree_sites=TREE_LOOT.decode(rows)

func maybe_drop_apple(p: Vector3i) -> void:
	remember_tree_sapling_sites(p)
	for kind: int in natural_leaf_loot(p): drop_mined(p,kind)

func sprout_triangle(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,tint: Color) -> void:
	st.set_color(tint)
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)

# Broad, ridged leaves read as an unmistakable small seedling, even
# when the same lightweight mesh lies sideways as collectible loot.
func sapling_leaf(st: SurfaceTool,base: Vector3,dir: Vector3,length: float,width: float,rise: float) -> void:
	var side:=Vector3(-dir.z,0,dir.x)
	var tip:=base+dir*length+Vector3.UP*rise
	var ridge:=base+dir*length*.55+Vector3.UP*(rise*.65+.035)
	var left_vein:=ridge+side*.008
	var right_vein:=ridge-side*.008
	var a:=base+dir*length*.29+side*width*.78+Vector3.UP*rise*.22
	var b:=base+dir*length*.64+side*width+Vector3.UP*rise*.48
	var c:=base+dir*length*.29-side*width*.78+Vector3.UP*rise*.22
	var d:=base+dir*length*.64-side*width+Vector3.UP*rise*.48
	sprout_triangle(st,base,a,left_vein,Color("#355b37"))
	sprout_triangle(st,a,b,left_vein,Color("#648e43"))
	sprout_triangle(st,b,tip,left_vein,Color("#8db95b"))
	sprout_triangle(st,base,right_vein,c,Color("#718c43"))
	sprout_triangle(st,c,right_vein,d,Color("#a6c56a"))
	sprout_triangle(st,d,right_vein,tip,Color("#c9dc88"))
	# A narrow light midrib gives shape and contrast without depending on hue.
	sprout_triangle(st,base,left_vein,right_vein,Color("#d9ce89"))
	sprout_triangle(st,left_vein,tip,right_vein,Color("#e2dca6"))

func make_sprout_mesh() -> ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Tapered square woody stem, not a paper-thin green cross.
	var bottom: Array[Vector3]=[Vector3(-.032,-.2,-.032),Vector3(.032,-.2,-.032),Vector3(.032,-.2,.032),Vector3(-.032,-.2,.032)]
	var top: Array[Vector3]=[Vector3(-.012,.245,-.012),Vector3(.012,.245,-.012),Vector3(.012,.245,.012),Vector3(-.012,.245,.012)]
	for i in range(4):
		var j:=posmod(i+1,4)
		sprout_triangle(st,bottom[i],bottom[j],top[i],Color("#795535"))
		sprout_triangle(st,bottom[j],top[j],top[i],Color("#ae8959"))
	sprout_triangle(st,top[0],top[1],top[2],Color("#d2b67e"))
	sprout_triangle(st,top[0],top[2],top[3],Color("#d2b67e"))
	# Two staggered whorls and a pair of upright young leaves.
	for tier in range(2):
		for i in range(3):
			var angle:=float(i)*TAU/3.0+float(tier)*PI/3.0+.22
			var dir:=Vector3(cos(angle),0,sin(angle))
			var base:=Vector3(0,-.045+float(tier)*.125,0)
			sapling_leaf(st,base,dir,.255 if tier==0 else .205,.092 if tier==0 else .074,.10 if tier==0 else .125)
	for i in range(2):
		var angle:=float(i)*PI+.65
		sapling_leaf(st,Vector3(0,.18,0),Vector3(cos(angle),0,sin(angle)),.11,.038,.10)
	st.generate_normals()
	return st.commit()

func drop_apple(p: Vector3i) -> void:
	drop_item(p,ITEM_APPLE)

func drop_item(p: Vector3i,kind: int) -> void:
	apple_drops[next_apple_id]=Vector3(p)+Vector3(.5,.65,.5)
	drop_kinds[next_apple_id]=kind
	drop_lifetime[next_apple_id]=300.0
	next_apple_id+=1

# Mining creates physical loot. The short grace period keeps even a close
# miner from receiving the item in the same instant as the block breaks.
func drop_mined(p: Vector3i,kind: int) -> void:
	var id:=next_apple_id
	drop_item(p,kind)
	drop_pickup_delay[id]=.65

func apple_rest_y(pos: Vector3) -> float:
	var x:=floori(pos.x)
	var z:=floori(pos.z)
	# A block placed over a resting drop embeds it in the occupied cell.
	# Find the first free cell above it, independent of float rounding at .2.
	var y:=floori(pos.y)
	if solid_at(Vector3i(x,y,z)) not in [AIR,WATER,TORCH]:
		while y<=MAX_Y and solid_at(Vector3i(x,y,z)) not in [AIR,WATER,TORCH]:
			y+=1
		return float(y)+.2
	for ground_y in range(mini(MAX_Y,floori(pos.y-.2+.001)),MIN_Y-1,-1):
		if solid_at(Vector3i(x,ground_y,z)) not in [AIR,WATER,TORCH]:
			return float(ground_y)+1.2
	return float(MIN_Y)+1.2

func change_stock(kind: int,delta: int) -> void:
	if delta!=0: _queue_recipe_book_availability()
	match kind:
		GRASS: grass_count+=delta
		DIRT: dirt_count+=delta
		STONE: stone_count+=delta
		WOOD: wood_count+=delta
		LEAVES: leaf_count+=delta
		ITEM_APPLE: apple_count+=delta
		ITEM_SAPLING: sapling_count+=delta
		PLANKS: plank_count+=delta
		WORKBENCH: workbench_count+=delta
		ITEM_STICK: stick_count+=delta
		ITEM_BUCKET,ITEM_WATER_BUCKET,ITEM_IRON_BUCKET,ITEM_IRON_WATER_BUCKET: resize_bucket_stock(kind,stock(kind)+delta)
		ITEM_SEED: seed_count+=delta
		ITEM_CARROT: carrot_count+=delta
		ITEM_WHEAT_SEED,ITEM_WHEAT,ITEM_POTATO_SEED,ITEM_POTATO,ITEM_BREAD,ITEM_WOOD_BOWL,ITEM_VEGETABLE_STEW: farm_stock[kind]=maxi(0,int(farm_stock.get(kind,0))+delta)
		COAL_ORE: coal_ore_count+=delta
		IRON_ORE: iron_ore_count+=delta
		ITEM_IRON_INGOT: iron_ingot_count+=delta
		ITEM_ARROW: arrow_count=maxi(0,arrow_count+delta)
		ITEM_CHARCOAL: charcoal_count+=delta
		ITEM_RABBIT_HIDE: rabbit_hide_count=maxi(0,rabbit_hide_count+delta)
		ITEM_WOLF_HIDE: wolf_hide_count=maxi(0,wolf_hide_count+delta)
		_: 
			if kind in STRUCTURE_ITEMS+SPECIES.EXTRA_ITEMS: structure_counts[kind]=maxi(0,int(structure_counts.get(kind,0))+delta)

func resize_bucket_stock(kind: int,count: int) -> void:
	if kind not in BUCKET_ITEMS: return
	var items:=equipment_items(kind)
	var target:=clampi(count,0,LAN_SESSION.STORE.MAX_TOOL_STACK if lan_mode else 1000000)
	while items.size()>target: items.pop_front()
	while items.size()<target: items.append(tool_max(kind))

func tool_max(kind: int) -> int:
	if kind==ITEM_IRON_PICK:return 180
	if kind in WOLF_ARMOR_ITEMS:return int(WOLF.DURABILITY[kind])
	if kind in [ITEM_BUCKET,ITEM_WATER_BUCKET]: return 4
	if kind in [ITEM_IRON_BUCKET,ITEM_IRON_WATER_BUCKET]: return 20
	match kind:
		ITEM_HELMET: return 80
		ITEM_CHESTPLATE: return 120
		ITEM_LEGGINGS: return 100
		ITEM_BOOTS: return 70
		ITEM_SHIELD: return 55
		ITEM_BOW: return 45
	return 90 if kind in [ITEM_STONE_PICK,ITEM_STONE_AXE,ITEM_STONE_SHOVEL,ITEM_STONE_SWORD] else 30

func _selected_tool_index(kind:int)->int:
	var index:=LAN_SESSION.STORE.hotbar_tool_index(slot_items,selected,kind)
	return maxi(0,index)

func tool_remaining(kind: int) -> int:
	var uses: Array=equipment_items(kind)
	var offset:=_selected_tool_index(kind)
	return int(uses[offset]) if offset<uses.size() else 0

func grant_tool(kind: int,uses: int) -> void:
	_queue_recipe_book_availability()
	if not tool_durability.has(kind): tool_durability[kind]=[]
	var items: Array=tool_durability[kind]
	items.append(clampi(uses,1,tool_max(kind)))

func wear_tool(kind: int) -> void:
	var items: Array=equipment_items(kind)
	if items.is_empty(): return
	var offset:=_selected_tool_index(kind)
	if offset>=items.size():return
	items[offset]=int(items[offset])-1
	if int(items[offset])<=0:
		items.pop_at(offset)
		_selected_hotbar_debit(kind)
		hit_text=item_name(kind)+" quebrou!"

func drop_selected() -> bool:
	var kind:=selected_material()
	if mining_hold_active or mining_kind!=AIR:cancel_mining()
	if stock(kind)<=0: return false
	if lan_mode:
		if not is_instance_valid(lan) or not lan.ready_for_play: return false
		lan.request_drop(kind)
		return true
	var forward: Vector3=-player.global_transform.basis.z
	var pos: Vector3=player.position+Vector3.UP*.8+forward*1.75
	if not LAN_SESSION.STORE.ground_path_clear(self,player.position+Vector3.UP*.8,pos): pos=player.position+Vector3.UP*.8
	if kind==ITEM_CLUB:
		drop_club_durability[next_apple_id]=club_durability.pop_at(_selected_tool_index(kind))
	elif kind==ITEM_WOOD_SWORD:
		drop_club_durability[next_apple_id]=sword_durability.pop_at(_selected_tool_index(kind))
	elif kind in NEW_TOOLS or kind in BUCKET_ITEMS:
		var items: Array=tool_durability[kind]
		drop_club_durability[next_apple_id]=items.pop_at(_selected_tool_index(kind))
	else: change_stock(kind,-1)
	_selected_hotbar_debit(kind)
	apple_drops[next_apple_id]=pos
	drop_kinds[next_apple_id]=kind
	drop_pickup_delay[next_apple_id]=2.0
	drop_lifetime[next_apple_id]=300.0
	next_apple_id+=1
	hit_text="Soltou "+item_name(kind)
	hud_update()
	return true

func bucket_ring(angle: float,radius: float,y: float) -> Vector3:
	return Vector3(cos(angle)*radius,y,sin(angle)*radius)

func bucket_quad(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,d: Vector3,color: Color) -> void:
	sprout_triangle(st,a,b,c,color)
	sprout_triangle(st,a,c,d,color)

func make_bucket_mesh(full: bool,iron: bool=false) -> ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(12):
		var a:=float(i)*TAU/12.0
		var b:=float(i+1)*TAU/12.0
		var wood:=Color("#a8b4ba").darkened(float(i%3)*.018) if iron else Color("#bd9161").darkened(float(i%3)*.055)
		var bottom_a:=bucket_ring(a,.115,-.13)
		var bottom_b:=bucket_ring(b,.115,-.13)
		var top_a:=bucket_ring(a,.165,.125)
		var top_b:=bucket_ring(b,.165,.125)
		bucket_quad(st,bottom_a,bottom_b,top_b,top_a,wood)
		# Two slim bindings and a thick upper rim.
		for ring in ([-.085] if iron else [-.085,.065]):
			var y:=float(ring)
			var radius:=lerpf(.115,.165,(y+.13)/.255)+.004
			bucket_quad(st,bucket_ring(a,radius,y),bucket_ring(b,radius,y),bucket_ring(b,radius+.004,y+.018),bucket_ring(a,radius+.004,y+.018),Color("#58636b") if iron else Color("#594536"))
		var inner_a:=bucket_ring(a,.143,.125)
		var inner_b:=bucket_ring(b,.143,.125)
		bucket_quad(st,top_a,top_b,inner_b,inner_a,Color("#c4cdd0") if iron else Color("#775737"))
		var inside_a:=bucket_ring(a,.096,-.104)
		var inside_b:=bucket_ring(b,.096,-.104)
		bucket_quad(st,inner_a,inner_b,inside_b,inside_a,Color("#68767e") if iron else Color("#745436"))
		sprout_triangle(st,Vector3(0,-.104,0),inside_b,inside_a,Color("#89949c") if iron else Color("#8d6845"))
		sprout_triangle(st,Vector3(0,-.13,0),bottom_a,bottom_b,Color("#56616a") if iron else Color("#765236"))
		if full:
			sprout_triangle(st,Vector3(0,.102,0),bucket_ring(a,.138,.102),bucket_ring(b,.138,.102),Color("#4ba8d3").lightened(float(i%2)*.08))
	# Rounded metal handle, single grouped mesh.
	for i in range(12):
		var a:=float(i)*PI/12.0
		var b:=float(i+1)*PI/12.0
		var pa:=Vector3(cos(a)*.17,.105+sin(a)*.17,0)
		var pb:=Vector3(cos(b)*.17,.105+sin(b)*.17,0)
		var na:=Vector3(cos(a),sin(a),0)*.011
		var nb:=Vector3(cos(b),sin(b),0)*.011
		var z:=Vector3(0,0,.01)
		bucket_quad(st,pa-na-z,pb-nb-z,pb+nb-z,pa+na-z,Color("#6b7273"))
		bucket_quad(st,pa-na+z,pa+na+z,pb+nb+z,pb-nb+z,Color("#a6a7a0"))
		bucket_quad(st,pa+na-z,pb+nb-z,pb+nb+z,pa+na+z,Color("#858784"))
		bucket_quad(st,pa-na-z,pa-na+z,pb-nb+z,pb-nb-z,Color("#565e60"))
	st.generate_normals()
	return st.commit()

func tool_box(st: SurfaceTool,center: Vector3,size: Vector3,col: Color) -> void:
	var lo:=center-size*.5
	var hi:=center+size*.5
	var a:=Vector3(lo.x,lo.y,lo.z)
	var b:=Vector3(hi.x,lo.y,lo.z)
	var c:=Vector3(hi.x,hi.y,lo.z)
	var d:=Vector3(lo.x,hi.y,lo.z)
	var e:=Vector3(lo.x,lo.y,hi.z)
	var f:=Vector3(hi.x,lo.y,hi.z)
	var g:=Vector3(hi.x,hi.y,hi.z)
	var h:=Vector3(lo.x,hi.y,hi.z)
	bucket_quad(st,a,b,c,d,col)
	bucket_quad(st,b,f,g,c,col.darkened(.13))
	bucket_quad(st,f,e,h,g,col)
	bucket_quad(st,e,a,d,h,col.darkened(.1))
	bucket_quad(st,d,c,g,h,col.lightened(.1))
	bucket_quad(st,e,f,b,a,col.darkened(.25))


func drop_ring_point(center: Vector3,ring: Vector2,angle: float,aspect: float,rough: float) -> Vector3:
	var r:=ring.x*(1.0+rough*sin(angle*3.0+ring.y*12.0))
	return center+Vector3(cos(angle)*r,ring.y,sin(angle)*r*aspect)

func drop_lathe(st: SurfaceTool,center: Vector3,rings: PackedVector2Array,bands: PackedColorArray,segments: int=10,aspect: float=1.0,rough: float=0.0) -> void:
	# Compact low-poly closed item, with intentional color variation rather than an unmarked primitive.
	for j in range(rings.size()-1):
		for i in range(segments):
			var a:=float(i)*TAU/float(segments)
			var b:=float(i+1)*TAU/float(segments)
			var col:=bands[mini(j,bands.size()-1)].darkened(float(i%3)*.055)
			bucket_quad(st,drop_ring_point(center,rings[j],a,aspect,rough),drop_ring_point(center,rings[j],b,aspect,rough),drop_ring_point(center,rings[j+1],b,aspect,rough),drop_ring_point(center,rings[j+1],a,aspect,rough),col)
	for i in range(segments):
		var a:=float(i)*TAU/float(segments)
		var b:=float(i+1)*TAU/float(segments)
		var top:=rings.size()-1
		sprout_triangle(st,center+Vector3.UP*rings[0].y,drop_ring_point(center,rings[0],b,aspect,rough),drop_ring_point(center,rings[0],a,aspect,rough),bands[0].darkened(.16))
		sprout_triangle(st,center+Vector3.UP*rings[top].y,drop_ring_point(center,rings[top],a,aspect,rough),drop_ring_point(center,rings[top],b,aspect,rough),bands[bands.size()-1].lightened(.08))

func drop_prism(st: SurfaceTool,outline: PackedVector2Array,z: float,depth: float,col: Color) -> void:
	# Convex 2D shape extruded for visible blade, arrowhead, shield and fletching.
	var near:=z-depth*.5
	var far:=z+depth*.5
	for i in range(1,outline.size()-1):
		sprout_triangle(st,Vector3(outline[0].x,outline[0].y,near),Vector3(outline[i].x,outline[i].y,near),Vector3(outline[i+1].x,outline[i+1].y,near),col)
		sprout_triangle(st,Vector3(outline[0].x,outline[0].y,far),Vector3(outline[i+1].x,outline[i+1].y,far),Vector3(outline[i].x,outline[i].y,far),col.lightened(.07))
	for i in range(outline.size()):
		var a:=outline[i]
		var b:=outline[(i+1)%outline.size()]
		bucket_quad(st,Vector3(a.x,a.y,near),Vector3(a.x,a.y,far),Vector3(b.x,b.y,far),Vector3(b.x,b.y,near),col.darkened(.18))

func drop_bar(st: SurfaceTool,a: Vector2,b: Vector2,width: float,depth: float,col: Color) -> void:
	var d:=(b-a).normalized()
	var side:=Vector2(-d.y,d.x)*width*.5
	drop_prism(st,PackedVector2Array([a-side,b-side,b+side,a+side]),0.0,depth,col)

func make_small_drop(kind: int) -> ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	if kind==ITEM_APPLE:
		drop_lathe(st,Vector3.ZERO,PackedVector2Array([Vector2(.065,-.14),Vector2(.15,-.105),Vector2(.18,.01),Vector2(.155,.105),Vector2(.075,.14)]),PackedColorArray([Color("#8f2825"),Color("#cd3b32"),Color("#e65343"),Color("#be382f")]),12,1.0,.035)
		tool_box(st,Vector3(0,.175,0),Vector3(.028,.091,.028),Color("#694728"))
		sprout_triangle(st,Vector3(0,.185,0),Vector3(.065,.238,.015),Vector3(.13,.215,.035),Color("#82b55a"))
		sprout_triangle(st,Vector3(0,.185,0),Vector3(.13,.215,.035),Vector3(.045,.205,.068),Color("#548d43"))
	elif kind==ITEM_CARROT:
		drop_lathe(st,Vector3.ZERO,PackedVector2Array([Vector2(.012,-.20),Vector2(.038,-.115),Vector2(.062,.015),Vector2(.077,.10)]),PackedColorArray([Color("#c56e24"),Color("#ef8732"),Color("#ff993d")]),9,1.0,.05)
		for i in range(4):
			var a:=float(i)*TAU/4.0
			var dir:=Vector3(cos(a),0,sin(a))
			var tangent:=Vector3(-dir.z,0,dir.x)
			var base:=Vector3(0,.10,0)
			var mid:=base+dir*.045+Vector3.UP*.07
			var tip:=base+dir*.105+Vector3.UP*.15
			sprout_triangle(st,base,mid+tangent*.025,tip,Color("#619942"))
			sprout_triangle(st,base,tip,mid-tangent*.025,Color("#a0c967"))
	elif kind==ITEM_SEED:
		for pos: Vector3 in [Vector3(-.08,0,0),Vector3(.075,-.008,.035),Vector3(.015,.01,-.075)]:
			drop_lathe(st,pos,PackedVector2Array([Vector2(.025,-.026),Vector2(.055,-.009),Vector2(.057,.015),Vector2(.025,.035)]),PackedColorArray([Color("#9d8550"),Color("#dabb79"),Color("#bd9f60")]),7,.68,.05)
	elif kind==ITEM_WHEAT:
		for i in range(3):
			append_wheat_stalk(st,Vector3(float(i-1)*.075,-.20,float(i%2)*.035),.39-.015*float(i%2),3,.25+float(i)*TAU/3.0)
	elif kind==ITEM_WHEAT_SEED:
		for pos: Vector3 in [Vector3(-.08,0,0),Vector3(.07,.006,.035),Vector3(.015,.01,-.075)]:
			drop_lathe(st,pos,PackedVector2Array([Vector2(.02,-.035),Vector2(.045,-.01),Vector2(.04,.024),Vector2(.015,.035)]),PackedColorArray([Color("#768449"),Color("#a5b85a"),Color("#d5e7a1")]),7,.51,.04)
	elif kind in [ITEM_POTATO_SEED,ITEM_POTATO]:
		var radius:=.095 if kind==ITEM_POTATO_SEED else .159
		drop_lathe(st,Vector3.ZERO,PackedVector2Array([Vector2(radius*.48,-radius*.53),Vector2(radius,-radius*.29),Vector2(radius*.97,radius*.24),Vector2(radius*.45,radius*.53)]),PackedColorArray([Color("#8e6137"),Color("#bc8c50"),Color("#d6a96d")]),9,1.35,.19)
		for pos: Vector3 in [Vector3(.035,radius*.49,.02),Vector3(-.05,radius*.47,-.025),Vector3(radius*.58,radius*.28,-.04)]:
			tool_box(st,pos,Vector3(.025,.011,.022),Color("#81542c"))
			tool_box(st,pos+Vector3(.005,.006,.004),Vector3(.009,.008,.008),Color("#dcc198"))
		if kind==ITEM_POTATO_SEED:
			tool_box(st,Vector3(.018,radius*.77,0),Vector3(.022,.085,.022),Color("#88cb7b"))
	elif kind in [ITEM_WOOD_BOWL,ITEM_VEGETABLE_STEW]:
		# Open shallow solid wooden vessel: outer base to rim, then inner
		# wall to the recessed base. The cap is the floor, not the mouth.
		drop_lathe(st,Vector3.ZERO,PackedVector2Array([Vector2(.09,-.065),Vector2(.15,-.045),Vector2(.20,.055),Vector2(.20,.075),Vector2(.174,.068),Vector2(.115,-.03),Vector2(.025,-.031)]),PackedColorArray([Color("#795030"),Color("#a36c3b"),Color("#cf9d64"),Color("#ead1a0"),Color("#936036"),Color("#bc8955")]),12,1.0,0.0)
		if kind==ITEM_VEGETABLE_STEW:
			drop_lathe(st,Vector3.ZERO,PackedVector2Array([Vector2(.16,.038),Vector2(.171,.048)]),PackedColorArray([Color("#c38a43")]),12,1.0,0.0)
			for pos:Vector3 in [Vector3(-.07,.061,-.035),Vector3(.066,.060,.048),Vector3(.01,.065,-.075)]:
				tool_box(st,pos,Vector3(.045,.035,.047),Color("#e58432"))
			for pos:Vector3 in [Vector3(.07,.061,-.04),Vector3(-.055,.060,.067),Vector3(.005,.065,.015)]:
				tool_box(st,pos,Vector3(.050,.036,.050),Color("#f3d79a"))
	elif kind==ITEM_BREAD:
		drop_lathe(st,Vector3.ZERO,PackedVector2Array([Vector2(.13,-.08),Vector2(.18,-.055),Vector2(.177,.034),Vector2(.115,.10)]),PackedColorArray([Color("#855329"),Color("#bd7f3e"),Color("#e3ab61")]),10,1.48,.04)
		for x: float in [-.09,0,.09]: tool_box(st,Vector3(x,.086,0),Vector3(.015,.018,.115),Color("#efd0a0"))
	elif kind in [ITEM_RABBIT_HIDE,ITEM_WOLF_HIDE]:
		# A flattened, irregular pelt with pale edge and four outward tabs.
		var body:=PackedVector2Array([Vector2(-.09,-.16),Vector2(.065,-.17),Vector2(.12,-.095),Vector2(.10,.10),Vector2(.055,.17),Vector2(-.06,.16),Vector2(-.123,.07),Vector2(-.118,-.06)])
		drop_prism(st,body,0.0,.035,Color("#55524d") if kind==ITEM_WOLF_HIDE else Color("#8b5939"))
		var inner:=PackedVector2Array()
		for point:Vector2 in body: inner.append(point*.80)
		drop_prism(st,inner,.019,.009,Color("#aaa49b") if kind==ITEM_WOLF_HIDE else Color("#c49a6c"))
		for side:float in [-1.0,1.0]:
			for y:float in [-.085,.070]:
				var tab:=PackedVector2Array([Vector2(side*.085,y-.045),Vector2(side*.18,y-.039),Vector2(side*.18,y+.025),Vector2(side*.085,y+.035)])
				if side<0: tab.reverse()
				drop_prism(st,tab,0.0,.028,Color("#746d65") if kind==ITEM_WOLF_HIDE else Color("#a97750"))
		drop_prism(st,PackedVector2Array([Vector2(-.035,-.13),Vector2(.032,-.11),Vector2(.025,.125),Vector2(-.028,.14)]),.027,.008,Color("#d6b48b"))
	elif kind==ITEM_CHARCOAL:
		drop_lathe(st,Vector3.ZERO,PackedVector2Array([Vector2(.065,-.10),Vector2(.14,-.055),Vector2(.158,.035),Vector2(.08,.105)]),PackedColorArray([Color("#2b2826"),Color("#3e3935"),Color("#655b52")]),7,.87,.16)
	elif kind==ITEM_IRON_INGOT:
		var lo: Array[Vector3]=[Vector3(-.19,-.065,-.115),Vector3(.19,-.065,-.115),Vector3(.19,-.065,.115),Vector3(-.19,-.065,.115)]
		var hi: Array[Vector3]=[Vector3(-.145,.065,-.086),Vector3(.145,.065,-.086),Vector3(.145,.065,.086),Vector3(-.145,.065,.086)]
		for i in range(4):
			bucket_quad(st,lo[i],lo[(i+1)%4],hi[(i+1)%4],hi[i],Color("#91a4ac").darkened(float(i%2)*.11))
		bucket_quad(st,hi[0],hi[1],hi[2],hi[3],Color("#d2dce1"))
		bucket_quad(st,lo[3],lo[2],lo[1],lo[0],Color("#758790"))
	elif kind==ITEM_CLUB:
		drop_lathe(st,Vector3.ZERO,PackedVector2Array([Vector2(.034,-.29),Vector2(.038,-.21),Vector2(.051,.025),Vector2(.088,.175),Vector2(.101,.235),Vector2(.065,.29)]),PackedColorArray([Color("#604326"),Color("#916238"),Color("#9a6b3f"),Color("#ba8955"),Color("#94693f")]),9,1.0,.025)
	elif kind==TORCH:
		tool_box(st,Vector3(0,-.075,0),Vector3(.048,.29,.048),Color("#91603a"))
		drop_lathe(st,Vector3.ZERO,PackedVector2Array([Vector2(.042,.045),Vector2(.067,.11),Vector2(.05,.17),Vector2(.012,.235)]),PackedColorArray([Color("#b66131"),Color("#f69238"),Color("#ffe083")]),8,1.0,.07)
	elif kind in BED_ITEMS:
		var leather:=kind==BED_LEATHER
		# The miniature uses the same continuous two-cell silhouette and
		# distinctive materials as the full-sized model.
		tool_box(st,Vector3(0,-.02,0),Vector3(.31,.075,.56),Color("#9b6d45"))
		for x: float in [-.112,.112]:
			for z: float in [-.216,.216]: tool_box(st,Vector3(x,-.09,z),Vector3(.047,.105,.047),Color("#735032"))
		tool_box(st,Vector3(0,.051,0),Vector3(.285,.11,.525),Color("#b49a86") if leather else Color("#cfaa52"))
		if leather:
			tool_box(st,Vector3(0,.107,.045),Vector3(.247,.015,.363),Color("#d0b59c"))
		else:
			for z:float in [-.024,.146]:tool_box(st,Vector3(0,.108,z),Vector3(.283,.009,.018),Color("#815c35"))
		tool_box(st,Vector3(0,.127,-.169),Vector3(.223,.05,.126),Color("#f2e8dc") if leather else Color("#e6d5a6"))
		tool_box(st,Vector3(0,.071,-.273),Vector3(.32,.223,.035),Color("#805635"))
	st.generate_normals()
	return st.commit()

func make_drop_block_mesh(kind: int) -> ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for face: Array in FACE_DATA:
		var n: Vector3i=face[0]
		var normal:=Vector3(n)
		var u: Vector3=face[1]
		var v: Vector3=face[2]
		var center:=normal*.16
		var corners: Array[Vector3]=[center-u*.16-v*.16,center+u*.16-v*.16,center+u*.16+v*.16,center-u*.16+v*.16]
		var coords: Array[Vector2]=[Vector2(0,1),Vector2(1,1),Vector2(1,0),Vector2(0,0)]
		var tile:=voxel_texture_kind(kind,n)
		st.set_normal(normal)
		st.set_color(Color.WHITE)
		for i in [0,2,1,0,3,2]:
			st.set_uv(Vector2((float(tile-1)*32.0+.5+coords[i].x*31.0)/float(ATLAS_WIDTH),(.5+coords[i].y*31.0)/32.0))
			st.add_vertex(corners[i])
	return st.commit()

func drop_visual_offset(mesh: Mesh,basis: Basis) -> Vector3:
	var box:=mesh.get_aabb()
	var lo:=Vector3(INF,INF,INF)
	var hi:=Vector3(-INF,-INF,-INF)
	for i in range(8):
		var p:=basis*box.get_endpoint(i)
		lo=lo.min(p)
		hi=hi.max(p)
	var center: Vector3=(lo+hi)*.5
	# Logical drop rest is top of floor + .20. Keep the mesh .02 above the floor.
	return Vector3(-center.x,-.18-lo.y,-center.z)

func make_gear_mesh(kind: int) -> ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var metal:=Color("#9caeb8")
	var trim:=Color("#546976")
	var wood:=Color("#a57b4c")
	if kind in WOLF_ARMOR_ITEMS:
		var fur:=Color("#82766b")
		var cuff:=Color("#d0c4b5")
		if kind==68:
			tool_box(st,Vector3(0,.06,0),Vector3(.37,.20,.33),fur)
			tool_box(st,Vector3(0,-.055,0),Vector3(.40,.07,.35),cuff)
		elif kind==69:
			tool_box(st,Vector3(0,0,0),Vector3(.30,.40,.13),fur)
			tool_box(st,Vector3(0,.17,0),Vector3(.22,.08,.15),cuff)
			for side:float in [-1.0,1.0]:
				tool_box(st,Vector3(side*.21,.035,0),Vector3(.12,.30,.14),fur)
				tool_box(st,Vector3(side*.21,-.10,0),Vector3(.13,.07,.15),cuff)
		else:
			var h:=.31 if kind==70 else .19
			for side:float in [-1.0,1.0]:
				tool_box(st,Vector3(side*.10,0,0),Vector3(.16,h,.15),fur.darkened(.2))
				if kind==71:
					tool_box(st,Vector3(side*.10,-.07,-.06),Vector3(.17,.10,.24),fur.darkened(.4))
					tool_box(st,Vector3(side*.10,.09,0),Vector3(.18,.07,.17),cuff)
			if kind==70:tool_box(st,Vector3(0,.16,0),Vector3(.36,.07,.15),cuff)
	elif kind==ITEM_HELMET:
		tool_box(st,Vector3(0,.09,0),Vector3(.39,.18,.32),metal)
		# Slightly inset cheeks avoid overlapping coplanar front/back faces of the crown.
		tool_box(st,Vector3(-.15,-.045,0),Vector3(.09,.18,.30),trim)
		tool_box(st,Vector3(.15,-.045,0),Vector3(.09,.18,.30),trim)
		tool_box(st,Vector3(0,-.06,.11),Vector3(.30,.18,.09),metal)
	elif kind==ITEM_CHESTPLATE:
		tool_box(st,Vector3(0,0,0),Vector3(.31,.37,.12),metal)
		tool_box(st,Vector3(-.19,.13,0),Vector3(.14,.15,.15),trim)
		tool_box(st,Vector3(.19,.13,0),Vector3(.14,.15,.15),trim)
	elif kind in [ITEM_LEGGINGS,ITEM_BOOTS]:
		var length:=.32 if kind==ITEM_LEGGINGS else .18
		for side: float in [-1.0,1.0]:
			tool_box(st,Vector3(.1*side,0,0),Vector3(.16,length,.13),metal)
			if kind==ITEM_BOOTS: tool_box(st,Vector3(.1*side,-.05,-.06),Vector3(.17,.12,.22),trim)
		if kind==ITEM_LEGGINGS: tool_box(st,Vector3(0,.16,0),Vector3(.36,.07,.15),trim)
	elif kind==ITEM_SHIELD:
		var rim:=PackedVector2Array([Vector2(-.19,.20),Vector2(.19,.20),Vector2(.15,-.08),Vector2(0,-.23),Vector2(-.15,-.08)])
		drop_prism(st,rim,0.0,.065,trim)
		var panel:=PackedVector2Array()
		for p: Vector2 in rim: panel.append(p*.80)
		drop_prism(st,panel,-.043,.035,wood)
		tool_box(st,Vector3(0,0,-.073),Vector3(.10,.105,.05),metal)
	elif kind==ITEM_BOW:
		var arc:=PackedVector2Array([Vector2(-.10,-.22),Vector2(.035,-.17),Vector2(.12,-.075),Vector2(.14,.075),Vector2(.035,.17),Vector2(-.10,.22)])
		for i in range(arc.size()-1): drop_bar(st,arc[i],arc[i+1],.055,.052+float(i%2)*.004,wood)
		for i in range(1,arc.size()-1): tool_box(st,Vector3(arc[i].x,arc[i].y,0),Vector3(.044,.044,.062),wood)
		drop_bar(st,arc[0],arc[arc.size()-1],.014,.018,Color("#ded6b8"))
	else:
		tool_box(st,Vector3(0,-.025,0),Vector3(.025,.30,.025),wood)
		drop_prism(st,PackedVector2Array([Vector2(-.048,.115),Vector2(.048,.115),Vector2(0,.22)]),0.0,.035,metal)
		for side: float in [-1.0,1.0]:
			drop_prism(st,PackedVector2Array([Vector2(0,-.17),Vector2(side*.045,-.185),Vector2(side*.035,-.10),Vector2(0,-.08)]),0.0,.018,Color("#d8c4a1"))
	st.generate_normals()
	return st.commit()

func make_tool_mesh(kind: int) -> ArrayMesh:
	if kind in GEAR_ITEMS: return make_gear_mesh(kind)
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var head_color:=Color("#dce9ed") if kind==ITEM_IRON_PICK else (Color("#999da0") if kind in [ITEM_STONE_PICK,ITEM_STONE_AXE,ITEM_STONE_SHOVEL,ITEM_STONE_SWORD] else Color("#bb925e"))
	var handle_color:=Color("#765332")
	if kind in [ITEM_WOOD_SWORD,ITEM_STONE_SWORD]:
		tool_box(st,Vector3(0,-.20,0),Vector3(.065,.20,.065),handle_color)
		tool_box(st,Vector3(0,-.075,0),Vector3(.22,.065,.075),handle_color)
		drop_prism(st,PackedVector2Array([Vector2(-.048,-.043),Vector2(.048,-.043),Vector2(.048,.275),Vector2(0,.355),Vector2(-.048,.275)]),0.0,.055,head_color)
		st.generate_normals()
		return st.commit()
	tool_box(st,Vector3(0,-.08,0),Vector3(.055,.46,.055),handle_color)
	if kind in [ITEM_WOOD_PICK,ITEM_STONE_PICK,ITEM_IRON_PICK]:
		tool_box(st,Vector3(0,.18,0),Vector3(.38,.07,.08),head_color)
		# Give adjoining pick tips a distinct depth to avoid coplanar surfaces.
		tool_box(st,Vector3(-.16,.145,0),Vector3(.06,.12,.09),head_color)
		tool_box(st,Vector3(.16,.145,0),Vector3(.06,.12,.09),head_color)
		if kind==ITEM_IRON_PICK:
			tool_box(st,Vector3(0,.125,0),Vector3(.095,.075,.10),Color("#425667"))
			tool_box(st,Vector3(0,.223,0),Vector3(.22,.025,.085),Color("#f3fafc"))
	elif kind in [ITEM_WOOD_AXE,ITEM_STONE_AXE]:
		tool_box(st,Vector3(.1,.15,0),Vector3(.23,.18,.07),head_color)
	elif kind==ITEM_WOOD_HOE:
		tool_box(st,Vector3(.10,.16,0),Vector3(.26,.07,.09),head_color)
		tool_box(st,Vector3(.20,.105,0),Vector3(.10,.13,.115),head_color.darkened(.18))
	elif kind in [ITEM_WOOD_SHOVEL,ITEM_STONE_SHOVEL]:
		tool_box(st,Vector3(0,.21,0),Vector3(.16,.18,.07),head_color)
	else:
		tool_box(st,Vector3(0,.15,0),Vector3(.095,.39,.07),head_color)
		tool_box(st,Vector3(0,-.05,0),Vector3(.22,.065,.07),handle_color)
	st.generate_normals()
	return st.commit()

func make_species_sapling_drop(kind:int)->ArrayMesh:
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pine:=SPECIES.species_of(kind)==2
	tool_box(st,Vector3(0,.16,0),Vector3(.05,.32,.05),Color("#a37b46" if pine else "#67452f"))
	if pine:
		for row:Array in [[.13,.24],[.22,.18],[.30,.11]]:
			tool_box(st,Vector3(0,float(row[0]),0),Vector3(float(row[1]),.07,float(row[1])),Color("#3b5d48"))
	else:
		for pos:Vector3 in [Vector3(-.08,.18,0),Vector3(.08,.21,0),Vector3(0,.28,.02)]:
			tool_box(st,pos,Vector3(.13,.11,.13),Color("#a4ad48"))
	st.generate_normals()
	return st.commit()

func prepare_dropped_blocks() -> void:
	for kind:int in SPECIES.EXTRA_SAPLINGS:species_sapling_meshes[kind]=make_species_sapling_drop(kind)
	arrow_drop_mesh=make_gear_mesh(ITEM_ARROW)
	shot_mesh.size=Vector3(.04,.04,.32)
	shot_material.albedo_color=Color("#ddc491")
	shot_material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	iron_ingot_mesh=make_small_drop(ITEM_IRON_INGOT)
	iron_ingot_material.metallic=.35
	iron_ingot_material.roughness=.46
	seed_drop_mesh=make_small_drop(ITEM_SEED)
	carrot_drop_mesh=make_small_drop(ITEM_CARROT)
	for kind: int in NEW_FARM_ITEMS: farm_drop_meshes[kind]=make_small_drop(kind)
	charcoal_mesh=make_small_drop(ITEM_CHARCOAL)
	rabbit_hide_mesh=make_small_drop(ITEM_RABBIT_HIDE)
	wolf_hide_mesh=make_small_drop(ITEM_WOLF_HIDE)
	apple_mesh=make_small_drop(ITEM_APPLE)
	torch_drop_mesh=make_small_drop(TORCH)
	bed_drop_mesh=make_small_drop(BED)
	bed_leather_drop_mesh=make_small_drop(BED_LEATHER)
	for mat: StandardMaterial3D in [iron_ingot_material,seed_drop_material,carrot_drop_material,charcoal_material,apple_material,dropped_club_material,dropped_sword_material]:
		mat.vertex_color_use_as_albedo=true
		mat.cull_mode=BaseMaterial3D.CULL_DISABLED
		mat.roughness=.78
	iron_ingot_material.roughness=.46
	dropped_tool_material.vertex_color_use_as_albedo=true
	dropped_tool_material.cull_mode=BaseMaterial3D.CULL_DISABLED
	for kind: int in NEW_TOOLS: dropped_tool_meshes[kind]=make_tool_mesh(kind)
	for kind: int in STRUCTURE_ITEMS:
		if kind in [SAND,GLASS,HAY_BLOCK]: continue
		var st:=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		append_structure_mesh(st,Vector3i.ZERO,kind,0)
		if kind in BED_ITEMS: append_structure_mesh(st,Vector3i.BACK,TORCH_RULES.bed_head(kind),0)
		if kind in DOOR_ITEMS: append_structure_mesh(st,Vector3i.UP,TORCH_RULES.door_top(kind),0)
		var mesh:=st.commit()
		if kind==WINDOW_DOOR:
			mesh.surface_set_material(0,material)
			var pane:=SurfaceTool.new()
			pane.begin(Mesh.PRIMITIVE_TRIANGLES)
			append_window_glass(pane,Vector3i.UP,WINDOW_DOOR_TOP,0,false)
			pane.commit(mesh)
			mesh.surface_set_material(1,glass_material)
		dropped_structure_meshes[kind]=mesh
		# Structure mesh shares the terrain atlas. Center/scale it in update_apples.
	dropped_block_mesh.size=Vector3(.32,.32,.32)
	dropped_stick_mesh.size=Vector3(.075,.39,.075)
	dropped_stick_material.albedo_color=Color("#9a6f43")
	dropped_bucket_mesh=make_bucket_mesh(false)
	dropped_full_bucket_mesh=make_bucket_mesh(true)
	dropped_iron_bucket_mesh=make_bucket_mesh(false,true)
	dropped_full_iron_bucket_mesh=make_bucket_mesh(true,true)
	for mat in [empty_bucket_mat,full_bucket_mat]:
		mat.vertex_color_use_as_albedo=true
		mat.cull_mode=BaseMaterial3D.CULL_DISABLED
		mat.roughness=.85
	dropped_club_mesh=make_small_drop(ITEM_CLUB)
	dropped_sword_mesh=make_tool_mesh(ITEM_WOOD_SWORD)
	for kind: int in [GRASS,DIRT,STONE,WOOD,LEAVES,PLANKS,WORKBENCH,COAL_ORE,IRON_ORE,SAND,HAY_BLOCK]+SPECIES.EXTRA_FULL_BLOCKS:
		dropped_block_meshes[kind]=make_drop_block_mesh(kind)
	var atlas:=material.albedo_texture.get_image()
	for kind: int in [GRASS,DIRT,STONE,WOOD,LEAVES,PLANKS,WORKBENCH]:
		var tile: int=8 if kind==WORKBENCH else (7 if kind==PLANKS else (kind-1 if kind<=STONE else kind))
		var image:=atlas.get_region(Rect2i(tile*32,0,32,32))
		var mat:=StandardMaterial3D.new()
		mat.albedo_texture=ImageTexture.create_from_image(image)
		mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
		mat.roughness=1.0
		dropped_block_materials[kind]=mat
	for kind: int in [COAL_ORE,IRON_ORE]:
		var ore_mat:=StandardMaterial3D.new()
		var tile: int=10 if kind==COAL_ORE else 11
		ore_mat.albedo_texture=ImageTexture.create_from_image(atlas.get_region(Rect2i(tile*32,0,32,32)))
		ore_mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
		dropped_block_materials[kind]=ore_mat

func drop_amount(id: int) -> int:
	return int(drop_amounts.get(id,1))

func remove_drop(id: int) -> void:
	apple_drops.erase(id)
	drop_kinds.erase(id)
	drop_lifetime.erase(id)
	drop_pickup_delay.erase(id)
	drop_amounts.erase(id)
	drop_batches.erase(id)
	drop_club_durability.erase(id)
	if apple_nodes.has(id):
		apple_nodes[id].queue_free()
		apple_nodes.erase(id)

func age_drop(id: int,dt: float) -> bool:
	if not drop_batches.has(id):
		var remaining:=float(drop_lifetime.get(id,300.0))-dt
		drop_lifetime[id]=remaining
		return remaining>0.0
	var live: Array=[]
	var amount:=0
	var remaining:=0.0
	for batch: Array in drop_batches[id]:
		var left:=float(batch[1])-dt
		if left<=0.0: continue
		var count:=int(batch[0])
		live.append([count,left])
		amount+=count
		remaining=maxf(remaining,left)
	if amount<=0: return false
	drop_batches[id]=live
	drop_amounts[id]=amount
	drop_lifetime[id]=remaining
	return true

func merge_drops(keep: int,other: int) -> void:
	if keep==other or not apple_drops.has(keep) or not apple_drops.has(other): return
	if durable_item(int(drop_kinds.get(keep,ITEM_APPLE))) or durable_item(int(drop_kinds.get(other,ITEM_APPLE))):return
	if drop_amount(keep)+drop_amount(other)>LAN_SESSION.STORE.GROUND_STACK: return
	if int(drop_kinds.get(keep,ITEM_APPLE))!=int(drop_kinds.get(other,ITEM_APPLE)) or int(drop_club_durability.get(keep,0))!=int(drop_club_durability.get(other,0)): return
	var batches: Array=drop_batches.get(keep,[[drop_amount(keep),float(drop_lifetime.get(keep,300.0))]])
	var extra: Array=drop_batches.get(other,[[drop_amount(other),float(drop_lifetime.get(other,300.0))]])
	batches.append_array(extra)
	drop_batches[keep]=batches
	drop_amounts[keep]=drop_amount(keep)+drop_amount(other)
	drop_lifetime[keep]=maxf(float(drop_lifetime.get(keep,300.0)),float(drop_lifetime.get(other,300.0)))
	var delay:=maxf(float(drop_pickup_delay.get(keep,0.0)),float(drop_pickup_delay.get(other,0.0)))
	if delay>0.0: drop_pickup_delay[keep]=delay
	remove_drop(other)

func update_apples(dt: float) -> void:
	if not performance_logger.enabled:
		_perf_update_apples(dt)
		return
	var started:=Time.get_ticks_usec()
	_perf_update_apples(dt)
	performance_logger.record_work("drops",Time.get_ticks_usec()-started)

func _perf_update_apples(dt: float) -> void:
	var stacks: Dictionary={}
	for id: int in apple_drops.keys():
		if not age_drop(id,dt):
			remove_drop(id)
			continue
		var delay:=maxf(0.0,float(drop_pickup_delay.get(id,0.0))-dt)
		if delay>0: drop_pickup_delay[id]=delay
		else: drop_pickup_delay.erase(id)
		var pos: Vector3=apple_drops[id]
		var key:=sector_at(Vector3i(floori(pos.x),0,floori(pos.z)))
		if not chunks.has(key):
			if apple_nodes.has(id):
				apple_nodes[id].queue_free()
				apple_nodes.erase(id)
			continue
		var rest:=apple_rest_y(pos)
		# A newly placed block can lift a drop out of a hole. Keep it visible
		# above the block before proximity collection is allowed again.
		if rest>pos.y+.01 and solid_at(Vector3i(pos.floor())) not in [AIR,WATER,TORCH]:
			drop_pickup_delay[id]=maxf(delay,.85)
			pos.y=rest # eject from the solid instead of rendering inside it
		else: pos.y=move_toward(pos.y,rest,dt*4.5)
		apple_drops[id]=pos
		if absf(pos.y-rest)<.01:
			var kind:=int(drop_kinds.get(id,ITEM_APPLE))
			var uses:=int(drop_club_durability.get(id,0))
			for keep: int in LAN_SESSION.STORE.ground_neighbors(stacks,pos,kind,uses):
				var target: Vector3=apple_drops[keep]
				if drop_amount(keep)+drop_amount(id)<=LAN_SESSION.STORE.GROUND_STACK and absf(pos.y-target.y)<.12 and pos.distance_to(target)<=LAN_SESSION.STORE.GROUND_MAGNET_RADIUS and LAN_SESSION.STORE.ground_path_clear(self,pos,target):
					merge_drops(keep,id)
					break
			if apple_drops.has(id):
				var key_bin:=LAN_SESSION.STORE.ground_bin(pos,kind,uses)
				if not stacks.has(key_bin): stacks[key_bin]=[]
				stacks[key_bin].append(id)
	for id: int in apple_drops.keys():
		var pos: Vector3=apple_drops[id]
		if not chunks.has(sector_at(Vector3i(floori(pos.x),0,floori(pos.z)))): continue
		var delay:=float(drop_pickup_delay.get(id,0.0))
		if delay<=0.0 and (player.position.distance_to(pos)<1.35 or (player.position+Vector3(0,.8,0)).distance_to(pos)<1.2):
			var kind:=int(drop_kinds.get(id,ITEM_APPLE))
			var amount:=mini(drop_amount(id),inventory_room(kind))
			if amount<=0:
				render_drop(id,pos)
				continue
			if kind==ITEM_CLUB:
				for k in range(amount): club_durability.append(clampi(int(drop_club_durability.get(id,20)),1,CLUB_MAX_DURABILITY))
			elif kind==ITEM_WOOD_SWORD:
				for k in range(amount): sword_durability.append(clampi(int(drop_club_durability.get(id,30)),1,30))
			elif kind in NEW_TOOLS or kind in BUCKET_ITEMS:
				for k in range(amount): grant_tool(kind,int(drop_club_durability.get(id,tool_max(kind))))
			else: change_stock(kind,amount)
			_hotbar_pickup(kind,amount)
			hit_text="Coletou %s × %d!" % [item_name(kind),amount]
			if amount==drop_amount(id):
				remove_drop(id)
				continue
			var batches:Array=drop_batches.get(id,[[drop_amount(id),float(drop_lifetime.get(id,300.0))]])
			var remaining:=LAN_SESSION.STORE.inventory_remainder(batches,amount)
			drop_amounts[id]=drop_amount(id)-amount
			drop_batches[id]=remaining
			var lifetime:=0.0
			for batch:Array in remaining:lifetime=maxf(lifetime,float(batch[1]))
			drop_lifetime[id]=lifetime
		render_drop(id,pos)

# Shared cached visual resources: drops and hands never rebuild their meshes.
func configure_item_visual(node: MeshInstance3D,kind: int) -> void:
	node.mesh=null
	node.material_override=null
	node.rotation=Vector3.ZERO
	node.scale=Vector3.ONE
	if kind==ITEM_SEED:
		node.mesh=seed_drop_mesh
		node.material_override=seed_drop_material
	elif kind==ITEM_CARROT:
		node.mesh=carrot_drop_mesh
		node.material_override=carrot_drop_material
		node.rotation.z=PI/2.0
	elif kind in NEW_FARM_ITEMS:
		node.mesh=farm_drop_meshes[kind]
		node.material_override=seed_drop_material
		if kind==ITEM_WHEAT: node.rotation.z=PI/2.0
	elif kind in SPECIES.EXTRA_SAPLINGS:
		node.mesh=species_sapling_meshes[kind]
		node.material_override=seed_drop_material
		node.rotation.z=PI/2.0
	elif kind==ITEM_SAPLING:
		node.mesh=sprout_mesh
		node.material_override=sprout_material
		node.rotation.z=PI/2.0
	elif kind==ITEM_APPLE:
		node.mesh=apple_mesh
		node.material_override=apple_material
	elif kind==ITEM_STICK:
		node.mesh=dropped_stick_mesh
		node.material_override=dropped_stick_material
		node.rotation.z=PI/2.0
	elif kind==ITEM_WOOD_SWORD:
		node.mesh=dropped_sword_mesh
		node.material_override=dropped_sword_material
		node.rotation.x=PI/2.0
	elif kind==ITEM_ARROW:
		node.mesh=arrow_drop_mesh
		node.material_override=dropped_tool_material
		node.rotation.x=PI/2.0
	elif kind==ITEM_IRON_INGOT:
		node.mesh=iron_ingot_mesh
		node.material_override=iron_ingot_material
	elif kind in [ITEM_RABBIT_HIDE,ITEM_WOLF_HIDE]:
		node.mesh=wolf_hide_mesh if kind==ITEM_WOLF_HIDE else rabbit_hide_mesh
		node.material_override=seed_drop_material
		node.rotation.x=PI/2.0
	elif kind==ITEM_CHARCOAL:
		node.mesh=charcoal_mesh
		node.material_override=charcoal_material
	elif kind==TORCH:
		node.mesh=torch_drop_mesh
		node.material_override=dropped_tool_material
		node.rotation.x=PI/2.0
	elif kind in BED_ITEMS:
		node.mesh=bed_leather_drop_mesh if kind==BED_LEATHER else bed_drop_mesh
		node.material_override=dropped_tool_material
	elif kind==GLASS:
		node.mesh=dropped_block_mesh
		node.material_override=glass_material
	elif kind in [SAND,HAY_BLOCK]:
		node.mesh=dropped_block_meshes[kind]
		node.material_override=material
	elif kind in STRUCTURE_ITEMS:
		node.mesh=dropped_structure_meshes[kind]
		node.material_override=null if kind==WINDOW_DOOR else material
		var extent:=node.mesh.get_aabb().size
		node.scale=Vector3.ONE*minf(.35,.60/maxf(extent.x,maxf(extent.y,extent.z)))
		if kind in DOOR_ITEMS+[WOOD_LADDER]: node.rotation.x=PI/2.0
	elif kind in NEW_TOOLS:
		node.mesh=dropped_tool_meshes.get(kind,dropped_sword_mesh)
		node.material_override=dropped_tool_material
		if kind not in [ITEM_HELMET,ITEM_CHESTPLATE,ITEM_LEGGINGS,ITEM_BOOTS]: node.rotation.x=PI/2.0
	elif kind==ITEM_CLUB:
		node.mesh=dropped_club_mesh
		node.material_override=dropped_club_material
		node.rotation.z=PI/2.0
	elif kind in [ITEM_BUCKET,ITEM_WATER_BUCKET]:
		node.mesh=dropped_full_bucket_mesh if kind==ITEM_WATER_BUCKET else dropped_bucket_mesh
		node.material_override=full_bucket_mat if kind==ITEM_WATER_BUCKET else empty_bucket_mat
	elif kind in [ITEM_IRON_BUCKET,ITEM_IRON_WATER_BUCKET]:
		node.mesh=dropped_full_iron_bucket_mesh if kind==ITEM_IRON_WATER_BUCKET else dropped_iron_bucket_mesh
		node.material_override=full_bucket_mat if kind==ITEM_IRON_WATER_BUCKET else empty_bucket_mat
	else:
		node.mesh=dropped_block_meshes.get(kind,dropped_block_mesh)
		node.material_override=material if dropped_block_meshes.has(kind) else dropped_block_materials.get(kind,material)

func configure_held_visual(node:MeshInstance3D,kind:int,remote:bool=false) -> void:
	if kind==AIR:
		node.hide()
		return
	configure_item_visual(node,kind)
	if node.mesh==null:
		node.hide()
		return
	# Tools retain the original first-person pose; all other items sit snugly
	# in the hand. The existing atlas, vertex colors and glass are unchanged.
	node.rotation=Vector3(0,.35,.16)
	node.position=Vector3(-.025,.36,-.035)
	node.scale=Vector3.ONE
	if kind not in VISIBLE_MINING_TOOLS or remote:
		var aabb:=node.mesh.get_aabb()
		var extent:=maxf(aabb.size.x,maxf(aabb.size.y,aabb.size.z))
		node.scale=Vector3.ONE*minf(1.0,(.32 if remote else .34)/maxf(.001,extent))
		if remote: node.position=Vector3(.283,.66,-.16)
		node.position-=node.basis*aabb.get_center()
	elif not remote: node.rotation=Vector3(0,0,.16)
	node.show()

func render_drop(id: int,pos: Vector3) -> void:
	var node: MeshInstance3D
	if apple_nodes.has(id): node=apple_nodes[id]
	else:
		node=MeshInstance3D.new()
		var kind:=int(drop_kinds.get(id,ITEM_APPLE))
		configure_item_visual(node,kind)
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.set_meta("drop_visual_offset",drop_visual_offset(node.mesh,node.transform.basis))
		add_child(node)
		apple_nodes[id]=node
	var offset: Vector3=node.get_meta("drop_visual_offset",Vector3.ZERO)
	node.position=pos+offset

# LAN replicas only display the host's loot records; never age, group, collect
# or alter inventory locally. Reuse exactly the existing solo item meshes.
var lan_drop_render_timer:=0.0
func lan_sync_ground_drops(rows: Array,removed: Array) -> void:
	for id in removed: remove_drop(int(id))
	for row in rows:
		var id:=int(row[0])
		var kind:=int(row[2])
		if drop_kinds.has(id) and int(drop_kinds[id])!=kind: remove_drop(id)
		apple_drops[id]=row[1]
		drop_kinds[id]=kind
		drop_amounts[id]=int(row[3])
	render_lan_ground_drops()

func render_lan_ground_drops() -> void:
	if not performance_logger.enabled:
		_perf_render_lan_ground_drops()
		return
	var started:=Time.get_ticks_usec()
	_perf_render_lan_ground_drops()
	performance_logger.record_work("drops",Time.get_ticks_usec()-started)

func _perf_render_lan_ground_drops() -> void:
	if not is_instance_valid(player): return
	var nearby: Array[int]=[]
	for id: int in apple_drops:
		var pos: Vector3=apple_drops[id]
		if player.position.distance_squared_to(pos)<576.0 and chunks.has(sector_at(Vector3i(floori(pos.x),0,floori(pos.z)))):
			nearby.append(id)
	if nearby.size()>128:
		nearby.sort_custom(func(a: int,b: int): return player.position.distance_squared_to(apple_drops[a])<player.position.distance_squared_to(apple_drops[b]))
		nearby.resize(128)
	var visible: Dictionary={}
	for id: int in nearby:
		visible[id]=true
		render_drop(id,apple_drops[id])
	for id: int in apple_nodes.keys():
		if not visible.has(id):
			apple_nodes[id].queue_free()
			apple_nodes.erase(id)

func generated_tree_cell(p:Vector3i)->bool:
	if changes.has(p):return false
	var kind:=block_at(p)
	return (kind in SPECIES.WOODS and trunk_tree_owner.has(p)) or (kind in SPECIES.LEAVES and leaf_tree_owner.has(p))

func dense_trunk_cells(p:Vector3i,species:int=-1)->Array[Vector3i]:
	var cells:Array[Vector3i]=[]
	var tall:=TREE_SHAPE.height(Vector2i(p.x,p.z),int(sapling_species.get(p,0)) if species<0 else species)
	for y in range(tall):cells.append(p+Vector3i.UP*y)
	return cells

func tree_space_clear(p: Vector3i,species:int=-1) -> bool:
	lan_prepare_tree_space(p)
	if p.x<MIN_X+2 or p.x>=MAX_X-2 or p.z<MIN_Z+2 or p.z>=MAX_Z-2 or p.y<=MIN_Y or p.y>=MAX_Y-6 or solid_at(p+Vector3i.DOWN) not in [GRASS,DIRT] or block_at(p)!=AIR:return false
	# At sapling height an adjacent wall is forbidden, but adjacent saplings
	# and natural tree material are not walls. Higher cliffs clip the canopy.
	for side:Vector3i in [Vector3i.LEFT,Vector3i.RIGHT,Vector3i.FORWARD,Vector3i.BACK]:
		var cell:=p+side
		if block_at(cell) not in [AIR,WATER] and not generated_tree_cell(cell):return false
	for cell:Vector3i in dense_trunk_cells(p,species):
		if crop_growth.has(cell) or (plantings.has(cell) and cell!=p) or custom_water_sources.has(cell) or water_target.has(cell):return false
		if block_at(cell)!=AIR and not (block_at(cell) in SPECIES.LEAVES and generated_tree_cell(cell)):return false
	return true

func tree_origin_available(p:Vector3i)->bool:
	var origin:=Vector2i(p.x,p.z)
	for cell:Vector3i in plantings:
		if cell.x==p.x and cell.z==p.z:return false
	var record:Dictionary=tree_records.get(origin,{})
	for cell:Vector3i in record.get("trunks",[]):
		if trunk_tree_owner.get(cell)==origin and generated_tree_cell(cell):return false
	for cell:Vector3i in record.get("leaves",[]):
		if leaf_tree_owner.get(cell)==origin and generated_tree_cell(cell):return false
	return true

func plant_sapling(p: Vector3i,kind:int=ITEM_SAPLING) -> bool:
	var species:=SPECIES.SAPLINGS.find(kind)
	if species<0 or stock(kind)<=0 or crop_growth.has(p) or not tree_origin_available(p) or not tree_space_clear(p,species):
		hit_text="A muda precisa de terra/grama, tronco livre e sem parede ao lado."
		return false
	cover_grass_tuft(p)
	plantings[p]=25.0
	if species>0:sapling_species[p]=species
	change_stock(kind,-1)
	hit_text="Muda plantada!"
	return true

func break_sapling(p: Vector3i) -> bool:
	if not plantings.has(p): return false
	var kind:=sapling_kind(p)
	if inventory_room(kind)<1:return false
	plantings.erase(p)
	sapling_species.erase(p)
	if sapling_nodes.has(p):
		sapling_nodes[p].queue_free()
		sapling_nodes.erase(p)
	change_stock(kind,1)
	hit_text="Coletou muda!"
	hud_update()
	return true

func ensure_sapling_node(p:Vector3i) -> void:
	if not sapling_nodes.has(p):
		var node:=MeshInstance3D.new()
		node.mesh=sprout_mesh
		node.material_override=sprout_material
		var species:=int(sapling_species.get(p,0))
		if species>0:
			var mat:=sprout_material.duplicate() as StandardMaterial3D
			mat.albedo_color=Color("#f3c15c") if species==1 else Color("#5892a1")
			node.material_override=mat
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
		node.position=Vector3(p)+Vector3(.5,.22,.5)
		var click_body:=StaticBody3D.new()
		click_body.collision_layer=4
		click_body.collision_mask=0
		click_body.set_meta("sapling_cell",p)
		var hitbox:=CollisionShape3D.new()
		var selection_shape:=BoxShape3D.new()
		selection_shape.size=Vector3(.50,.46,.50)
		hitbox.shape=selection_shape
		click_body.add_child(hitbox)
		node.add_child(click_body)
		sapling_nodes[p]=node

func lan_render_saplings() -> void:
	for p: Vector3i in sapling_nodes.keys():
		if not plantings.has(p) or not chunks.has(sector_at(p)):
			sapling_nodes[p].queue_free()
			sapling_nodes.erase(p)
	for p: Vector3i in plantings:
		if chunks.has(sector_at(p)): ensure_sapling_node(p)

func sapling_kind(p:Vector3i)->int:
	return SPECIES.SAPLINGS[int(sapling_species.get(p,0))]

func lan_has_sapling(p:Vector3i) -> bool:
	return plantings.has(p)

func lan_sapling_rows() -> Array:
	var plants:Array=[]
	for p:Vector3i in plantings:
		var row:Array=[p.x,p.y,p.z,plantings[p]]
		if sapling_species.has(p):row.append(sapling_species[p])
		plants.append(row)
	var planted:Array=[]
	# Preserve installation order to reproduce ownership when old, fully
	# harvested planted trees overlapped a later life.
	for pos:Vector2i in planted_origins:
		var row:Array=[pos.x,planted_origins[pos],pos.y]
		if planted_canopies.has(pos):row.append(TREE_LOOT.encode_canopy(planted_canopies[pos]))
		if planted_species.has(pos):
			if row.size()==3:row.append([])
			row.append(planted_species[pos])
		planted.append(row)
	return [plants,planted]

func lan_prepare_tree_space(p:Vector3i) -> void:
	for dx in [-2,2]:
		for dz in [-2,2]:
			ensure_dynamic_tree(sector_at(p+Vector3i(dx,0,dz)))

func lan_tree_growth_cells(p:Vector3i,species:int=-1) -> Array[Vector3i]:
	var pos:=Vector2i(p.x,p.z)
	if species<0:species=int(sapling_species.get(p,0))
	var tall:=TREE_SHAPE.height(pos,species)
	var cells:Array[Vector3i]=[]
	for y in range(p.y,p.y+tall): cells.append(Vector3i(p.x,y,p.z))
	for dy in range(-3 if species==2 else -1,2):
		for dz in range(-2,3):
			for dx in range(-2,3):
				var edge:=absi(dx)+absi(dz)+absi(dy)
				var leaf:=p+Vector3i(dx,tall-1+dy,dz)
				if not TREE_SHAPE.canopy_has(pos,p.y,species,leaf):continue
				if leaf not in cells: cells.append(leaf)
	return cells

func dense_canopy_rows(p:Vector3i)->Array:
	var trunk:=dense_trunk_cells(p)
	var origin:=Vector2i(p.x,p.z)
	var accepted:Array[Vector3i]=[]
	for cell:Vector3i in lan_tree_growth_cells(p):
		if cell in trunk or crop_growth.has(cell) or plantings.has(cell) or custom_water_sources.has(cell) or water_target.has(cell):continue
		var kind:=block_at(cell)
		if kind in SPECIES.LEAVES and generated_tree_cell(cell):accepted.append(cell)
		elif kind==AIR:
			# Do not resurrect a harvested leaf or stem belonging to another
			# tree merely because a new neighbouring canopy overlaps it.
			if leaf_tree_owner.has(cell) and leaf_tree_owner[cell]!=origin:continue
			if trunk_tree_owner.has(cell) and trunk_tree_owner[cell]!=origin:continue
			accepted.append(cell)
	return TREE_LOOT.encode_canopy(accepted)

func dense_tree_growth_cells(p:Vector3i,rows:Array,species:int=-1)->Array[Vector3i]:
	var cells:=dense_trunk_cells(p,species)
	cells.append_array(TREE_LOOT.decode_canopy(rows))
	return cells

func lan_tree_space_free(p:Vector3i)->bool:
	return tree_space_clear(p)

func lan_can_plant_sapling(p:Vector3i,species:int=0)->bool:
	if crop_growth.has(p) or not tree_origin_available(p) or not tree_space_clear(p,species):return false
	var origin:=Vector2i(p.x,p.z)
	if not planted_origins.has(origin) and planted_origins.size()+plantings.size()>=LAN_SESSION.STORE.MAX_PLANTED_TREES:return false
	return true

func lan_install_planted_tree(p:Vector3i,clear_old_air:bool,shape:Variant=null,species:int=0) -> void:
	lan_prepare_tree_space(p)
	var origin:=Vector2i(p.x,p.z)
	if tree_records.has(origin): remove_tree_record(origin)
	planted_origins.erase(origin)
	planted_origins[origin]=p.y
	planted_species.erase(origin)
	if species>0:planted_species[origin]=species
	var cells:=lan_tree_growth_cells(p,species)
	if shape is Array:
		planted_canopies[origin]=TREE_LOOT.decode_canopy(shape)
		add_dense_tree_record(origin,p.y,planted_canopies[origin],clear_old_air)
		cells=dense_tree_growth_cells(p,shape,species)
	else:
		planted_canopies.erase(origin)
		add_tree(origin,p.y,clear_old_air,true)
	if clear_old_air:
		if lan_mode:lan_resolve_new_blocks(cells,false)
		var dirty:Dictionary={}
		for cell:Vector3i in cells:
			for offset:Vector3i in [Vector3i.ZERO,Vector3i.LEFT,Vector3i.RIGHT,Vector3i.FORWARD,Vector3i.BACK]:
				dirty[sector_at(cell+offset)]=true
		if not stream_job.is_empty() and dirty.has(stream_job["key"]):
			var key:Vector2i=stream_job["key"]
			stream_job.clear()
			stream_queue.push_front(key)
		for key:Vector2i in dirty:
			if chunks.has(key): build_sector(key)

func lan_apply_planted_rows(rows:Array,plants:Array) -> void:
	for row in rows:
		lan_install_planted_tree(Vector3i(int(row[0]),int(row[1]),int(row[2])),false,row[3] if row.size()>=4 else null,int(row[4]) if row.size()==5 else 0)
	plantings.clear()
	sapling_species.clear()
	for row in plants:
		var cell:=Vector3i(int(row[0]),int(row[1]),int(row[2]))
		plantings[cell]=float(row[3])
		if row.size()==5:sapling_species[cell]=int(row[4])
	lan_render_saplings()

func lan_apply_sapling_state(p:Vector3i,remaining:float,shape:Variant=null,species:int=-1) -> void:
	if species<0:species=int(sapling_species.get(p,0))
	if remaining<0.0:
		var accepted:Variant=shape if shape is Array else dense_canopy_rows(p)
		plantings.erase(p)
		sapling_species.erase(p)
		if sapling_nodes.has(p):
			sapling_nodes[p].queue_free()
			sapling_nodes.erase(p)
		if remaining==-2.0:
			lan_install_planted_tree(p,true,accepted,species)
			hit_text="Uma árvore cresceu!"
	else:
		cover_grass_tuft(p)
		plantings[p]=clampf(remaining,0.0,25.0)
		if species>0:sapling_species[p]=species
		else:sapling_species.erase(p)
	lan_render_saplings()

func drop_detached_sapling(p:Vector3i)->void:
	if not plantings.has(p):return
	var kind:=sapling_kind(p)
	plantings.erase(p)
	sapling_species.erase(p)
	if sapling_nodes.has(p):
		sapling_nodes[p].queue_free()
		sapling_nodes.erase(p)
	drop_mined(p,kind)

func advance_plantings(dt: float) -> void:
	for p: Vector3i in plantings.keys():
		if not chunks.has(sector_at(p)):
			if sapling_nodes.has(p):
				sapling_nodes[p].queue_free()
				sapling_nodes.erase(p)
			continue
		if solid_at(p+Vector3i.DOWN) not in [GRASS,DIRT] or block_at(p)!=AIR:
			drop_detached_sapling(p)
			continue
		ensure_sapling_node(p)
		plantings[p]=maxf(0,float(plantings[p])-dt)
		if float(plantings[p])>0.0 or not tree_space_clear(p): continue
		var shape:=dense_canopy_rows(p)
		var occupied:=false
		if is_instance_valid(player):
			for cell:Vector3i in dense_tree_growth_cells(p,shape):
				if LAN_SESSION.player_body_box(player.position).intersects(AABB(Vector3(cell),Vector3.ONE)):
					occupied=true
					break
		if occupied:continue
		lan_apply_sapling_state(p,-2.0,shape)

# Carrot: tall fern-like compound foliage and exposed orange root shoulder
# only when harvest-ready. Potato: low branching stems with broad leaves
# and raised contrasting midribs; never a pink flower-shaped rosette.
func crop_leaf(st:SurfaceTool,base:Vector3,tip:Vector3,width:float,tint:Color,rounded:bool=false) -> void:
	var axis:=Vector3(tip.x-base.x,0,tip.z-base.z).normalized()
	if axis.is_zero_approx(): axis=Vector3.RIGHT
	var side:=Vector3(-axis.z,0,axis.x)*width
	var mid:=base.lerp(tip,.5)
	var ridge:=mid+Vector3.UP*width*.12
	var a:=mid+side
	var b:=mid-side
	if rounded:
		var a2:=base.lerp(tip,.72)+side*.72
		var b2:=base.lerp(tip,.72)-side*.72
		sprout_triangle(st,base,a,ridge,tint.darkened(.20))
		sprout_triangle(st,a,a2,ridge,tint.darkened(.15))
		sprout_triangle(st,a2,tip,ridge,tint.darkened(.12))
		sprout_triangle(st,base,ridge,b,tint.lightened(.10))
		sprout_triangle(st,b,ridge,b2,tint.lightened(.12))
		sprout_triangle(st,b2,ridge,tip,tint.lightened(.04))
	else:
		sprout_triangle(st,base,a,ridge,tint.darkened(.16))
		sprout_triangle(st,a,tip,ridge,tint.darkened(.10))
		sprout_triangle(st,base,ridge,b,tint.lightened(.10))
		sprout_triangle(st,b,ridge,tip,tint.lightened(.05))

func crop_stem(st:SurfaceTool,start:Vector3,end:Vector3,width:float,tint:Color) -> void:
	var n:Vector3=(end-start).cross(Vector3.FORWARD).normalized()
	if n.is_zero_approx(): n=Vector3.RIGHT
	for side:Vector3 in [n*width,n.cross((end-start).normalized())*width]:
		sprout_triangle(st,start-side,start+side,end+side*.35,tint)
		sprout_triangle(st,start-side,end+side*.35,end-side*.35,tint.lightened(.15))

func carrot_frond(st:SurfaceTool,origin:Vector3,dir:Vector3,height:float,spread:float,pairs:int) -> void:
	var axis:=Vector3(-dir.z,0,dir.x)
	var tip:=origin+dir*spread+Vector3.UP*height
	crop_stem(st,origin,tip,.008,Color("#567f31"))
	for i in range(pairs):
		var fraction:=.35+float(i)*.47/float(maxi(1,pairs-1))
		var base:=origin.lerp(tip,fraction)
		var length:=.065*(1.12-fraction)
		for sign_value:float in [-1.0,1.0]:
			var leaf_tip:=base+axis*sign_value*length+dir*.018+Vector3.UP*.037
			crop_leaf(st,base,leaf_tip,.013*(1.20-fraction),Color("#8fbe5b"))
	crop_leaf(st,tip.lerp(origin,.24),tip+Vector3.UP*.026,.012,Color("#a8ce72"))

func make_carrot_crop_mesh(stage:int) -> ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count:int=[2,3,4,5][stage]
	var height:float=[.135,.22,.28,.33][stage]
	var shoulder:float=.042 if stage==3 else 0.0
	if stage==3:
		drop_lathe(st,Vector3.ZERO,PackedVector2Array([Vector2(.070,0),Vector2(.087,.027),Vector2(.063,.052),Vector2(.028,.057)]),PackedColorArray([Color("#b86b27"),Color("#f2983f"),Color("#ffd08a")]),8,1.0,.03)
	for i in range(count):
		var angle:=.31+float(i)*TAU/float(count)
		var dir:=Vector3(cos(angle),0,sin(angle))
		carrot_frond(st,Vector3.UP*shoulder,dir,height-.025*float(i%2)-shoulder,.045+float(stage)*.033,mini(3,stage+1))
	st.generate_normals()
	return st.commit()

func make_potato_crop_mesh(stage:int) -> ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count:int=[2,3,4,5][stage]
	var height:float=[.10,.17,.22,.27][stage]
	var spread:float=[.06,.11,.15,.195][stage]
	for i in range(count):
		var angle:=.48+float(i)*TAU/float(count)
		var dir:=Vector3(cos(angle),0,sin(angle))
		var side:=Vector3(-dir.z,0,dir.x)
		var origin:=Vector3.UP*.015
		var middle:=dir*spread*.55+Vector3.UP*height*.52
		var tip:=dir*spread+Vector3.UP*(height-.022*float(i%2))
		crop_stem(st,origin,middle,.011,Color("#45672f"))
		crop_stem(st,middle,tip,.008,Color("#577c36"))
		if stage>0:
			for sign_value:float in [-1.0,1.0]:
				var leaf_tip:=middle+side*sign_value*spread*.63+dir*.045+Vector3.UP*.045
				crop_leaf(st,middle,leaf_tip,.023+float(stage)*.007,Color("#74a851"),true)
		crop_leaf(st,tip.lerp(middle,.35),tip+dir*.045+Vector3.UP*.045,.028+float(stage)*.006,Color("#9bc56a"),true)
	st.generate_normals()
	return st.commit()

func make_crop_mesh() -> ArrayMesh:
	return make_carrot_crop_mesh(3)

# Wheat heads are made of alternating pointed kernels (two crossed planes
# per kernel), not a rectangular stack of cubes. Four cached meshes show
# seedling, green ear, developing grains and a full ripe ear.
func wheat_kernel(st: SurfaceTool,center: Vector3,axis: Vector3,width: float,half_height: float,tint: Color) -> void:
	var low:=center-Vector3.UP*half_height
	var high:=center+Vector3.UP*half_height
	for side:Vector3 in [axis,Vector3(-axis.z,0,axis.x)]:
		var a:=center-side*width
		var b:=center+side*width
		sprout_triangle(st,low,a,high,tint.darkened(.14))
		sprout_triangle(st,low,high,b,tint.lightened(.12))

func append_wheat_stalk(st: SurfaceTool,origin: Vector3,height: float,stage: int,angle: float) -> void:
	var axis:=Vector3(cos(angle),0,sin(angle))
	var other:=Vector3(-axis.z,0,axis.x)
	var factor:=height/.66
	var straw:=Color("#765832") if stage==3 else Color("#537340")
	var pale_straw:=Color("#dac282") if stage==3 else Color("#a8b56b")
	for side:Vector3 in [axis,other]:
		var a:=origin-side*.012*factor
		var b:=origin+side*.012*factor
		var c:=origin+Vector3.UP*height+side*.008*factor
		var d:=origin+Vector3.UP*height-side*.008*factor
		sprout_triangle(st,a,b,c,straw)
		sprout_triangle(st,a,c,d,pale_straw)
	# Narrow blades point upwards at alternating heights.
	for sign_value:float in [-1.0,1.0]:
		var leaf_base:=origin+Vector3.UP*height*(.23 if sign_value<0 else .37)
		var leaf_tip:=leaf_base+axis*sign_value*.12*factor+Vector3.UP*.14*factor
		var ridge:=leaf_base+axis*sign_value*.055*factor+Vector3.UP*.058*factor
		var side:=other*.026*factor
		sprout_triangle(st,leaf_base,ridge+side,leaf_tip,straw)
		sprout_triangle(st,leaf_base,leaf_tip,ridge-side,pale_straw)
	if stage==0: return
	# An immature ear is short and sparse; mature wheat has four broad,
	# golden pairs plus a pointed tip. Its silhouette conveys readiness
	# without relying on colour alone.
	var pairs:=stage+1
	var tint:=Color("#91a65f") if stage==1 else Color("#c7bb70") if stage==2 else Color("#edc773")
	for i in range(pairs):
		var y:=height-(.23-float(i)*(.16/float(maxi(1,pairs-1))))*factor
		for side_sign:float in [-1.0,1.0]:
			var center:=origin+Vector3.UP*(y+side_sign*.007*factor)+axis*side_sign*.028*factor
			wheat_kernel(st,center,axis,.035*factor,.036*factor,tint if i%2==0 else tint.lightened(.06))
	wheat_kernel(st,origin+Vector3.UP*(height-.032*factor),axis,.021*factor,.032*factor,tint.lightened(.10))

func make_wheat_crop_mesh(stage: int) -> ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Stagger in depth so individual stalks are visible from any side.
	var origins: Array[Vector3]=[Vector3(-.15,0,-.055),Vector3(.015,0,.10),Vector3(.155,0,-.065)]
	var heights: Array[float]=[.27,.47,.57,.65]
	for i in range(3):
		append_wheat_stalk(st,origins[i],heights[stage]-.024*float(i%2),stage,.22+float(i)*TAU/3.0)
	st.generate_normals()
	return st.commit()

func wheat_stage_index(progress: float) -> int:
	if progress>=40.0: return 3
	if progress>=28.0: return 2
	if progress>=12.0: return 1
	return 0

func crop_visual_mesh(seed: int,progress: float) -> ArrayMesh:
	if seed==ITEM_WHEAT_SEED and wheat_stage_meshes.size()==4:
		return wheat_stage_meshes[wheat_stage_index(progress)]
	if seed==ITEM_SEED and carrot_stage_meshes.size()==4:
		return carrot_stage_meshes[wheat_stage_index(progress)]
	if seed==ITEM_POTATO_SEED and potato_stage_meshes.size()==4:
		return potato_stage_meshes[wheat_stage_index(progress)]
	return crop_variant_meshes.get(seed,crop_mesh)

func make_variant_crop_mesh(seed: int) -> ArrayMesh:
	if seed==ITEM_WHEAT_SEED: return make_wheat_crop_mesh(3)
	if seed==ITEM_POTATO_SEED: return make_potato_crop_mesh(3)
	return make_carrot_crop_mesh(3)

func plant_seed(p: Vector3i,kind: int=ITEM_SEED) -> bool:
	if kind not in CROP_SEEDS or stock(kind)<=0 or crop_growth.has(p) or plantings.has(p) or crop_growth.size()>=256 or p.y>=MAX_Y or p.y<=MIN_Y or absi(p.x)>=MAX_X or absi(p.z)>=MAX_Z:
		return false
	if block_at(p)!=AIR or solid_at(p+Vector3i.DOWN)!=FARMLAND:
		hit_text="Use uma enxada para preparar a terra antes de plantar."
		return false
	cover_grass_tuft(p)
	crop_growth[p]=0.0
	crop_kinds[p]=kind
	_selected_hotbar_debit(kind)
	change_stock(kind,-1)
	hit_text=item_name(CROP_FOOD[kind])+" plantado(a)!"
	return true

func remove_crop_node(p: Vector3i) -> void:
	if crop_nodes.has(p):
		crop_nodes[p].queue_free()
		crop_nodes.erase(p)

func harvest_crop(p: Vector3i) -> bool:
	if not crop_growth.has(p): return false
	var ripe:=float(crop_growth[p])>=40.0
	var seed:=int(crop_kinds.get(p,ITEM_SEED))
	var food:=int(CROP_FOOD[seed])
	var trial:=inventory_snapshot()
	trial[seed]=int(trial.get(seed,0))+(2 if ripe else 1)
	if ripe:trial[food]=int(trial.get(food,0))+1
	if not LAN_SESSION.STORE.inventory_layout_fits(trial,slot_items,slot_amounts,backpack_slots):
		hit_text="Inventário cheio! Libere espaço antes da colheita."
		return false
	crop_growth.erase(p)
	crop_kinds.erase(p)
	remove_crop_node(p)
	change_stock(seed,LAN_SESSION.STORE.harvest_seed_yield(seed,ripe))
	if ripe: change_stock(food,1)
	hit_text=("Colheu "+item_name(food).to_lower()+" e sementes!") if ripe else "Recolheu semente."
	hud_update()
	return true

# No inventory space is required to break the soil; detach the crop once,
# dropping exactly the same loot that its current harvest stage would yield.
func drop_detached_crop(p:Vector3i)->void:
	if not crop_growth.has(p):return
	var ripe:=float(crop_growth[p])>=40.0
	var seed:=int(crop_kinds.get(p,ITEM_SEED))
	crop_growth.erase(p)
	crop_kinds.erase(p)
	remove_crop_node(p)
	for kind:int in LAN_SESSION.STORE.harvest_ground_yield(seed,ripe):
		drop_mined(p,kind)

func crop_water_near(p: Vector3i) -> bool:
	for dx in range(-3,4):
		for dz in range(-3,4):
			if absi(dx)+absi(dz)>3: continue
			if block_at(p+Vector3i(dx,-1,dz))==WATER or block_at(p+Vector3i(dx,0,dz))==WATER: return true
	return false

func advance_crops(dt: float) -> void:
	if crop_growth.is_empty(): return
	crop_tick+=dt
	if crop_tick<1.0: return
	var elapsed:=crop_tick
	crop_tick=0.0
	for p: Vector3i in crop_growth.keys():
		if not chunks.has(sector_at(p)):
			remove_crop_node(p)
			continue
		if block_at(p)!=AIR or solid_at(p+Vector3i.DOWN) not in [GRASS,DIRT,FARMLAND]:
			drop_detached_crop(p)
			continue
		if not crop_nodes.has(p):
			var node:=MeshInstance3D.new()
			var visual_seed:=int(crop_kinds.get(p,ITEM_SEED))
			node.mesh=crop_visual_mesh(visual_seed,float(crop_growth[p]))
			node.set_meta("crop_seed_visual",visual_seed)
			node.material_override=crop_material
			node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(node)
			node.position=Vector3(p)+Vector3(.5,.02-(1.0-FARMLAND_HEIGHT if solid_at(p+Vector3i.DOWN)==FARMLAND else 0.0),.5)
			var selection:=StaticBody3D.new()
			selection.collision_layer=4
			selection.collision_mask=0
			selection.set_meta("crop_cell",p)
			var hitbox:=CollisionShape3D.new()
			var shape:=BoxShape3D.new()
			shape.size=Vector3(.56,.68 if int(crop_kinds.get(p,ITEM_SEED))==ITEM_WHEAT_SEED else .38,.56)
			hitbox.shape=shape
			hitbox.position.y=shape.size.y*.5
			selection.add_child(hitbox)
			node.add_child(selection)
			crop_nodes[p]=node
		crop_growth[p]=minf(40.0,float(crop_growth[p])+elapsed*(2.0 if crop_water_near(p) else 1.0))
		var growth:=.40+.60*float(crop_growth[p])/40.0
		var visual:=crop_visual_mesh(int(crop_kinds.get(p,ITEM_SEED)),float(crop_growth[p]))
		if crop_nodes[p].mesh!=visual: crop_nodes[p].mesh=visual
		crop_nodes[p].scale=Vector3.ONE*growth

func eat_carrot() -> bool:
	return eat_crop_food(ITEM_CARROT)

func eat_crop_food(kind: int) -> bool:
	if kind not in EDIBLE_CROPS or stock(kind)<=0 or hunger>=99.9: return false
	if kind==ITEM_VEGETABLE_STEW:
		_reconcile_hotbar()
		var source:=selected if slot_items[selected-1]==kind and slot_amounts[selected-1]>0 else 0
		var result:=LAN_SESSION.STORE.hotbar_container_return(inventory_snapshot(),slot_items,slot_amounts,kind,ITEM_WOOD_BOWL,source)
		if result.is_empty():
			hit_text="Sem espaço para guardar a gamela. Libere um espaço."
			return false
		change_stock(kind,-1)
		change_stock(ITEM_WOOD_BOWL,1)
		_apply_hotbar_layout(result)
	else:
		_selected_hotbar_debit(kind)
		change_stock(kind,-1)
	var nutrition:=40.0 if kind==ITEM_VEGETABLE_STEW else (30.0 if kind==ITEM_BREAD else (16.0 if kind==ITEM_POTATO else 20.0))
	hunger=minf(100.0,hunger+nutrition)
	starving_timer=0.0
	hit_text="Comeu o ensopado; gamela devolvida." if kind==ITEM_VEGETABLE_STEW else "Comeu "+item_name(kind).to_lower()+"."
	begin_food_eating(kind)
	return true

func eat_apple() -> bool:
	if apple_count<=0:
		hit_text="Sem maçãs."
		return false
	if hunger>=99.9:
		hit_text="Fome completa."
		return false
	_selected_hotbar_debit(ITEM_APPLE)
	apple_count-=1
	hunger=minf(100.0,hunger+25.0)
	starving_timer=0.0
	hit_text="Comeu uma maçã."
	begin_food_eating(ITEM_APPLE)
	return true

func advance_decay(dt: float) -> void:
	for i in range(LEAF_DECAY_PER_FRAME):
		var candidate:Variant=lan_next_leaf_decay(dt if i==0 else 0.0)
		if not candidate is Vector3i:continue
		var p:Vector3i=candidate
		changes[p]=AIR
		maybe_drop_apple(p)
		rebuild_around(p)

# Creative authorization is transient and separate from all survival slots.
var creative_mode:=false
var creative_flying:=false
var creative_last_space:=-10000
var creative_kind:=STONE
var creative_selected:=1
var creative_slots:Array[int]=[STONE,AIR,AIR,AIR,AIR,AIR]
var creative_palette:PanelContainer
var creative_grid:GridContainer
var creative_scroll:ScrollContainer
var creative_status:Label
var creative_buttons:Dictionary={}
var creative_anchor:=Vector3.INF

func creative_blocks()->Array:
	return [GRASS,DIRT,STONE,WOOD,LEAVES,PLANKS,COAL_ORE,IRON_ORE,SAND,GLASS,HAY_BLOCK]+SPECIES.EXTRA_FULL_BLOCKS

func creative_catalog_items()->Array:
	var items:Array=[]
	for kind:int in inventory_kinds()+creative_blocks():
		if kind>0 and not items.has(kind):items.append(kind)
	return items

func creative_item_description(kind:int)->String:
	if kind==AIR:return "Mão vazia"
	return item_name(kind)+(" • colocação livre" if kind in creative_blocks() else " • somente catálogo; uso especial ainda não liberado no criativo")

func creative_select_slot(slot:int)->void:
	if not creative_mode or slot<1 or slot>6:return
	creative_selected=slot
	creative_kind=creative_slots[slot-1]
	if is_instance_valid(creative_status):
		creative_status.text="Espaço %d: %s" % [slot,creative_item_description(creative_kind)]
		for kind:int in creative_buttons:
			creative_buttons[kind].set_pressed_no_signal(kind==creative_kind)
	hud_update()

func creative_assign_item(kind:int,slot:int=0)->bool:
	if not creative_mode or kind not in creative_catalog_items()+[AIR]:return false
	var target:=creative_selected if slot==0 else slot
	if target<1 or target>6:return false
	creative_slots[target-1]=kind
	creative_select_slot(target)
	return true

func creative_held_kind()->int:
	return creative_kind if creative_mode else selected_material()

func creative_landing(pos:Vector3,peer_id:int=0)->Vector3:
	var p:=Vector3i(pos.floor())
	for radius in range(4):
		var offsets:Array=[Vector3i.ZERO] if radius==0 else [Vector3i(radius,0,0),Vector3i(-radius,0,0),Vector3i(0,0,radius),Vector3i(0,0,-radius)]
		for offset:Vector3i in offsets:
			for y in range(mini(MAX_Y,p.y),MIN_Y,-1):
				var safe:=lan_admin_teleport_point(Vector3i(p.x,y,p.z)+offset)
				if not safe.is_finite():continue
				if lan_mode and peer_id>0 and lan.hosting and lan.bed_spawn_occupied(safe,peer_id):continue
				return safe
	return safe_spawn()

func set_creative_mode(enabled:bool,landing:Vector3=Vector3.INF)->void:
	if enabled==creative_mode:return
	cancel_mining()
	cancel_food_eating()
	if inventory_open:set_inventory(false)
	if enabled:
		creative_anchor=creative_landing(player.position)
	creative_mode=enabled
	if enabled:
		creative_slots=[STONE,AIR,AIR,AIR,AIR,AIR]
		creative_selected=1
		creative_kind=STONE
	creative_flying=false
	creative_last_space=-10000
	creative_palette_show(false)
	player.velocity=Vector3.ZERO
	fall_tracking=false
	edge_anchor=false
	if not enabled:
		player.position=landing if landing.is_finite() else creative_landing(player.position)
		ensure_near(player.position)
		creative_anchor=Vector3.INF
	hit_text="Modo Criativo: E abre catálogo, Espaço duas vezes voa." if enabled else "Modo Sobrevivência: inventário original preservado."
	hud_update()

func _creative_icon(kind:int)->Control:
	var icon:Control=HOTBAR.new()
	icon.mouse_filter=Control.MOUSE_FILTER_IGNORE
	icon.call("set_atlas",material.albedo_texture)
	icon.call("set_creative_display",true)
	icon.call("set_inventory_icon",kind,1 if kind!=AIR else 0)
	return icon

func _creative_catalog_drag(_pos:Vector2,kind:int,source:Control)->Variant:
	if not creative_mode or not creative_palette.visible or kind not in creative_catalog_items():return null
	var preview:=_creative_icon(kind)
	preview.size=Vector2(76,76)
	source.set_drag_preview(preview)
	return {"creative_item":kind,"creative_source":0}

func _creative_fit_palette()->void:
	if not is_instance_valid(creative_palette):return
	var view:=get_viewport().get_visible_rect().size
	creative_grid.columns=clampi(floori((view.x-70.0)/82.0),4,10)
	var rows:=clampi(floori((view.y-300.0)/80.0),2,5)
	creative_scroll.custom_minimum_size=Vector2(creative_grid.columns*82+20,rows*80)
	creative_palette.reset_size()
	creative_palette.position=Vector2(maxf(0.0,(view.x-creative_palette.size.x)*.5),8)

func creative_palette_show(open:bool)->void:
	if open and not creative_mode:return
	if not is_instance_valid(creative_palette):
		if not open:return
		creative_palette=PanelContainer.new()
		creative_palette.name="CreativePalette"
		hud.get_parent().add_child(creative_palette)
		var box:=VBoxContainer.new()
		creative_palette.add_child(box)
		var title:=Label.new()
		title.text="CRIATIVO • catálogo de itens"
		title.add_theme_font_size_override("font_size",22)
		box.add_child(title)
		var hint:=Label.new()
		hint.text="Clique para escolher · arraste à barra · 1–6: espaço · E: fechar"
		hint.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		box.add_child(hint)
		creative_status=Label.new()
		creative_status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		box.add_child(creative_status)
		creative_scroll=ScrollContainer.new()
		creative_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
		creative_scroll.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_AUTO
		box.add_child(creative_scroll)
		creative_grid=GridContainer.new()
		creative_grid.columns=8
		creative_grid.add_theme_constant_override("h_separation",2)
		creative_grid.add_theme_constant_override("v_separation",2)
		creative_scroll.add_child(creative_grid)
		for kind:int in creative_catalog_items():
			var button:=Button.new()
			button.custom_minimum_size=Vector2(80,78)
			button.toggle_mode=true
			button.focus_mode=Control.FOCUS_NONE
			button.set_meta("creative_kind",kind)
			button.tooltip_text=creative_item_description(kind)
			button.accessibility_name=item_name(kind)
			button.pressed.connect(func():creative_assign_item(kind))
			button.set_drag_forwarding(_creative_catalog_drag.bind(kind,button),Callable(),Callable())
			creative_grid.add_child(button)
			var icon:=_creative_icon(kind)
			button.add_child(icon)
			icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			creative_buttons[kind]=button
		var close:=Button.new()
		close.text="Voltar ao jogo (E)"
		close.pressed.connect(func():creative_palette_show(false))
		box.add_child(close)
		get_viewport().size_changed.connect(_creative_fit_palette)
	creative_palette.visible=open
	if is_instance_valid(hotbar):hotbar.mouse_filter=Control.MOUSE_FILTER_STOP if open else Control.MOUSE_FILTER_IGNORE
	if open:
		cancel_mining()
		Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
		creative_select_slot(creative_selected)
		_creative_fit_palette()
		_creative_fit_palette.call_deferred()
	elif not menu_open and not command_open and not inventory_open:
		Input.mouse_mode=Input.MOUSE_MODE_CAPTURED

func creative_cell_allowed(cell:Vector3i,placing:bool,kind:int)->bool:
	if not LAN_SESSION.STORE.valid_cell(cell.x,cell.y,cell.z):return false
	ensure_dynamic_tree(sector_at(cell))
	var old:=block_at(cell)
	if placing:
		return kind in creative_blocks() and old in [AIR,WATER] and not crop_growth.has(cell) and not lan_has_sapling(cell) and not lava_at(cell)
	if old not in creative_blocks():return false
	# Do not orphan doors, chests, beds, torches, crops or signs.
	var above:=cell+Vector3i.UP
	if crop_growth.has(above) or lan_has_sapling(above) or block_at(above) in STRUCTURE_BLOCKS:return false
	for normal:Vector3i in LAN_SESSION.STORE.TORCH_NORMALS:
		if block_at(cell+normal) in [TORCH,WOOD_SIGN]:return false
	return true

func creative_flight_velocity(direction:Vector3,ascending:bool,descending:bool)->Vector3:
	return Vector3(direction.x*7.0,6.0*(int(ascending)-int(descending)),direction.z*7.0)

# Water has no solid collider. Sample the actual wet volume on the
# camera ray, capped by the first solid hit. Skip the player's own
# body while submerged, but never search through a solid wall.
func creative_water_target(origin:Vector3,direction:Vector3,max_distance:float)->Variant:
	if not origin.is_finite() or not direction.is_finite() or direction.length_squared()<.001 or not is_finite(max_distance):return null
	var dir:=direction.normalized()
	var limit:=clampf(max_distance,0.0,5.0)
	for i in range(1,ceili(limit/.05)+1):
		var pos:=origin+dir*minf(float(i)*.05,limit)
		var cell:=Vector3i(pos.floor())
		if solid_at(cell)!=AIR:break
		if block_at(cell)!=WATER or not in_water(pos):continue
		if not LAN_SESSION.STORE.valid_cell(cell.x,cell.y,cell.z):continue
		if is_instance_valid(player):
			# Guest placement has a small network safety envelope on the host.
			# Avoid repeatedly targeting a near-body water cell that will be rejected.
			var pad:=.24 if lan_mode and is_instance_valid(lan) and not lan.hosting else 0.0
			if AABB(Vector3(cell),Vector3.ONE).intersects(LAN_SESSION.placement_body_box(player.position,pad)):continue
		if creative_cell_allowed(cell,true,creative_kind):return cell
	return null

func creative_click(placing:bool)->void:
	if placing and creative_kind not in creative_blocks():
		hit_text=creative_item_description(creative_kind)
		hud_update()
		return
	var eye:=camera.global_position
	var direction:Vector3=-camera.global_transform.basis.z
	var ray:=PhysicsRayQueryParameters3D.create(eye,eye+direction*5.,1,[player.get_rid()])
	var hit:=get_world_3d().direct_space_state.intersect_ray(ray)
	var water_cell:Variant=null
	if placing:
		var limit:=5.0 if hit.is_empty() else eye.distance_to(hit.position)
		water_cell=creative_water_target(eye,direction,limit)
	var cell:Vector3i
	if water_cell is Vector3i:cell=water_cell
	elif not hit.is_empty():
		var point:Vector3=hit.position+hit.normal*(.015 if placing else -.015)
		cell=Vector3i(point.floor())
	else:return
	if lan_mode:lan.request_creative_edit(cell,placing,creative_kind)
	else:creative_solo_edit(cell,placing,creative_kind)

func creative_solo_edit(cell:Vector3i,placing:bool,kind:int)->bool:
	if not creative_mode or not creative_cell_allowed(cell,placing,kind):return false
	if (Vector3(cell)+Vector3.ONE*.5).distance_to(player.position+Vector3.UP*.8)>6.:return false
	if placing and (LAN_SESSION.placement_overlaps_player(cell,player.position) or lan_mob_occupies(cell)):return false
	var old:=block_at(cell)
	if placing:lan_displace_water_source(cell) # Same natural/custom source semantics as survival.
	changes[cell]=kind if placing else AIR
	if not placing:play_break_sfx(old,cell)
	rebuild_around(cell)
	hud_update()
	return true

func selected_material() -> int:
	return slot_items[selected-1] if slot_amounts[selected-1]>0 and stock(slot_items[selected-1])>0 else AIR

func water_at_overlay(p:Vector3i)->bool:
	var kind:=block_at(p)
	return kind==WATER or (kind==RABBIT_RUG and (flooded.has(p) or (terrain_generation==9 and distributed_baseline_water(p))))

func natural_lava_cell(p:Vector3i)->bool:
	return terrain_generation in [11,12] and has_method("inferno_lava_cell") and bool(call("inferno_lava_cell",p))

func lava_at(p:Vector3i)->bool:
	return natural_lava_cell(p) and solid_at(p)==AIR and int(changes.get(p,AIR))!=RABBIT_RUG

func in_lava(pos:Vector3)->bool:
	if terrain_generation not in [11,12]:return false
	var p:=Vector3i(floori(pos.x),floori(pos.y),floori(pos.z))
	return lava_at(p) and (lava_at(p+Vector3i.UP) or pos.y-float(p.y)<=.88)

# Test the real body span, not only the camera. A foot or shoulder tapping a
# lava edge is contact; standing on a solid bridge is not.
func lava_contact(feet:Vector3)->bool:
	if terrain_generation not in [11,12] or not feet.is_finite():return false
	for h:float in [.07,.76,1.35]:
		var center:=feet+Vector3.UP*h
		for side:Vector3 in [Vector3.ZERO,Vector3(.23,0,0),Vector3(-.23,0,0),Vector3(0,0,.23),Vector3(0,0,-.23)]:
			if in_lava(center+side):return true
	return false

func advance_lava_hazard(dt:float)->void:
	if lan_mode or terrain_generation not in [11,12] or not is_instance_valid(player):return
	var result:=INFERNO_MOBS.burn_step(lava_elapsed,dt,lava_contact(player.position))
	lava_elapsed=result.x
	if int(result.y)>0:apply_damage(int(result.y),"Lava")

func in_water(pos: Vector3) -> bool:
	var p := Vector3i(floori(pos.x),floori(pos.y),floori(pos.z))
	return water_at_overlay(p) and (water_at_overlay(p+Vector3i.UP) or pos.y-float(p.y)<=surface_height(p))

# Remote underground generation: preserve the original spawn region and every saved edit.
func deep_cavern(p: Vector3i,top: int) -> bool:
	if terrain_generation==0: return false
	if terrain_generation in [2,3,4,5,6,7,8,9,10]:
		if p.y<CAVERN_GENERATOR.MIN_AIR_Y or p.y>CAVERN_GENERATOR.MAX_AIR_Y or p.y>top-4 or (absi(p.x)<32 and absi(p.z)<32): return false
		var key:=Vector3i(p.x,top,p.z)
		if not cavern_mask_cache.has(key):
			if cavern_mask_cache.size()>=CAVERN_CACHE_LIMIT: cavern_mask_cache.clear()
			var tile:=CAVERN_GENERATOR.tile_at(p.x,p.z)
			if not cavern_tile_cache.has(tile):
				if cavern_tile_cache.size()>=CAVERN_TILE_CACHE_LIMIT: cavern_tile_cache.clear()
				cavern_tile_cache[tile]=CAVERN_GENERATOR.describe_tile(tile,variant_seed())
			cavern_mask_cache[key]=CAVERN_GENERATOR.column_mask_for_tile(p.x,p.z,top,cavern_tile_cache[tile],variant_seed())
		return CAVERN_GENERATOR.contains(int(cavern_mask_cache[key]),p.y)
	if (absi(p.x)<32 and absi(p.z)<32) or p.y<-10 or p.y>-7 or p.y>top-4: return false
	var cx:=posmod(p.x,40)
	var cz:=posmod(p.z,40)
	var dx:=cx-20
	var dz:=cz-20
	var tunnel_x:=absi(cz-20-roundi(sin(float(p.x)*.14)*4.0))<=1
	var tunnel_z:=absi(cx-20-roundi(cos(float(p.z)*.14)*4.0))<=1
	var chamber:=dx*dx+dz*dz<=36
	return tunnel_x or tunnel_z or chamber

func underground_kind(p: Vector3i,top: int) -> int:
	if (absi(p.x)<32 and absi(p.z)<32) or p.y>-3: return STONE
	if deep_cavern(p,top): return AIR
	var seam:=Vector3i(floori(float(p.x)*.5),floori(float(p.y)*.5),floori(float(p.z)*.5))
	var mineral:=absi(hash(seam) if terrain_generation not in [5,6,7,8,9,10] else hash(seam+Vector3i(posmod(terrain_seed,100003),posmod(terrain_seed>>8,100003),posmod(terrain_seed>>16,100003))))%100
	var coal_limit:=3
	var iron_limit:=5
	if world_biomes:
		match biome_at(p.x,p.z):
			2: coal_limit=5; iron_limit=9
			3: coal_limit=4; iron_limit=6
			4: coal_limit=2; iron_limit=6
	if mineral<coal_limit:
		return COAL_ORE if terrain_generation==1 or CAVERN_GENERATOR.keep_ore(seam,variant_seed()) else STONE
	if p.y<=-5 and mineral<iron_limit:
		return IRON_ORE if terrain_generation==1 or CAVERN_GENERATOR.keep_ore(seam,variant_seed()) else STONE
	return STONE

func solid_at(p: Vector3i) -> int:
	if terrain_generation==0: return AIR # no walkable gameplay until host descriptor
	if p.x<MIN_X or p.x>=MAX_X or p.z<MIN_Z or p.z>=MAX_Z or p.y<MIN_Y or p.y>MAX_Y:
		return AIR
	if terrain_generation in [11,12] and p.y in [MIN_Y,MAX_Y]:return BEDROCK
	if changes.has(p):
		var edited:=int(changes[p])
		return AIR if edited==RABBIT_RUG else edited
	if feature_blocks.has(p):
		return int(feature_blocks[p])
	if terrain_generation in [11,12]:
		var k:=INFERNO.block_for_column(p.x,p.y,p.z,terrain_seed,inferno_column(p.x,p.z))
		return AIR if k in [INFERNO.WATER,INFERNO.LAVA] else k
	if p.y==MIN_Y:
		return BEDROCK
	var top := height_at(p.x,p.z)
	if terrain_generation in [4,5,6,7,8,9,10]:
		var structure:=village_kind_at(p,top)
		if structure!=AIR: return structure
	if p.y>top:
		return AIR
	if terrain_generation in [4,5,6,7,8,9,10] and p.y>=top-2:
		if biome_water_beds.has(Vector2i(p.x,p.z)) or (terrain_generation in [9,10] and distributed_water.bed(Vector2i(p.x,p.z))<99): return DIRT
		var material_kind:int=BIOME_V4.surface_kind(p.x,p.z,top,variant_seed())
		if terrain_generation in [7,8,9,10] and p.y==top and material_kind==STONE and natural_tree_site_v3(Vector2i(p.x,p.z),top):return DIRT
		if material_kind in [SAND,STONE]: return material_kind
	if terrain_generation==3 and p.y>=top-2:
		var region:=biome_at(p.x,p.z)
		if region==3: return SAND
		if biome_water_beds.has(Vector2i(p.x,p.z)): return DIRT
		if region==2 and (top>=4 or p.y<top): return STONE
	if p.y==top:
		return GRASS
	if p.y>=top-3:
		return DIRT
	return underground_kind(p,top)

func block_at(p: Vector3i) -> int:
	var solid := solid_at(p)
	if solid==AIR:
		if int(changes.get(p,AIR))==RABBIT_RUG:return RABBIT_RUG
		if natural_lava_cell(p):return LAVA
		if flooded.has(p) or (terrain_generation in [9,10] and distributed_baseline_water(p)):return WATER
		if terrain_generation in [11,12] and is_natural_water_source(p):return WATER
	return solid

func surface_height(p: Vector3i) -> float:
	var level_value:=int(water_level.get(p,0))
	if terrain_generation==9 and not flooded.has(p):
		var natural_cost:=distributed_inactive_cost(p)
		if natural_cost>=0:level_value=natural_cost
	return maxf(.02,maxf(.26,.9-float(level_value)*.09)*float(draining.get(p,1.0)))

# Geometry predicate remains true when the cell was drained by a bucket.
func natural_water_source_cell(p: Vector3i) -> bool:
	if terrain_generation in [11,12]:return INFERNO.spring_source(p,variant_seed())
	if terrain_generation in [9,10] and distributed_water.natural_source(p):return true
	if terrain_generation in [6,7,8] and biome_water_levels.has(Vector2i(p.x,p.z)):
		return p.y==int(biome_water_levels[Vector2i(p.x,p.z)]) and height_at(p.x,p.z)<p.y
	if p.y!=0 or height_at(p.x,p.z)>=0: return false
	return Vector2(p.x-POND.x,p.z-POND.y).length()<4.8 or (terrain_generation in [3,4,5,6,7,8,9,10] and biome_water_beds.has(Vector2i(p.x,p.z)))

func is_natural_water_source(p: Vector3i) -> bool:
	return natural_water_source_cell(p) and not removed_water_sources.has(p)

func water_region(p: Vector3i) -> bool:
	if p.y<=MIN_Y or p.y>MAX_Y: return false
	if terrain_generation in [11,12]:
		if inferno_lava_cell(p):return false
		var c:=inferno_column(p.x,p.z)
		if c.w==INFERNO.WATER and p.y<=INFERNO.SPRING_Y:return true
		return p.y<=int(custom_water_columns.get(Vector2i(p.x,p.z),MIN_Y))
	if p.y<=0 and maxi(absi(p.x-POND.x),absi(p.z-POND.y))<=WATER_RANGE: return true
	if terrain_generation in [9,10] and p.y<=distributed_water.region_level(Vector2i(p.x,p.z)):return true
	if terrain_generation in [3,4,5,6,7,8,9,10] and biome_water_regions.has(Vector2i(p.x,p.z)):
		if p.y<=(int(biome_water_regions[Vector2i(p.x,p.z)]) if terrain_generation in [6,7,8] else 0):return true
	return p.y<=int(custom_water_columns.get(Vector2i(p.x,p.z),MIN_Y))

func prepare_water_columns() -> void:
	custom_water_columns.clear()
	for p: Vector3i in custom_water_sources:
		for z in range(p.z-FLOW_REACH,p.z+FLOW_REACH+1):
			for x in range(p.x-FLOW_REACH,p.x+FLOW_REACH+1):
				var key:=Vector2i(x,z)
				custom_water_columns[key]=maxi(int(custom_water_columns.get(key,MIN_Y)),p.y)

func bucket_opposite(kind: int) -> int:
	return {ITEM_BUCKET:ITEM_WATER_BUCKET,ITEM_WATER_BUCKET:ITEM_BUCKET,ITEM_IRON_BUCKET:ITEM_IRON_WATER_BUCKET,ITEM_IRON_WATER_BUCKET:ITEM_IRON_BUCKET}.get(kind,AIR)

func bucket_is_empty(kind: int) -> bool:
	return kind in [ITEM_BUCKET,ITEM_IRON_BUCKET]

func bucket_available_source(p: Vector3i) -> bool:
	return solid_at(p)==AIR and (custom_water_sources.has(p) or is_natural_water_source(p) or renewable_water_sources.has(p))

func water_grass_edit_allowed(p: Vector3i) -> bool:
	return not lan_mode or changes.has(p) or changes.size()<LAN_SESSION.MAX_EDITS

func refresh_bucket_water() -> void:
	var dirty: Dictionary={}
	recompute_water(dirty)
	# A source edit commits the same underlying dirt conversion on both LAN
	# peers even if their gradual visual water animations tick at different FPS.
	if lan_mode:
		var terrain_dirty: Dictionary={}
		for p: Vector3i in water_target:
			var below:=p+Vector3i.DOWN
			if solid_at(below)==GRASS and water_grass_edit_allowed(below):
				changes[below]=DIRT
				terrain_dirty[sector_at(below)]=true
		for key: Vector2i in terrain_dirty:
			if chunks.has(key): build_sector(key)
	for key: Vector2i in dirty:
		if chunks.has(key): build_water_sector(key)

# Mutates only terrain sources. Inventory conversion is performed separately,
# on the solo player or by the authoritative LAN session after all checks.
func bucket_water_edit(p: Vector3i,collect: bool) -> bool:
	if p.y<=MIN_Y or p.y>MAX_Y or p.x<MIN_X or p.x>=MAX_X or p.z<MIN_Z or p.z>=MAX_Z or solid_at(p)!=AIR: return false
	if inferno_lava_cell(p):return false
	if collect:
		if not bucket_available_source(p) or (not lan_mode and not water_at_overlay(p)): return false
		if custom_water_sources.has(p): custom_water_sources.erase(p)
		elif is_natural_water_source(p):
			if terrain_generation in [9,10] and removed_water_sources.size()>=DISTRIBUTED_WATER.REMOVED_LIMIT:return false
			if terrain_generation in [11,12] and removed_water_sources.size()>=INFERNO.REMOVED_LIMIT:return false
			removed_water_sources[p]=true
		elif renewable_water_sources.has(p): return true # original renewable-water rule
		else: return false
	else:
		if bucket_available_source(p): return true # pour into existing source
		if custom_water_sources.size()>=LAN_SESSION.STORE.MAX_WATER_SOURCES:
			return block_at(p)==WATER if not lan_mode else water_target.has(p)
		custom_water_sources[p]=true
	refresh_bucket_water()
	return true

func bucket_slot_result(old_kind:int,new_kind:int)->void:
	play_game_sfx("water_scoop" if bucket_is_empty(old_kind) else "water_pour")
	hit_text="Balde quebrou após usar a água." if new_kind==AIR else ("Balde cheio!" if bucket_is_empty(old_kind) else "Água colocada!")
	hud_update()

func solo_bucket_convert(kind: int) -> void:
	var offset:=_selected_tool_index(kind)
	var source:=selected if slot_items[selected-1]==kind and slot_amounts[selected-1]>0 else 0
	var old_items:=equipment_items(kind)
	if offset>=old_items.size():return
	var uses:=int(old_items.pop_at(offset))
	var next:=bucket_opposite(kind)
	if not bucket_is_empty(kind): uses-=1
	if source>0:
		slot_items[source-1]=AIR
		slot_amounts[source-1]=0
	if uses>0:
		if source>0:
			slot_items[source-1]=next
			slot_amounts[source-1]=1
			var order:=LAN_SESSION.STORE.hotbar_tool_index(slot_items,source,next)
			equipment_items(next).insert(order,uses)
		else:grant_tool(next,uses)
	hit_text="Balde quebrou após usar a água." if uses<=0 else ("Balde cheio!" if bucket_is_empty(kind) else "Água colocada!")
	hud_update()

func collect_water(p: Vector3i,kind: int=ITEM_BUCKET) -> bool:
	if not bucket_is_empty(kind) or stock(kind)<=0: return false
	if lan_mode:
		if is_instance_valid(lan): lan.request_bucket(p,kind)
		return is_instance_valid(lan)
	if not bucket_water_edit(p,true):
		hit_text="Mire numa fonte de água, não na corrente."
		return false
	solo_bucket_convert(kind)
	play_game_sfx("water_scoop",Vector3(p)+Vector3.ONE*.5)
	return true

func empty_water_bucket(kind: int=ITEM_WATER_BUCKET) -> void:
	if not lan_mode and kind in [ITEM_WATER_BUCKET,ITEM_IRON_WATER_BUCKET] and stock(kind)>0: solo_bucket_convert(kind)

func place_water(p: Vector3i,kind: int=ITEM_WATER_BUCKET) -> bool:
	if kind not in [ITEM_WATER_BUCKET,ITEM_IRON_WATER_BUCKET] or stock(kind)<=0: return false
	if lan_mode:
		if is_instance_valid(lan): lan.request_bucket(p,kind)
		return is_instance_valid(lan)
	if not bucket_water_edit(p,false): return false
	solo_bucket_convert(kind)
	play_game_sfx("water_pour",Vector3(p)+Vector3.ONE*.5)
	return true

func pour_water_in_view(kind: int=ITEM_WATER_BUCKET) -> bool:
	var origin:=camera.global_position
	var direction: Vector3=-camera.global_transform.basis.z
	for i in range(1,101):
		var pos:=origin+direction*(float(i)*.05)
		var p:=Vector3i(floori(pos.x),floori(pos.y),floori(pos.z))
		if solid_at(p)!=AIR: break
		if water_at_overlay(p) and in_water(pos): return place_water(p,kind)
	return false

func pick_water_in_view(kind: int=ITEM_BUCKET) -> bool:
	var origin:=camera.global_position
	var direction: Vector3=-camera.global_transform.basis.z
	for i in range(1,101):
		var pos:=origin+direction*(float(i)*.05)
		var p:=Vector3i(floori(pos.x),floori(pos.y),floori(pos.z))
		if solid_at(p)!=AIR: break
		if water_at_overlay(p) and bucket_available_source(p): return collect_water(p,kind)
	hit_text="Mire numa fonte de água próxima."
	return false

func lan_water_rows() -> Array:
	var custom: Array=[]
	var removed: Array=[]
	for p: Vector3i in custom_water_sources: custom.append([p.x,p.y,p.z])
	for p: Vector3i in removed_water_sources: removed.append([p.x,p.y,p.z])
	return [custom,removed]

func lan_apply_water_rows(custom: Array,removed: Array,refresh: bool) -> void:
	custom_water_sources.clear()
	removed_water_sources.clear()
	for row in custom: custom_water_sources[Vector3i(int(row[0]),int(row[1]),int(row[2]))]=true
	for row in removed: removed_water_sources[Vector3i(int(row[0]),int(row[1]),int(row[2]))]=true
	if refresh: refresh_bucket_water()

func lan_displace_water_source(p: Vector3i) -> void:
	# A natural source is latent while occupied by a solid. Only the bucket
	# intentionally removes it. Existing bucket-removal markers are preserved.
	if custom_water_sources.has(p): custom_water_sources.erase(p)

func lan_bucket_reachable(from: Vector3,cell: Vector3i) -> bool:
	var center:=Vector3(cell)+Vector3.ONE*.5
	if from.distance_to(center)>6.0: return false
	var steps:=maxi(1,ceili(from.distance_to(center)*10.0))
	var tested_sectors: Dictionary={}
	for i in range(1,steps):
		var p:=from.lerp(center,float(i)/float(steps))
		var sample:=Vector3i(floori(p.x),floori(p.y),floori(p.z))
		var sector:=sector_at(sample)
		if not tested_sectors.has(sector):
			ensure_dynamic_tree(sector)
			tested_sectors[sector]=true
		if sample!=cell and solid_at(sample)!=AIR: return false
	return true


# Local collision/mesh ring and remote player interaction regions only.
# Natural water outside this bounded set is not stepped or retained in RAM.
func _distributed_keys()->Dictionary:
	var keys:Dictionary={}
	var center:=Vector2i.ZERO
	if stream_center.x<999000:center=stream_center*SIZE+Vector2i(SIZE/2,SIZE/2)
	elif is_instance_valid(player):center=Vector2i(floori(player.position.x),floori(player.position.z))
	_distributed_add_keys(keys,center,(STREAM_RADIUS+1)*SIZE)
	if lan_mode and is_instance_valid(lan) and bool(lan.get("hosting")):
		for id:int in lan.positions:
			if id==1:continue
			var feet:Vector3=lan.positions[id]
			_distributed_add_keys(keys,Vector2i(floori(feet.x),floori(feet.z)),8)
	for source:Vector3i in custom_water_sources:
		var p:=Vector2i(source.x,source.z)
		# Natural waters cannot cross the macroregion margin; custom flow
		# itself remains the same bounded FLOW_REACH engine at all positions.
		var key:=DISTRIBUTED_WATER.key_for(p)
		if not distributed_water.geometry(key)["levels"].is_empty():keys[key]=true
	return keys

func _distributed_add_keys(keys:Dictionary,center:Vector2i,radius:int)->void:
	var lo:=DISTRIBUTED_WATER.key_for(center-Vector2i.ONE*radius)
	var hi:=DISTRIBUTED_WATER.key_for(center+Vector2i.ONE*radius)
	for z in range(lo.y,hi.y+1):
		for x in range(lo.x,hi.x+1):keys[Vector2i(x,z)]=true

func distributed_baseline_water(p:Vector3i)->bool:
	return distributed_inactive_cost(p)>=0

func distributed_primary(p:Vector3i)->bool:
	return solid_at(p)==AIR and (custom_water_sources.has(p) or is_natural_water_source(p))

# Exact static final-flow query outside the active simulation footprint.
# Reverse the existing bounded flood edges (up costs zero, horizontal costs
# one), including its two-primary renewable rule. This is lazy and stateless:
# edits/removed sources remain correct without storing distant water cells.
func distributed_inactive_cost(p:Vector3i)->int:
	var column:=Vector2i(p.x,p.z)
	if distributed_active.has(DISTRIBUTED_WATER.key_for(column)) or p.y>distributed_water.region_level(column) or p.y<=MIN_Y or solid_at(p)!=AIR:return -1
	var top:int=distributed_water.level(column)
	if top>=p.y and distributed_primary(Vector3i(p.x,top,p.z)):
		var clear:=true
		for y in range(p.y+1,top):
			if solid_at(Vector3i(p.x,y,p.z))!=AIR:clear=false;break
		if clear:return 0
	var directions:Array[Vector3i]=[Vector3i.LEFT,Vector3i.RIGHT,Vector3i.FORWARD,Vector3i.BACK]
	var costs:Dictionary={p:0}
	var queue:Array[Vector3i]=[p]
	var best:=FLOW_REACH+1
	var index:=0
	while index<queue.size():
		var q:=queue[index]
		index+=1
		var cost:=int(costs[q])
		if cost>=best:continue
		if distributed_primary(q):
			best=cost
			continue
		if solid_at(q+Vector3i.DOWN)!=AIR:
			var adjacent:=0
			for d:Vector3i in directions:
				if distributed_primary(q+d):adjacent+=1
			if adjacent>=2:
				best=cost
				continue
		for d:Vector3i in [Vector3i.UP,Vector3i.LEFT,Vector3i.RIGHT,Vector3i.FORWARD,Vector3i.BACK]:
			var next:=q+d
			var next_cost:=cost+(0 if d.y>0 else 1)
			if next_cost<=FLOW_REACH and next_cost<best and next_cost<int(costs.get(next,999)) and water_region(next) and solid_at(next)==AIR:
				costs[next]=next_cost
				queue.append(next)
	return best if best<=FLOW_REACH else -1

func refresh_distributed_water()->void:
	if terrain_generation not in [9,10]:return
	var next:=_distributed_keys()
	if next==distributed_active:return
	var old:=flooded_by_sector.duplicate()
	distributed_active=next
	recompute_water({},true)
	# Unloaded waterways do not animate draining across the world. Existing
	# active water meshes only rebuild when their cells actually changed.
	for key:Vector2i in chunks:
		if sector_distance_from(key,stream_center)<=STREAM_RADIUS and old.get(key,{})!=flooded_by_sector.get(key,{}):build_water_sector(key)

func _inferno_add_regions(keys:Dictionary,center:Vector2i,radius:int)->void:
	var lo:=INFERNO.region_for(center.x-radius,center.y-radius)
	var hi:=INFERNO.region_for(center.x+radius,center.y+radius)
	for z:int in range(lo.y,hi.y+1):
		for x:int in range(lo.x,hi.x+1):keys[Vector2i(x,z)]=true

func _inferno_active_regions()->Dictionary:
	var keys:Dictionary={}
	var center:=Vector2i.ZERO
	if stream_center.x<999000:center=stream_center*SIZE+Vector2i(SIZE/2,SIZE/2)
	elif is_instance_valid(player):center=Vector2i(floori(player.position.x),floori(player.position.z))
	_inferno_add_regions(keys,center,(STREAM_RADIUS+1)*SIZE)
	if lan_mode and is_instance_valid(lan) and bool(lan.get("hosting")):
		for id:int in lan.positions:
			if id==1:continue
			var feet:Vector3=lan.positions[id]
			_inferno_add_regions(keys,Vector2i(floori(feet.x),floori(feet.z)),8)
	for source:Vector3i in custom_water_sources:
		keys[INFERNO.region_for(source.x,source.z)]=true
	return keys

func refresh_inferno_water()->void:
	if terrain_generation not in [11,12]:return
	var next:=_inferno_active_regions()
	if next==inferno_spring_regions:return
	var old:=flooded_by_sector.duplicate()
	inferno_spring_regions=next
	recompute_water({},true)
	for key:Vector2i in chunks:
		if old.get(key,{})!=flooded_by_sector.get(key,{}):build_water_sector(key)

func recompute_water(dirty: Dictionary, instant: bool=false) -> void:
	if terrain_generation in [9,10]:distributed_active=_distributed_keys()
	if terrain_generation in [11,12]:inferno_spring_regions=_inferno_active_regions()
	prepare_water_columns()
	var next_water: Dictionary = {}
	var levels: Dictionary = {}
	var queue: Array[Vector3i] = []
	# Fixed sources are the original lake; solids can displace sources.
	for z in range(POND.y-4,POND.y+5):
		for x in range(POND.x-4,POND.x+5):
			var p:=Vector3i(x,0,z)
			if is_natural_water_source(p) and solid_at(p)==AIR:
				next_water[p]=true
				levels[p]=0
				queue.append(p)
	if terrain_generation in [3,4,5,6,7,8]:
		for key:Vector2i in biome_water_beds:
			var p:=Vector3i(key.x,int(biome_water_levels.get(key,0)),key.y)
			if is_natural_water_source(p) and solid_at(p)==AIR:
				next_water[p]=true
				levels[p]=0
				queue.append(p)
	if terrain_generation in [9,10]:
		for region:Vector2i in distributed_active:
			var plan:Dictionary=distributed_water.geometry(region)
			for column:Vector2i in plan["levels"]:
				var p:=Vector3i(column.x,int(plan["levels"][column]),column.y)
				if not removed_water_sources.has(p) and solid_at(p)==AIR:
					next_water[p]=true
					levels[p]=0
					queue.append(p)
	if terrain_generation in [11,12]:
		for region:Vector2i in inferno_spring_regions:
			for p:Vector3i in INFERNO.spring_cells(region,terrain_seed):
				if is_natural_water_source(p) and solid_at(p)==AIR:
					next_water[p]=true
					levels[p]=0
					queue.append(p)
	for p: Vector3i in custom_water_sources:
		if solid_at(p)==AIR and not inferno_lava_cell(p):
			next_water[p]=true
			levels[p]=0
			queue.append(p)
	# Generate only from two original sources at the same height, never from flowing water.
	renewable_water_sources.clear()
	var primary:=next_water.duplicate()
	var candidates: Dictionary={}
	var horizontal: Array[Vector3i]=[Vector3i.RIGHT,Vector3i.LEFT,Vector3i.FORWARD,Vector3i.BACK]
	for source: Vector3i in primary:
		for direction in horizontal:
			var q:=source+direction
			if not primary.has(q) and solid_at(q)==AIR and solid_at(q+Vector3i.DOWN)!=AIR and water_region(q):
				candidates[q]=true
	for q: Vector3i in candidates:
		var adjacent:=0
		for direction in horizontal:
			if primary.has(q+direction): adjacent+=1
		if adjacent>=2:
			renewable_water_sources[q]=true
			next_water[q]=true
			levels[q]=0
			queue.append(q)
	var i := 0
	while i<queue.size():
		var p: Vector3i=queue[i]
		i+=1
		for direction: Vector3i in [Vector3i.DOWN,Vector3i.LEFT,Vector3i.RIGHT,Vector3i.FORWARD,Vector3i.BACK]:
			var q := p+direction
			var cost: int=int(levels[p])+(0 if direction.y<0 else 1)
			if cost<=FLOW_REACH and water_region(q) and cost<int(levels.get(q,999)) and solid_at(q)==AIR:
				next_water[q]=true
				levels[q]=cost
				queue.append(q)
	water_target=next_water
	target_levels=levels
	pending_fill.clear()
	if instant:
		draining.clear()
		flooded=next_water.duplicate()
		rebuild_flooded_index()
		water_level=levels.duplicate()
		for p: Vector3i in flooded:
			var below:=p+Vector3i.DOWN
			if solid_at(below)==GRASS and water_grass_edit_allowed(below): changes[below]=DIRT
		return
	var retained: Dictionary={}
	for p: Vector3i in flooded:
		if next_water.has(p):
			retained[p]=true
			if int(water_level.get(p,0))!=int(levels[p]) or draining.has(p): mark_water_mesh_neighbors(dirty,p)
			draining.erase(p)
			water_level[p]=levels[p]
		elif solid_at(p)==AIR:
			# Disconnected water recedes from its exposed top instead of vanishing.
			retained[p]=true
			if not draining.has(p): draining[p]=1.0
		else:
			mark_water_mesh_neighbors(dirty,p)
			draining.erase(p)
			water_level.erase(p)
	flooded=retained
	rebuild_flooded_index()
	var queued: Dictionary={}
	# Breadth-first order creates an advancing water front instead of a sudden fill.
	for p: Vector3i in queue:
		if not flooded.has(p) and not queued.has(p):
			queued[p]=true
			pending_fill.append(p)
	water_timer=0.0

func advance_water(dt: float) -> void:
	if not performance_logger.enabled:
		_perf_advance_water(dt)
		return
	var started:=Time.get_ticks_usec()
	_perf_advance_water(dt)
	performance_logger.record_work("water",Time.get_ticks_usec()-started)

func _perf_advance_water(dt: float) -> void:
	if pending_fill.is_empty() and draining.is_empty(): return
	water_timer+=dt
	if water_timer<.18: return
	water_timer=0.0
	var dirty: Dictionary={}
	var terrain_dirty: Dictionary={}
	for i in range(3):
		if pending_fill.is_empty(): break
		var p: Vector3i=pending_fill.pop_front()
		if water_target.has(p) and solid_at(p)==AIR:
			flooded[p]=true
			index_flooded_cell(p)
			water_level[p]=target_levels.get(p,0)
			var below:=p+Vector3i.DOWN
			if solid_at(below)==GRASS and water_grass_edit_allowed(below):
				changes[below]=DIRT
				terrain_dirty[sector_at(below)]=true
			dirty[sector_at(p)]=true
			for n: Vector3i in [Vector3i.LEFT,Vector3i.RIGHT,Vector3i.FORWARD,Vector3i.BACK]:
				dirty[sector_at(p+n)]=true
	var exposed_drains: Array[Vector3i]=[]
	for p: Vector3i in draining.keys():
		if not water_at_overlay(p+Vector3i.UP): exposed_drains.append(p)
	for p: Vector3i in exposed_drains:
		var progress := float(draining[p])-.075
		if progress<=0.0:
			draining.erase(p)
			flooded.erase(p)
			unindex_flooded_cell(p)
			water_level.erase(p)
			if not lan_mode: grass_after_edit(p)
			elif is_instance_valid(lan) and lan.hosting: lan_queue_grass_after_edit(p)
		else: draining[p]=progress
		dirty[sector_at(p)]=true
		for n: Vector3i in [Vector3i.LEFT,Vector3i.RIGHT,Vector3i.FORWARD,Vector3i.BACK]:
			dirty[sector_at(p+n)]=true
	for key: Vector2i in dirty:
		if chunks.has(key):
			if terrain_dirty.has(key): build_sector(key)
			else: build_water_sector(key)

func sector_at(p: Vector3i) -> Vector2i:
	return Vector2i(floori(float(p.x)/SIZE),floori(float(p.z)/SIZE))

func sector_body(key: Vector2i) -> StaticBody3D:
	var body: StaticBody3D
	if chunks.has(key):
		body = chunks[key]
	else:
		body = StaticBody3D.new()
		body.name = "Chunk_%d_%d" % [key.x,key.y]
		add_child(body)
		var shape := CollisionShape3D.new()
		shape.name = "Collision"
		body.add_child(shape)
		var node := MeshInstance3D.new()
		node.name = "Mesh"
		node.material_override = null
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		body.add_child(node)
		chunks[key] = body
	body.visible=sector_visible_locally(key)
	return body

func voxel_texture_kind(kind: int,n: Vector3i) -> int:
	if kind in SPECIES.EXTRA_FULL_BLOCKS:return SPECIES.tile(kind,n.y!=0)
	match kind:
		FARMLAND:return DIRT
		SAND: return 13
		HAY_BLOCK: return 14
		COAL_ORE: return 11
		IRON_ORE: return 12
		WOOD: return 6
		LEAVES: return 7
		PLANKS: return 8
		WORKBENCH: return 10 if n.y>0 else (8 if n.y<0 else 9)
		GRASS: return DIRT if n.y<0 else (5 if n.y==0 else GRASS)
	return kind

func structure_box(st: SurfaceTool,p: Vector3i,lo: Vector3,hi: Vector3,tile: int,turn: int=0,tint: Color=Color.WHITE,local_transform: Transform3D=Transform3D.IDENTITY,skip_top: bool=false) -> int:
	var midpoint: Vector3=(hi+lo)*.5
	var extent:=hi-lo
	var yaw:=float(turn)*PI*.5
	for face: Array in FACE_DATA:
		var n: Vector3=Vector3(face[0])
		if skip_top and n.y>0.0: continue
		var u: Vector3=face[1]
		var v: Vector3=face[2]
		var half_u:=u*extent*.5
		var half_v:=v*extent*.5
		var center:=midpoint+n*extent*.5
		var corners: Array[Vector3]=[center-half_u-half_v,center+half_u-half_v,center+half_u+half_v,center-half_u+half_v]
		var uv: Array[Vector2]=[Vector2(0,1),Vector2(1,1),Vector2(1,0),Vector2(0,0)]
		if tile>0:st.set_color(tint) # Glass batch uses UVs/normals but no vertex color.
		st.set_normal(local_transform.basis*n.rotated(Vector3.UP,yaw))
		for index in [0,2,1,0,3,2]:
			var coord: Vector2=uv[index]
			var vertex: Vector3=local_transform*((corners[index]-Vector3(.5,0,.5)).rotated(Vector3.UP,yaw)+Vector3(.5,0,.5))+Vector3(p)
			st.set_uv(coord if tile==0 else Vector2((float(tile-1)*32.0+.5+coord.x*31.0)/float(ATLAS_WIDTH),(.5+coord.y*31.0)/32.0))
			st.add_vertex(vertex)
	return 5 if skip_top else 6

func roof_rotate_cardinal(v:Vector3,turn:int)->Vector3:
	match posmod(turn,4):
		1:return Vector3(v.z,v.y,-v.x)
		2:return Vector3(-v.x,v.y,-v.z)
		3:return Vector3(-v.z,v.y,v.x)
	return v

func roof_face(st: SurfaceTool,p: Vector3i,points: Array[Vector3],normal: Vector3,turn: int) -> void:
	var outward:=normal.normalized()
	if turn>=4:
		# Mirror all vertices and normals through the mid-height plane.
		# Recompute the winding below, preserving front faces and collider.
		var mirrored:Array[Vector3]=[]
		for point:Vector3 in points:mirrored.append(Vector3(point.x,1.0-point.y,point.z))
		points=mirrored
		outward.y=-outward.y
	st.set_color(Color.WHITE)
	st.set_normal(roof_rotate_cardinal(outward,turn))
	for i in range(1,points.size()-1):
		var order: Array[int]=[0,i,i+1]
		if (points[i]-points[0]).cross(points[i+1]-points[0]).dot(outward)>0.0: order=[0,i+1,i]
		for j in order:
			var v:Vector3=points[j]
			var u:=v.x if absf(outward.x)<.5 else v.z
			var t:=v.z if absf(outward.y)>.5 else 1.0-v.y
			st.set_uv(Vector2((7.0*32.0+.5+u*31.0)/float(ATLAS_WIDTH),(.5+t*31.0)/32.0))
			st.add_vertex(roof_rotate_cardinal(v-Vector3(.5,0,.5),turn)+Vector3(.5,0,.5)+Vector3(p))

func append_roof_mesh(st: SurfaceTool,p: Vector3i,turn: int) -> int:
	var a:=Vector3(0,0,0)
	var b:=Vector3(1,0,0)
	var c:=Vector3(1,0,1)
	var d:=Vector3(0,0,1)
	var g:=Vector3(1,1,1)
	var h:=Vector3(0,1,1)
	# Exact 45° prism: a high edge at y=1 meets the next voxel's
	# low edge at y=0. Keep the original wood atlas UVs/texture.
	# The zero-height eave has no degenerate end face.
	roof_face(st,p,[a,b,c,d],Vector3.DOWN,turn)
	roof_face(st,p,[a,d,h],Vector3.LEFT,turn)
	roof_face(st,p,[b,g,c],Vector3.RIGHT,turn)
	roof_face(st,p,[d,c,g,h],Vector3.BACK,turn)
	roof_face(st,p,[a,h,g,b],Vector3(0,1,-1),turn)
	return 5

# The clicked half of the supporting block selects the roof's vertical
# orientation. A top/bottom face naturally belongs to its upper/lower half.
# Inward bias identifies the hit cell even at an exact block boundary.
func placement_mount(kind:int,hit_position:Vector3,normal:Vector3,shift:bool=false)->int:
	if kind==TORCH:return TORCH_RULES.torch_mount_for(normal)
	if kind==WOOD_SIGN:return TORCH_RULES.sign_mount_for(normal)
	if kind==CHEST and shift:return 12
	if kind==WOOD_ROOF:
		var inside:=hit_position-normal*.015
		var local_y:=hit_position.y-float(floori(inside.y))
		return TORCH_RULES.ROOF_MOUNT_INVERTED if local_y>=.5 else TORCH_RULES.ROOF_MOUNT_NORMAL
	return 4

func build_target(hit_position:Vector3,normal:Vector3) -> Vector3i:
	var outside:=hit_position+normal*.015
	var inside:=hit_position-normal*.015
	var cell:=Vector3i(floori(inside.x),floori(inside.y),floori(inside.z))
	if block_at(cell) in [WOOD_SLAB,WOOD_ROOF,FARMLAND]:
		var axis:=Vector3i.ZERO
		if absf(normal.y)>=absf(normal.x) and absf(normal.y)>=absf(normal.z): axis.y=1 if normal.y>0 else -1
		elif absf(normal.x)>=absf(normal.z): axis.x=1 if normal.x>0 else -1
		else: axis.z=1 if normal.z>0 else -1
		return cell+axis
	return Vector3i(floori(outside.x),floori(outside.y),floori(outside.z))

func fence_connects(p: Vector3i) -> bool:
	var kind:=block_at(p)
	return kind==WOOD_FENCE or kind in [WOOD_GATE,WOOD_GATE_OPEN] or (kind not in [AIR,WATER] and kind not in STRUCTURE_BLOCKS)

# Pair only two complete coplanar doors. Longer rows are deliberately
# unpaired (ambiguous), and an isolated or legacy door keeps its old hinge.
func complete_door_facing(base: Vector3i,turn: int) -> bool:
	var kind:=block_at(base)
	return kind in TORCH_RULES.DOOR_BASES and block_at(base+Vector3i.UP)==TORCH_RULES.door_top(kind) and int(structure_orientation.get(base,0))==turn and int(structure_orientation.get(base+Vector3i.UP,0))==turn

func door_pair_hinge(base: Vector3i,turn: int) -> int:
	if not complete_door_facing(base,turn): return 0
	var right:Vector3i=[Vector3i.RIGHT,Vector3i.FORWARD,Vector3i.LEFT,Vector3i.BACK][posmod(turn,4)]
	var left_pair:=complete_door_facing(base-right,turn)
	var right_pair:=complete_door_facing(base+right,turn)
	if left_pair and not right_pair and not complete_door_facing(base-right*2,turn): return 1
	if right_pair and not left_pair and not complete_door_facing(base+right*2,turn): return -1
	return 0

# One convex atlas-textured polygon, with winding chosen for Godot front faces.
# This keeps hollow structures in the sector's ordinary batched surface.
func structure_polygon(st: SurfaceTool,p: Vector3i,points: Array[Vector3],normal: Vector3,tile: int,turn: int=0,tint: Color=Color.WHITE) -> int:
	var yaw:=float(turn)*PI*.5
	var outward:=normal.normalized()
	st.set_color(tint)
	st.set_normal(outward.rotated(Vector3.UP,yaw))
	for i in range(1,points.size()-1):
		var order: Array[int]=[0,i,i+1]
		if (points[i]-points[0]).cross(points[i+1]-points[0]).dot(outward)>0.0: order=[0,i+1,i]
		for j in order:
			var v:Vector3=points[j]
			var u:=clampf(v.x if absf(outward.x)<.5 else v.z,0.0,1.0)
			var t:=clampf(v.z if absf(outward.y)>.5 else 1.0-v.y,0.0,1.0)
			st.set_uv(Vector2((float(tile-1)*32.0+.5+u*31.0)/float(ATLAS_WIDTH),(.5+t*31.0)/32.0))
			st.add_vertex((v-Vector3(.5,0,.5)).rotated(Vector3.UP,yaw)+Vector3(.5,0,.5)+Vector3(p))
	return 1

# A pair extends each render half to the shared cell boundary and omits
# the seam face entirely. This keeps sector meshing/collision local.
func _chest_box(st:SurfaceTool,p:Vector3i,lo:Vector3,hi:Vector3,tile:int,turn:int=0,seam:int=0,skip_top:bool=false)->int:
	var middle:Vector3=(lo+hi)*.5
	var extent:Vector3=hi-lo
	var count:=0
	for face:Array in FACE_DATA:
		var n:Vector3=Vector3(face[0])
		if (skip_top and n.y>0.0) or (seam!=0 and n.x==float(seam)):continue
		var u:Vector3=Vector3(face[1])*extent*.5
		var v:Vector3=Vector3(face[2])*extent*.5
		var center:=middle+n*extent*.5
		var points:Array[Vector3]=[center-u-v,center+u-v,center+u+v,center-u+v]
		count+=structure_polygon(st,p,points,n,tile,turn)
	return count

func _chest_local_side(cell:Vector3i,partner:Vector3i,turn:int)->int:
	if partner==cell:return 0
	return roundi(Vector3(partner-cell).rotated(Vector3.UP,-float(posmod(turn,4))*PI*.5).x)

func _chest_visual_anchor(cell:Vector3i)->Vector3i:
	return chest_group(cell)[0]

func _chest_lid_for(cell:Vector3i)->Variant:
	# Pair may have just been split or joined. Use the members recorded by
	# the existing hinge rather than relying only on the new pairing.
	if chest_lids.has(cell):return cell
	for anchor:Vector3i in chest_lids:
		if cell in chest_lids[anchor].get("cells",[anchor]):return anchor
	return null

func append_chest_body(st:SurfaceTool,p:Vector3i,opened:bool,turn:int=0,seam:int=0)->int:
	var a:=0.0 if seam<0 else .07
	var b:=1.0 if seam>0 else .93
	var x:=0.0 if seam<0 else .16
	var z:=1.0 if seam>0 else .84
	var top:=.58
	var bottom:=.12
	# Original single footprint; pair is one cavity without a center wall.
	var faces:=_chest_box(st,p,Vector3(a,0,.07),Vector3(b,top,.93),8,turn,seam,opened)
	if not opened:return faces
	faces+=structure_polygon(st,p,[Vector3(a,top,.07),Vector3(b,top,.07),Vector3(b,top,.16),Vector3(a,top,.16)],Vector3.UP,8,turn)
	faces+=structure_polygon(st,p,[Vector3(a,top,.84),Vector3(b,top,.84),Vector3(b,top,.93),Vector3(a,top,.93)],Vector3.UP,8,turn)
	if seam>=0:faces+=structure_polygon(st,p,[Vector3(a,top,.16),Vector3(x,top,.16),Vector3(x,top,.84),Vector3(a,top,.84)],Vector3.UP,8,turn)
	if seam<=0:faces+=structure_polygon(st,p,[Vector3(z,top,.16),Vector3(b,top,.16),Vector3(b,top,.84),Vector3(z,top,.84)],Vector3.UP,8,turn)
	var side_tint:=Color("#a78a69")
	var floor_tint:=Color("#bb9b75")
	faces+=structure_polygon(st,p,[Vector3(x,bottom,.16),Vector3(z,bottom,.16),Vector3(z,bottom,.84),Vector3(x,bottom,.84)],Vector3.UP,8,turn,floor_tint)
	faces+=structure_polygon(st,p,[Vector3(x,bottom,.16),Vector3(z,bottom,.16),Vector3(z,top,.16),Vector3(x,top,.16)],Vector3.BACK,8,turn,side_tint)
	faces+=structure_polygon(st,p,[Vector3(x,bottom,.84),Vector3(z,bottom,.84),Vector3(z,top,.84),Vector3(x,top,.84)],Vector3.FORWARD,8,turn,side_tint)
	if seam>=0:faces+=structure_polygon(st,p,[Vector3(x,bottom,.16),Vector3(x,bottom,.84),Vector3(x,top,.84),Vector3(x,top,.16)],Vector3.RIGHT,8,turn,side_tint)
	if seam<=0:faces+=structure_polygon(st,p,[Vector3(z,bottom,.16),Vector3(z,bottom,.84),Vector3(z,top,.84),Vector3(z,top,.16)],Vector3.LEFT,8,turn,side_tint)
	return faces

# Closed halves tile to the seam, but only the canonical half contributes
# the one central latch. Animated lids use both halves in one mesh/node.
func _chest_lid_half(st:SurfaceTool,p:Vector3i,turn:int,seam:int,latch:bool)->int:
	var low:=0.0 if seam<0 else .05
	var high:=1.0 if seam>0 else .95
	var faces:=_chest_box(st,p,Vector3(low,.58,.05),Vector3(high,.76,.95),6,turn,seam)
	if latch:
		var x:=.5+float(seam)*.5
		# One latch across the joint; geometry is emitted once, not per half.
		faces+=structure_box(st,p,Vector3(x-.07,.45,.02),Vector3(x+.07,.65,.08),4,turn)
	return faces

# Low-poly stone kiln: retaining the solid original body bounds, raised
# voussoirs form a genuine visual recess in front of the dark firebox.
# Trim, mortar bands and masonry all remain in the ordinary sector batch.
func append_furnace_mesh(st: SurfaceTool,p: Vector3i,turn: int) -> int:
	var faces:=structure_box(st,p,Vector3(.025,0,.025),Vector3(.975,1,.975),3,turn,Color("#c5bcad"))
	# Two contrasting bands wrap the block, keeping its original footprint.
	for band: Array in [[.025,.10,Color("#8a8176")],[.86,.985,Color("#ddd0b4")]]:
		var lo:float=band[0]
		var hi:float=band[1]
		var tint:Color=band[2]
		faces+=structure_polygon(st,p,[Vector3(.025,lo,.024),Vector3(.975,lo,.024),Vector3(.975,hi,.024),Vector3(.025,hi,.024)],Vector3.FORWARD,3,turn,tint)
		faces+=structure_polygon(st,p,[Vector3(.025,lo,.976),Vector3(.975,lo,.976),Vector3(.975,hi,.976),Vector3(.025,hi,.976)],Vector3.BACK,3,turn,tint)
		faces+=structure_polygon(st,p,[Vector3(.024,lo,.025),Vector3(.024,lo,.975),Vector3(.024,hi,.975),Vector3(.024,hi,.025)],Vector3.LEFT,3,turn,tint)
		faces+=structure_polygon(st,p,[Vector3(.976,lo,.025),Vector3(.976,lo,.975),Vector3(.976,hi,.975),Vector3(.976,hi,.025)],Vector3.RIGHT,3,turn,tint)
	var outer: Array[Vector2]=[Vector2(.12,.08),Vector2(.88,.08),Vector2(.88,.38),Vector2(.79,.58),Vector2(.65,.71),Vector2(.35,.71),Vector2(.21,.58),Vector2(.12,.38)]
	var inner: Array[Vector2]=[Vector2(.255,.15),Vector2(.745,.15),Vector2(.745,.38),Vector2(.67,.475),Vector2(.58,.55),Vector2(.42,.55),Vector2(.33,.475),Vector2(.255,.38)]
	var recess: Array[Vector3]=[]
	for point:Vector2 in inner: recess.append(Vector3(point.x,point.y,.023))
	faces+=structure_polygon(st,p,recess,Vector3.FORWARD,4,turn,Color("#4f4439"))
	for i in range(inner.size()):
		var j:=posmod(i+1,inner.size())
		var a:Vector2=inner[i]
		var b:Vector2=inner[j]
		var tint:=Color("#d2c2a5") if i%2==0 else Color("#a89a84")
		if i==4: tint=Color("#ebd6b1")
		var ai:=Vector3(a.x,a.y,.008)
		var bi:=Vector3(b.x,b.y,.008)
		var ar:=Vector3(a.x,a.y,.023)
		var br:=Vector3(b.x,b.y,.023)
		var oa:Vector2=outer[i]
		var ob:Vector2=outer[j]
		var af:=Vector3(oa.x,oa.y,.008)
		var bf:=Vector3(ob.x,ob.y,.008)
		faces+=structure_polygon(st,p,[af,bf,bi,ai],Vector3.FORWARD,3,turn,tint)
		var inward:=Vector3(a.y-b.y,b.x-a.x,0).normalized()
		faces+=structure_polygon(st,p,[ai,bi,br,ar],inward,3,turn,Color("#706357"))
		# Anchor the arch trim to the stone wall; no floating paper edge.
		var outward:=Vector3(ob.y-oa.y,oa.x-ob.x,0).normalized()
		faces+=structure_polygon(st,p,[af,bf,Vector3(ob.x,ob.y,.025),Vector3(oa.x,oa.y,.025)],outward,3,turn,Color("#958774"))
	# Dark ventilation slit above the arch makes the cold stove readable too.
	faces+=structure_polygon(st,p,[Vector3(.32,.755,.021),Vector3(.68,.755,.021),Vector3(.68,.81,.021),Vector3(.32,.81,.021)],Vector3.FORWARD,4,turn,Color("#625348"))
	return faces

# Recessed soil uses the actual collider mesh. Alternating dark/light
# furrows read by shape and luminance rather than red/green color alone.
func append_farmland_mesh(st:SurfaceTool,p:Vector3i)->int:
	var faces:=structure_box(st,p,Vector3.ZERO,Vector3(1,FARMLAND_HEIGHT,1),DIRT,0,Color("#a59a84"),Transform3D.IDENTITY,true)
	var strip_count:=10
	for i in range(strip_count):
		var a:=float(i)/strip_count
		var b:=float(i+1)/strip_count
		var points:=[Vector3(a,FARMLAND_HEIGHT,1),Vector3(b,FARMLAND_HEIGHT,1),Vector3(b,FARMLAND_HEIGHT,0),Vector3(a,FARMLAND_HEIGHT,0)]
		var coords:=[Vector2(a,1),Vector2(b,1),Vector2(b,0),Vector2(a,0)]
		st.set_normal(Vector3.UP)
		st.set_color(Color("#cdbfa5") if i%2==0 else Color("#655342"))
		for j in [0,2,1,0,3,2]:
			var uv:Vector2=coords[j]
			st.set_uv(Vector2((32.5+uv.x*31.0)/float(ATLAS_WIDTH),(.5+uv.y*31.0)/32.0))
			st.add_vertex(Vector3(p)+points[j])
			faces+=1
	return faces

# Each half extends exactly to the shared cell plane; the joining normal is
# deliberately omitted. The longitudinal UV is shared, so neither a gap nor
# the atlas perimeter can draw a dark center seam. All triangles stay in the
# ordinary sector mesh and its existing collider, even across sector seams.
func _bed_join_box(st:SurfaceTool,p:Vector3i,lo:Vector3,hi:Vector3,tile:int,turn:int,head:bool,joined:bool,tint:Color=Color.WHITE)->int:
	var yaw:=float(turn)*PI*.5
	var midpoint:Vector3=(lo+hi)*.5
	var extent:=hi-lo
	var count:=0
	for face:Array in FACE_DATA:
		var n:=Vector3(face[0])
		if joined and n.z==(-1.0 if head else 1.0):continue
		var u:Vector3=Vector3(face[1])*extent*.5
		var v:Vector3=Vector3(face[2])*extent*.5
		var center:=midpoint+n*extent*.5
		var corners:Array[Vector3]=[center-u-v,center+u-v,center+u+v,center-u+v]
		st.set_normal(n.rotated(Vector3.UP,yaw))
		st.set_color(tint)
		for i in [0,2,1,0,3,2]:
			var pt:Vector3=corners[i]
			var across:=clampf((pt.x-lo.x)/extent.x,0.0,1.0)
			var lengthwise:float=(pt.z+(1.0 if head else 0.0))*.5 if joined else clampf((pt.z-lo.z)/extent.z,0.0,1.0)
			var vertical:=clampf((hi.y-pt.y)/extent.y,0.0,1.0)
			var uv:=Vector2(across,lengthwise) if absf(n.y)>.5 else Vector2(lengthwise,vertical) if absf(n.x)>.5 else Vector2(across,vertical)
			st.set_uv(Vector2((float(tile-1)*32.0+.5+uv.x*31.0)/float(ATLAS_WIDTH),(.5+uv.y*31.0)/32.0))
			st.add_vertex((pt-Vector3(.5,0,.5)).rotated(Vector3.UP,yaw)+Vector3(.5,0,.5)+Vector3(p))
		count+=1
	return count

func append_bed_half(st:SurfaceTool,p:Vector3i,kind:int,turn:int,joined:bool)->int:
	var head:=kind in [BED_HEAD,BED_LEATHER_HEAD]
	var leather:=kind in [BED_LEATHER,BED_LEATHER_HEAD]
	var seam_low:=0.0 if head and joined else .01
	var seam_high:=1.0 if not head and joined else .99
	var faces:=_bed_join_box(st,p,Vector3(.05,.13,seam_low),Vector3(.95,.29,seam_high),8,turn,head,joined)
	var mattress_low:=0.0 if head and joined else .015
	var mattress_high:=1.0 if not head and joined else .985
	# Hay uses the same fibrous hay atlas as the hay block. Rabbit hide
	# uses a dedicated fine pelt grain, not tinted wood. Both have the old
	# collision height and footprint, now connected across the join.
	faces+=_bed_join_box(st,p,Vector3(.08,.29,mattress_low),Vector3(.92,.47,mattress_high),BED_PELT_TILE if leather else 14,turn,head,joined,Color("#d5b89d") if leather else Color.WHITE)
	for x:float in [.10,.77]:
		var z:=.77 if head else .10
		faces+=structure_box(st,p,Vector3(x,0,z),Vector3(x+.13,.18,z+.13),6,turn)
	if head:
		# Pale padded cushion; colors differ from straw and timber in luminance
		# as well as hue, even in a color-blind view.
		faces+=structure_box(st,p,Vector3(.13,.47,.55),Vector3(.87,.59,.91),BED_PELT_TILE,turn,Color("#fff1df") if leather else Color("#e9d5a2"))
		faces+=structure_box(st,p,Vector3(.04,.27,.94),Vector3(.96,.77,1.0),6,turn)
	return faces

# Coordinates mirror the unchanged ordinary-door leaf, including mixed
# double doors. The window replaces upper panel geometry, not its footprint.
func window_panel_geometry(p:Vector3i,kind:int,turn:int,world_neighbors:bool)->Dictionary:
	var base:=p-Vector3i.UP
	var hinge:=door_pair_hinge(base,turn) if world_neighbors else 0
	var opened:=kind==WINDOW_DOOR_TOP_OPEN
	if hinge==0:
		return {"lo":Vector3(.02,0,.035),"hi":Vector3(.98,1,.135),"turn":posmod(turn+1,4) if opened else turn,"along_z":false}
	if not opened:
		return {"lo":Vector3(.02 if hinge<0 else 0.0,0,.035),"hi":Vector3(1.0 if hinge<0 else .98,1,.135),"turn":turn,"along_z":false}
	var panel_x:=.035 if hinge<0 else .865
	return {"lo":Vector3(panel_x,0,.035),"hi":Vector3(panel_x+.10,1,.995),"turn":turn,"along_z":true}

func window_opening(geo:Dictionary)->AABB:
	var lo:Vector3=geo["lo"]
	var hi:Vector3=geo["hi"]
	var wide:=bool(geo["along_z"])
	var hole_lo:=Vector3(lo.x,.25,lo.z)
	var hole_hi:=Vector3(hi.x,.77,hi.z)
	if wide:hole_lo.z+=.22;hole_hi.z-=.22
	else:hole_lo.x+=.22;hole_hi.x-=.22
	return AABB(hole_lo,hole_hi-hole_lo)

func append_window_glass(st:SurfaceTool,p:Vector3i,kind:int,turn:int,world_neighbors:bool)->int:
	if kind not in [WINDOW_DOOR_TOP,WINDOW_DOOR_TOP_OPEN]:return 0
	var geo:=window_panel_geometry(p,kind,turn,world_neighbors)
	var opening:=window_opening(geo)
	var lo:=opening.position
	var hi:=opening.end
	# A genuine transparent pane with collision on both sides. Frame
	# stays its original width; no invisible collision in the doorway.
	if bool(geo["along_z"]):lo.x+=.02;hi.x-=.02
	else:lo.z+=.02;hi.z-=.02
	return structure_box(st,p,lo,hi,0,int(geo["turn"]))

func append_window_frame(st:SurfaceTool,p:Vector3i,kind:int,turn:int,world_neighbors:bool)->int:
	var geo:=window_panel_geometry(p,kind,turn,world_neighbors)
	var lo:Vector3=geo["lo"]
	var hi:Vector3=geo["hi"]
	var opening:=window_opening(geo)
	var aperture_lo:=opening.position
	var aperture_hi:=opening.end
	var facing:=int(geo["turn"])
	var faces:=structure_box(st,p,lo,Vector3(hi.x,aperture_lo.y,hi.z),8,facing)
	faces+=structure_box(st,p,Vector3(lo.x,aperture_hi.y,lo.z),hi,8,facing)
	if bool(geo["along_z"]):
		faces+=structure_box(st,p,Vector3(lo.x,aperture_lo.y,lo.z),Vector3(hi.x,aperture_hi.y,aperture_lo.z),6,facing)
		faces+=structure_box(st,p,Vector3(lo.x,aperture_lo.y,aperture_hi.z),Vector3(hi.x,aperture_hi.y,hi.z),6,facing)
	else:
		faces+=structure_box(st,p,Vector3(lo.x,aperture_lo.y,lo.z),Vector3(aperture_lo.x,aperture_hi.y,hi.z),6,facing)
		faces+=structure_box(st,p,Vector3(aperture_hi.x,aperture_lo.y,lo.z),Vector3(hi.x,aperture_hi.y,hi.z),6,facing)
	return faces

func append_structure_mesh(st: SurfaceTool,p: Vector3i,kind: int,turn: int,world_neighbors: bool=false) -> int:
	if kind==RABBIT_RUG:
		# Flattened pelt, light stitched border and offset rectangular sections
		# keep the silhouette obvious, without relying on hue.
		var count:=structure_box(st,p,Vector3(.045,.004,.075),Vector3(.955,.024,.925),BED_PELT_TILE,0,Color("#9c795b"))
		count+=structure_box(st,p,Vector3(.095,.024,.125),Vector3(.905,.038,.875),BED_PELT_TILE,0,Color("#d9c4ab"))
		return count
	var faces:=0
	if kind in [WINDOW_DOOR_TOP,WINDOW_DOOR_TOP_OPEN]:return append_window_frame(st,p,kind,turn,world_neighbors)
	if kind in DOOR_PARTS:
		var panel_tile:=SPECIES.door_tile(kind)
		var base:=p-Vector3i.UP if kind in TORCH_RULES.DOOR_TOPS else p
		var hinge:=door_pair_hinge(base,turn) if world_neighbors else 0
		var opened:=kind in TORCH_RULES.DOOR_OPEN_PARTS
		var bottom:=kind in TORCH_RULES.DOOR_BASES
		if hinge==0:
			var angle:=posmod(turn+1,4) if opened else turn
			faces+=structure_box(st,p,Vector3(.02,0,.035),Vector3(.98,1,.135),panel_tile,angle)
			if bottom: faces+=structure_box(st,p,Vector3(.78,.68,.135),Vector3(.92,.8,.22),4,angle)
		elif not opened:
			# Paired leaves meet exactly at the center edge. Keep the old
			# 2% clearance at the outside hinges; no overlapping front faces.
			var panel_min_x:=.02 if hinge<0 else 0.0
			var panel_max_x:=1.0 if hinge<0 else .98
			faces+=structure_box(st,p,Vector3(panel_min_x,0,.035),Vector3(panel_max_x,1,.135),panel_tile,turn)
			if bottom:
				var knob_x:=.78 if hinge<0 else .08
				faces+=structure_box(st,p,Vector3(knob_x,.68,.135),Vector3(knob_x+.14,.8,.22),4,turn)
		else:
			# The outside edge is fixed and each leaf points into the same
			# room (+Z in local door coordinates). No geometry at the seam.
			var panel_x:=.035 if hinge<0 else .865
			faces+=structure_box(st,p,Vector3(panel_x,0,.035),Vector3(panel_x+.10,1,.995),panel_tile,turn)
			if bottom:
				var knob_x:=.135 if hinge<0 else .78
				faces+=structure_box(st,p,Vector3(knob_x,.68,.78),Vector3(knob_x+.085,.8,.92),4,turn)
	elif kind==WOOD_FENCE:
		faces+=structure_box(st,p,Vector3(.38,0,.38),Vector3(.62,1.4,.62),6)
		var west:=not world_neighbors or fence_connects(p+Vector3i.LEFT)
		var east:=not world_neighbors or fence_connects(p+Vector3i.RIGHT)
		var north:=not world_neighbors or fence_connects(p+Vector3i.FORWARD)
		var south:=not world_neighbors or fence_connects(p+Vector3i.BACK)
		for y in [.35,1.0]:
			if west: faces+=structure_box(st,p,Vector3(0,y,.43),Vector3(.38,y+.16,.57),8)
			if east: faces+=structure_box(st,p,Vector3(.62,y,.43),Vector3(1,y+.16,.57),8)
			if north: faces+=structure_box(st,p,Vector3(.43,y,0),Vector3(.57,y+.16,.38),8)
			if south: faces+=structure_box(st,p,Vector3(.43,y,.62),Vector3(.57,y+.16,1),8)
	elif kind in [WOOD_GATE,WOOD_GATE_OPEN]:
		faces+=structure_box(st,p,Vector3(.05,0,.38),Vector3(.17,1.4,.62),6,turn)
		faces+=structure_box(st,p,Vector3(.83,0,.38),Vector3(.95,1.4,.62),6,turn)
		if kind==WOOD_GATE:
			for y in [.4,1.0]: faces+=structure_box(st,p,Vector3(.16,y,.42),Vector3(.84,y+.16,.58),8,turn)
		else:
			for y in [.4,1.0]: faces+=structure_box(st,p,Vector3(.08,y,.05),Vector3(.22,y+.16,.48),8,turn)
	elif kind==WOOD_LADDER:
		faces+=structure_box(st,p,Vector3(.13,0,.025),Vector3(.22,1,.115),8,turn)
		faces+=structure_box(st,p,Vector3(.78,0,.025),Vector3(.87,1,.115),8,turn)
		for y in [.15,.45,.75]: faces+=structure_box(st,p,Vector3(.2,y,.03),Vector3(.8,y+.10,.13),6,turn)
	elif kind==CHEST:
		var partner:=chest_pair_for(p) if world_neighbors else p
		var anchor:=_chest_visual_anchor(p) if world_neighbors else p
		var chest_turn:=posmod(turn,4)
		var seam:=_chest_local_side(p,partner,chest_turn)
		var animated:bool=world_neighbors and chest_lids.has(anchor) and p in chest_lids[anchor].get("cells",[anchor])
		faces+=append_chest_body(st,p,animated,chest_turn,seam)
		if not animated:faces+=_chest_lid_half(st,p,chest_turn,seam,p==anchor)
	elif kind==FURNACE:
		faces+=append_furnace_mesh(st,p,turn)
	elif kind==TORCH:
		var mount:=TORCH_RULES.torch_transform(turn)
		faces+=structure_box(st,p,Vector3(.46,0,.46),Vector3(.54,.55,.54),6,0,Color.WHITE,mount)
		faces+=structure_box(st,p,Vector3(.42,.52,.42),Vector3(.58,.66,.58),6,0,Color.WHITE,mount)
		faces+=structure_box(st,p,Vector3(.43,.66,.43),Vector3(.57,.79,.57),8,0,Color("#ff9c32"),mount)
		faces+=structure_box(st,p,Vector3(.46,.79,.46),Vector3(.54,.87,.54),8,0,Color("#ffe477"),mount)
	elif kind in BED_PARTS:
		faces+=append_bed_half(st,p,kind,turn,not world_neighbors or bed_base_for(p)!=NO_BED_SPAWN)
	elif kind==WOOD_SLAB:
		faces+=structure_box(st,p,Vector3.ZERO,Vector3(1,.5,1),8)
	elif kind==WOOD_ROOF:
		faces+=append_roof_mesh(st,p,turn)
	elif kind==WOOD_SIGN:
		if TORCH_RULES.wall_sign_mount(turn):
			# The rear face is 2mm from the supporting block, avoiding z fighting.
			# Board, actual collider and label all share the same orientation.
			faces+=structure_box(st,p,Vector3(.04,.325,.89),Vector3(.96,.675,.998),8,TORCH_RULES.sign_wall_turn(turn))
		else:
			faces+=structure_box(st,p,Vector3(.43,0,.43),Vector3(.57,.68,.57),6,turn)
			faces+=structure_box(st,p,Vector3(.04,.64,.43),Vector3(.96,.99,.57),8,turn)
	elif kind==WOOD_STAIRS:
		faces+=structure_box(st,p,Vector3.ZERO,Vector3(1,.5,1),8,turn)
		faces+=structure_box(st,p,Vector3(0,.5,.5),Vector3(1,1,1),8,turn)
	return faces

func append_sector_rows(key: Vector2i, st: SurfaceTool, glass: SurfaceTool, torch: SurfaceTool, z_start: int, z_end: int,x_start:int=-2147483647,x_end:int=2147483647) -> Vector3i:
	var faces := 0
	var glass_faces:=0
	var torch_faces:=0
	# A mesh slice repeatedly visits the same six neighbors. Cache its exact
	# current block_at results in a bounded padded slab; discarded at the end
	# of this synchronous slice so edits and streamed trees never go stale.
	var first_x:=clampi(x_start,key.x*SIZE,(key.x+1)*SIZE)
	var last_x:=clampi(x_end,key.x*SIZE,(key.x+1)*SIZE)
	if last_x<=first_x or z_end<=z_start:return Vector3i.ZERO
	var y_stride:=MAX_Y-MIN_Y+3
	var z_stride:=(last_x-first_x+2)*y_stride
	var x_origin:=first_x-1
	var z_origin:=z_start-1
	var values:=PackedByteArray()
	values.resize((z_end-z_start+2)*z_stride)
	values.fill(255)
	for z in range(z_start,z_end):
		for x in range(first_x,last_x):
			for y in range(MIN_Y,MAX_Y+1):
				var p := Vector3i(x,y,z)
				var idx:=(z-z_origin)*z_stride+(x-x_origin)*y_stride+y-MIN_Y+1
				var kind:=int(values[idx])
				if kind==255:
					kind=block_at(p)
					values[idx]=kind
				if kind in [AIR,WATER,LAVA] or (kind==SAND and sand_visuals.has(p)):
					continue
				if kind==GLASS:
					for face: Array in FACE_DATA:
						var n:Vector3i=face[0]
						var ni:=idx+n.x*y_stride+n.y+n.z*z_stride
						var neighbor:=int(values[ni])
						if neighbor==255:
							neighbor=block_at(p+n)
							values[ni]=neighbor
						if neighbor==GLASS or (neighbor not in [AIR,WATER,LAVA] and neighbor not in STRUCTURE_BLOCKS and neighbor!=FARMLAND): continue
						var normal:=Vector3(n)
						var u:Vector3=face[1]
						var v:Vector3=face[2]
						var center:=Vector3(p)+Vector3.ONE*.5+normal*.5
						var corners:Array[Vector3]=[center-u*.5-v*.5,center+u*.5-v*.5,center+u*.5+v*.5,center-u*.5+v*.5]
						var coords:Array[Vector2]=[Vector2(0,1),Vector2(1,1),Vector2(1,0),Vector2(0,0)]
						glass.set_normal(normal)
						for i in [0,2,1,0,3,2]:
							glass.set_uv(coords[i])
							glass.add_vertex(corners[i])
						glass_faces+=1
					continue
				if kind in [TORCH,RABBIT_RUG]:
					torch_faces+=append_structure_mesh(torch,p,kind,int(structure_orientation.get(p,0)),true)
					continue
				if kind==FARMLAND:
					faces+=append_farmland_mesh(st,p)
					continue
				if kind in STRUCTURE_BLOCKS:
					if kind in [WINDOW_DOOR_TOP,WINDOW_DOOR_TOP_OPEN]:glass_faces+=append_window_glass(glass,p,kind,int(structure_orientation.get(p,0)),true)
					faces+=append_structure_mesh(st,p,kind,village_roof_turn(p) if kind==WOOD_ROOF else int(structure_orientation.get(p,0)),true)
					continue
				var variation := 0.91+float(absi(hash(p))%19)*.01
				for face: Array in FACE_DATA:
					var n: Vector3i = face[0]
					var ni:=idx+n.x*y_stride+n.y+n.z*z_stride
					var neighbor:=int(values[ni])
					if neighbor==255:
						neighbor=block_at(p+n)
						values[ni]=neighbor
					if neighbor not in [AIR,WATER,LAVA,GLASS] and neighbor not in STRUCTURE_BLOCKS and neighbor!=FARMLAND:
						continue
					var normal := Vector3(n)
					var u: Vector3 = face[1]
					var v: Vector3 = face[2]
					var center := Vector3(p)+Vector3.ONE*.5+normal*.5
					var corners: Array[Vector3] = [center-u*.5-v*.5,center+u*.5-v*.5,center+u*.5+v*.5,center-u*.5+v*.5]
					var texture_kind:=voxel_texture_kind(kind,n)
					var ore_tint:=Color.WHITE
					if terrain_generation in [11,12]:ore_tint=INFERNO.tint(kind,inferno_column(p.x,p.z).z)
					if terrain_generation==12 and kind==WOOD and not changes.has(p) and trunk_tree_owner.has(p) and not planted_origins.has(trunk_tree_owner[p]):ore_tint=Color("#55443e")
					if world_biomes and kind in [GRASS,LEAVES] and n.y>=0:
						if terrain_generation not in [11,12]:ore_tint=BIOME_V4.contrast_tint(p.x,p.z,variant_seed()) if terrain_generation in [4,5,6,7,8,9,10] else biome_tint(biome_at(p.x,p.z))
					st.set_color(Color(variation,variation,variation,1.0)*ore_tint)
					st.set_normal(normal)
					var uv: Array[Vector2] = [Vector2(0,1),Vector2(1,1),Vector2(1,0),Vector2(0,0)]
					var orientation := absi(hash(p+n*31)) % 4
					for index in [0,2,1,0,3,2]:
						var coord := uv[index]
						if orientation%2==1: coord.x=1.0-coord.x
						if n.y!=0 and orientation>=2: coord.y=1.0-coord.y
						var tex_u := (float(texture_kind-1)*32.0+0.5+coord.x*31.0)/float(ATLAS_WIDTH)
						var tex_v := (0.5+coord.y*31.0)/32.0
						st.set_uv(Vector2(tex_u,tex_v))
						st.add_vertex(corners[index])
					faces+=1
	return Vector3i(faces,glass_faces,torch_faces)

func finish_sector(key: Vector2i,st: SurfaceTool,glass: SurfaceTool,torch: SurfaceTool,counts: Vector3i,elapsed_usec: int) -> void:
	var final_start := Time.get_ticks_usec()
	# Replacing a chunk's collision shape can transiently invalidate a ray
	# despite the logically aimed block being unchanged.
	if (mining_kind!=AIR and sector_at(mining_cell)==key) or (not mining_finish_pending.is_empty() and sector_at(mining_finish_pending["cell"])==key):
		mining_rebuild_ms=Time.get_ticks_msec()
	var body := sector_body(key)
	var visual := body.get_node("Mesh") as MeshInstance3D
	var collider := body.get_node("Collision") as CollisionShape3D
	if counts.x+counts.y==0:
		visual.mesh=null
		collider.shape=null
	else:
		var mesh:=ArrayMesh.new()
		if counts.x>0:
			st.commit(mesh)
			mesh.surface_set_material(mesh.get_surface_count()-1,material)
		if counts.y>0:
			glass.commit(mesh)
			mesh.surface_set_material(mesh.get_surface_count()-1,glass_material)
		visual.material_override=null
		visual.mesh=mesh
		collider.shape=mesh.create_trimesh_shape()
	# One optional batched visual + ray-only body per sector, never a body per torch.
	var pick_body: StaticBody3D=body.get_node_or_null("TorchSelection")
	if counts.z>0:
		if pick_body==null:
			pick_body=StaticBody3D.new()
			pick_body.name="TorchSelection"
			pick_body.collision_layer=TORCH_RAY_LAYER
			pick_body.collision_mask=0
			body.add_child(pick_body)
			var pick_mesh:=MeshInstance3D.new()
			pick_mesh.name="Mesh"
			pick_mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			pick_body.add_child(pick_mesh)
			var pick_shape:=CollisionShape3D.new()
			pick_shape.name="Collision"
			pick_body.add_child(pick_shape)
		var mesh:=torch.commit()
		mesh.surface_set_material(0,material)
		pick_body.get_node("Mesh").mesh=mesh
		pick_body.get_node("Collision").shape=mesh.create_trimesh_shape()
	elif pick_body!=null:
		body.remove_child(pick_body)
		pick_body.queue_free()
	build_water_sector(key)
	mesh_ms=float(elapsed_usec+Time.get_ticks_usec()-final_start)/1000.0
	if performance_logger.enabled:
		performance_logger.record_work("mesh",roundi(mesh_ms*1000.0))
		performance_logger.record_work("mesh_commit",Time.get_ticks_usec()-final_start)
	body.set_meta("faces",counts.x+counts.y+counts.z)
	body.set_meta("glass_faces",counts.y)


# Tufts are independent from voxel geometry: standing/walking never collides.
func grass_tuft_available(p:Vector3i)->bool:
	if terrain_generation==0 or p.y<=MIN_Y or p.y>=MAX_Y or p.x<MIN_X or p.x>=MAX_X or p.z<MIN_Z or p.z>=MAX_Z:return false
	if p.y!=height_at(p.x,p.z)+1 or not GRASS_TUFT_RULES.candidate(p.x,p.z,terrain_seed,mini(terrain_generation,7)):return false
	var soil:=p+Vector3i.DOWN
	if removed_grass_tufts.has(p) or changes.has(soil) or changes.has(p) or feature_blocks.has(soil) or crop_growth.has(p) or plantings.has(p):return false
	if solid_at(soil)!=GRASS or block_at(p)!=AIR or water_target.has(p) or custom_water_sources.has(p):return false
	# Don't put decorative vegetation inside built rooms or under roofs.
	for dy in range(1,5):
		if block_at(p+Vector3i(0,dy,0)) not in [AIR,LEAVES]:return false
	return true

func grass_tuft_cells(key:Vector2i)->Array[Vector3i]:
	var cells:Array[Vector3i]=[]
	for z in range(key.y*SIZE,(key.y+1)*SIZE):
		for x in range(key.x*SIZE,(key.x+1)*SIZE):
			if not GRASS_TUFT_RULES.candidate(x,z,terrain_seed,mini(terrain_generation,7)):continue
			var p:=Vector3i(x,height_at(x,z)+1,z)
			if grass_tuft_available(p):cells.append(p)
	return cells

func grass_tuft_rows()->Array:
	var rows:Array=[]
	for p:Vector3i in removed_grass_tufts:rows.append([p.x,p.y,p.z])
	return rows

func load_grass_tuft_rows(rows:Array)->void:
	removed_grass_tufts.clear()
	for row in rows:
		removed_grass_tufts[Vector3i(int(row[0]),int(row[1]),int(row[2]))]=true

func mark_grass_tuft_removed(p:Vector3i,refresh:bool=true)->void:
	removed_grass_tufts[p]=true
	if refresh and chunks.has(sector_at(p)):build_grass_tuft_sector(sector_at(p))

func cover_grass_tuft(p:Vector3i)->void:
	if removed_grass_tufts.size()<GRASS_TUFT_RULES.MAX_REMOVED and grass_tuft_available(p):mark_grass_tuft_removed(p)

func break_grass_tuft(p:Vector3i)->bool:
	if lan_mode or removed_grass_tufts.size()>=GRASS_TUFT_RULES.MAX_REMOVED or not grass_tuft_available(p):return false
	mark_grass_tuft_removed(p)
	var seed:=GRASS_TUFT_RULES.roll_seed()
	if seed!=0:drop_mined(p,seed)
	return true

func grass_tuft_triangle(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,tint:Color)->void:
	st.set_color(tint)
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)

func build_grass_tuft_sector(key:Vector2i)->void:
	if not chunks.has(key):return
	var body:StaticBody3D=chunks[key]
	var old:StaticBody3D=body.get_node_or_null("GrassTufts")
	var cells:=grass_tuft_cells(key)
	if old!=null:
		if old.get_meta("tuft_cells",[])==cells:return
		body.remove_child(old)
		old.queue_free()
	if cells.is_empty():return
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pick_mesh:=SurfaceTool.new()
	pick_mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	for cell:Vector3i in cells:
		var pos:=Vector3(cell)+Vector3(.5,.025,.5)
		var yaw:=float(posmod(hash(cell),360))*PI/180.0
		for i in range(5):
			var angle:=yaw+float(i)*TAU/5.0
			var direction:=Vector3(cos(angle),0,sin(angle))
			var lateral:=Vector3(-direction.z,0,direction.x)*.042
			var tip:=pos+direction*(.14+.035*float(i%2))+Vector3.UP*(.26+.055*float(i%3))
			var middle:=pos+direction*.08+Vector3.UP*.14
			var tint:=Color("#658c3a") if i%2==0 else Color("#83a64f")
			grass_tuft_triangle(st,pos-lateral,pos+lateral,middle+lateral,tint)
			grass_tuft_triangle(st,pos-lateral,middle+lateral,middle-lateral,tint)
			grass_tuft_triangle(st,middle-lateral,middle+lateral,tip,tint.lightened(.10))
		# Two broad crossing pick planes; selection only, no motion collision.
		for axis:Vector3 in [Vector3.RIGHT,Vector3.BACK]:
			var a:=pos-axis*.25
			var b:=pos+axis*.25
			var c:=b+Vector3.UP*.38
			var d:=a+Vector3.UP*.38
			for v:Vector3 in [a,b,c,a,c,d]:pick_mesh.add_vertex(v)
	var selection:=StaticBody3D.new()
	selection.name="GrassTufts"
	selection.collision_layer=4
	selection.collision_mask=0
	selection.set_meta("grass_tuft_sector",key)
	selection.set_meta("tuft_cells",cells)
	body.add_child(selection)
	var visual:=MeshInstance3D.new()
	st.generate_normals()
	visual.mesh=st.commit()
	visual.material_override=grass_tuft_material
	visual.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	selection.add_child(visual)
	var shape:=CollisionShape3D.new()
	var ray_shape:=pick_mesh.commit().create_trimesh_shape()
	ray_shape.backface_collision=true
	shape.shape=ray_shape
	selection.add_child(shape)

func grass_tuft_hit_cell(hit:Dictionary)->Vector3i:
	var p:Vector3=hit.position
	return Vector3i(floori(p.x),floori(p.y),floori(p.z))

func build_sector(key: Vector2i) -> void:
	if terrain_generation==0: return
	if not stream_job.is_empty() and stream_job.get("key")==key:
		stream_job.clear()
	stream_queue.erase(key)
	ensure_dynamic_tree(key)
	var start := Time.get_ticks_usec()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var glass:=SurfaceTool.new()
	glass.begin(Mesh.PRIMITIVE_TRIANGLES)
	var torch:=SurfaceTool.new()
	torch.begin(Mesh.PRIMITIVE_TRIANGLES)
	var counts:=append_sector_rows(key,st,glass,torch,key.y*SIZE,(key.y+1)*SIZE)
	finish_sector(key,st,glass,torch,counts,Time.get_ticks_usec()-start)

func index_flooded_cell(p: Vector3i) -> void:
	var key:=sector_at(p)
	var cells: Dictionary=flooded_by_sector.get(key,{})
	cells[p]=true
	flooded_by_sector[key]=cells

func unindex_flooded_cell(p: Vector3i) -> void:
	var key:=sector_at(p)
	if not flooded_by_sector.has(key): return
	var cells: Dictionary=flooded_by_sector[key]
	cells.erase(p)
	if cells.is_empty(): flooded_by_sector.erase(key)

func rebuild_flooded_index() -> void:
	flooded_by_sector.clear()
	for p: Vector3i in flooded:
		index_flooded_cell(p)

func water_mesh_height(p:Vector3i) -> float:
	return 1.0 if water_at_overlay(p+Vector3i.UP) else surface_height(p)

func mark_water_mesh_neighbors(dirty:Dictionary,p:Vector3i) -> void:
	dirty[sector_at(p)]=true
	for n:Vector3i in [Vector3i.LEFT,Vector3i.RIGHT,Vector3i.FORWARD,Vector3i.BACK]: dirty[sector_at(p+n)]=true

func prepare_lava_material()->void:
	var shader:=Shader.new()
	shader.code="""
shader_type spatial;
render_mode cull_disabled;
varying vec3 lava_pos;
void vertex(){ lava_pos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment(){
	float wave=sin(lava_pos.x*2.2+lava_pos.z*1.4+TIME*.42)+cos(lava_pos.z*2.8-lava_pos.y*1.9-TIME*.31);
	float hot=smoothstep(-.65,1.25,wave);
	vec3 color=mix(vec3(.47,.055,.015),vec3(1.,.52,.045),hot);
	ALBEDO=color;
	EMISSION=color*(1.1+hot*.6);
	ROUGHNESS=.65;
}
"""
	lava_material.shader=shader

func build_lava_sector(key:Vector2i)->void:
	if terrain_generation not in [11,12]:return
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var faces:=0
	var top_surfaces:Array[Vector3]=[]
	for z in range(key.y*SIZE,(key.y+1)*SIZE):
		for x in range(key.x*SIZE,(key.x+1)*SIZE):
			# Generator's natural source maximum is -3, never all 37 levels.
			for y in range(MIN_Y+1,INFERNO_MOBS.LAVA_LEVEL+1):
				var p:=Vector3i(x,y,z)
				if not lava_at(p):continue
				var height:=1.0 if lava_at(p+Vector3i.UP) else .88
				for face:Array in FACE_DATA:
					var n:Vector3i=face[0]
					var neighbor:=block_at(p+n)
					if n.y>0 and neighbor!=LAVA:
						top_surfaces.append(Vector3(p)+Vector3(.5,height,.5))
					if neighbor not in [AIR,WATER] and not (n.y>0 and height<1.0 and neighbor!=LAVA):continue
					var normal:=Vector3(n)
					var u:Vector3=face[1]
					var v:Vector3=face[2]
					var center:=Vector3(p)+Vector3.ONE*.5+normal*.5
					var corners:Array[Vector3]=[center-u*.5-v*.5,center+u*.5-v*.5,center+u*.5+v*.5,center-u*.5+v*.5]
					for i:int in [0,2,1,0,3,2]:
						var point:=corners[i]
						if point.y>float(y)+.99:point.y=float(y)+height
						st.set_normal(normal)
						st.add_vertex(point)
					faces+=1
	lava_surfaces[key]=top_surfaces
	if faces==0:
		if lava_meshes.has(key):lava_meshes[key].queue_free();lava_meshes.erase(key)
		return
	var node:MeshInstance3D
	if lava_meshes.has(key):node=lava_meshes[key]
	else:
		node=MeshInstance3D.new()
		node.name="LavaSetor"
		node.material_override=lava_material
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
		lava_meshes[key]=node
	node.mesh=st.commit()
	node.visible=sector_visible_locally(key)

# At most five actual warm lights, not a Light per cell or sector.
func advance_lava_lights(dt:float)->void:
	if terrain_generation not in [11,12] or not is_instance_valid(player):return
	lava_light_tick+=dt
	if lava_light_tick<.5:return
	lava_light_tick=0.0
	var candidates:Array[Vector3]=[]
	for key:Vector2i in lava_surfaces:
		if not chunks.has(key) or not sector_visible_locally(key):continue
		var nearest:=Vector3.INF
		var best:=144.0
		for p:Vector3 in lava_surfaces[key]:
			var d:=player.position.distance_squared_to(p)
			if d<best:best=d;nearest=p
		if nearest.is_finite():candidates.append(nearest)
	candidates.sort_custom(func(a:Vector3,b:Vector3):return player.position.distance_squared_to(a)<player.position.distance_squared_to(b))
	if candidates.size()>5:candidates.resize(5)
	while lava_lights.size()<candidates.size():
		var light:=OmniLight3D.new()
		light.name="LuzLava"
		light.light_color=Color("#ff9b40")
		light.light_energy=1.45
		light.omni_range=6.5
		light.shadow_enabled=false
		add_child(light)
		lava_lights.append(light)
	for i in range(lava_lights.size()):
		lava_lights[i].visible=i<candidates.size()
		if i<candidates.size():lava_lights[i].position=candidates[i]+Vector3.UP*.65

func build_water_sector(key: Vector2i) -> void:
	var wt := SurfaceTool.new()
	wt.begin(Mesh.PRIMITIVE_TRIANGLES)
	var water_faces := 0
	var cells: Dictionary=flooded_by_sector.get(key,{})
	for p: Vector3i in cells:
		var height:=water_mesh_height(p)
		for face: Array in FACE_DATA:
			var n: Vector3i=face[0]
			var neighbor := block_at(p+n)
			if neighbor==RABBIT_RUG:neighbor=WATER if flooded.has(p+n) else AIR
			var lower:=water_mesh_height(p+n) if neighbor==WATER and n.y==0 else 0.0
			var low_water:=neighbor==WATER and n.y==0 and lower<height
			# A solid ceiling does not make a partial water cell full. Its actual
			# surface still exists below the ceiling; render it and height joins.
			var partial_top:=n.y>0 and neighbor!=WATER and height<1.0
			if neighbor!=AIR and not low_water and not partial_top: continue
			var normal := Vector3(n)
			var u: Vector3=face[1]
			var v: Vector3=face[2]
			var center := Vector3(p)+Vector3.ONE*.5+normal*.5
			var corners: Array[Vector3]=[center-u*.5-v*.5,center+u*.5-v*.5,center+u*.5+v*.5,center-u*.5+v*.5]
			for index in [0,2,1,0,3,2]:
				var vertex: Vector3=corners[index]
				if vertex.y>float(p.y)+.99: vertex.y=float(p.y)+height
				elif low_water and vertex.y<float(p.y)+.01: vertex.y=float(p.y)+lower
				wt.set_normal(normal)
				wt.add_vertex(vertex)
			water_faces+=1
	if water_faces>0:
		var water_node: MeshInstance3D
		if water_meshes.has(key): water_node=water_meshes[key]
		else:
			water_node=MeshInstance3D.new()
			water_node.material_override=water_material
			water_node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(water_node)
			water_meshes[key]=water_node
		water_node.mesh=wt.commit()
		water_node.visible=sector_visible_locally(key)
	elif water_meshes.has(key):
		water_meshes[key].mesh=null
	build_grass_tuft_sector(key)
	if terrain_generation in [11,12]:build_lava_sector(key)

func unload_sector(key: Vector2i) -> void:
	if lava_meshes.has(key):lava_meshes[key].queue_free();lava_meshes.erase(key)
	lava_surfaces.erase(key)
	for p:Vector3i in sand_visuals.keys():
		if sector_at(p)==key: sand_end_visual(p,false)
	if chunks.has(key):
		chunks[key].queue_free()
		chunks.erase(key)
	if water_meshes.has(key):
		water_meshes[key].queue_free()
		water_meshes.erase(key)
	if dynamic_trees.has(key):
		var value: Variant=dynamic_trees[key]
		if value is Array:
			for pos: Vector2i in value:
				if not planted_origins.has(pos): remove_tree_record(pos)
		else:
			var pos: Vector2i=value
			if not planted_origins.has(pos): remove_tree_record(pos)
		dynamic_trees.erase(key)
	if dynamic_camps.has(key):
		for p: Vector3i in dynamic_camps[key]:
			if not trunk_tree_owner.has(p) and not leaf_tree_owner.has(p): feature_blocks.erase(p)
		dynamic_camps.erase(key)
		camp_centers.erase(key)

# Visibility is presentation only. Keep the authoritative `chunks` dictionary,
# all StaticBody collision shapes, generated terrain and simulation radius intact.
func sector_distance_from(key:Vector2i,center:Vector2i)->int:
	return maxi(absi(key.x-center.x),absi(key.y-center.y))

func sector_visible_locally(key:Vector2i)->bool:
	return view_distance_radius==STREAM_RADIUS or stream_center.x==999999 or sector_distance_from(key,stream_center)<=view_distance_radius

func visible_sector_count()->int:
	var count:=0
	for key:Vector2i in chunks:
		if is_instance_valid(chunks[key]) and chunks[key].visible:count+=1
	return count

func refresh_local_sector_visibility()->void:
	for key:Vector2i in chunks:
		if is_instance_valid(chunks[key]):chunks[key].visible=sector_visible_locally(key)
	for key:Vector2i in water_meshes:
		if is_instance_valid(water_meshes[key]):water_meshes[key].visible=sector_visible_locally(key)
	for key:Vector2i in lava_meshes:
		if is_instance_valid(lava_meshes[key]):lava_meshes[key].visible=sector_visible_locally(key)

func apply_local_view_distance()->void:
	refresh_local_sector_visibility()
	# Shorter fog hides the edge of the visible square; the camera far plane
	# also clips decor/animals/players that are independent nodes. No visibility
	# field of a creature is changed, since gameplay uses those fields.
	if is_instance_valid(camera):camera.far=[18.0,36.0,96.0][view_distance_radius-1]
	if is_instance_valid(day_environment):
		day_environment.fog_depth_begin=[8.0,20.0,36.0][view_distance_radius-1]
		day_environment.fog_depth_end=[14.0,30.0,48.0][view_distance_radius-1]
	if is_instance_valid(view_distance_choice):
		for i in range(view_distance_choice.item_count):
			if view_distance_choice.get_item_id(i)==view_distance_radius:view_distance_choice.select(i);break

func set_local_view_distance(radius:int,persist:bool=true)->bool:
	if not GRAPHICS_PREFS.valid(radius):return false
	if persist and not GRAPHICS_PREFS.save_radius(radius):
		hit_text="Não foi possível salvar a distância neste computador."
		apply_local_view_distance();hud_update();return false
	view_distance_radius=radius
	apply_local_view_distance()
	return true

func make_view_distance_option(parent:Container)->void:
	var row:=HBoxContainer.new()
	row.add_theme_constant_override("separation",10)
	var label:=Label.new();label.text="Distância de visão";MENU_STYLE.label(label);row.add_child(label)
	view_distance_choice=OptionButton.new()
	view_distance_choice.name="LocalViewDistance"
	view_distance_choice.custom_minimum_size.y=40
	view_distance_choice.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	view_distance_choice.add_theme_font_size_override("font_size",18)
	view_distance_choice.fit_to_longest_item=false
	view_distance_choice.add_item("Normal · 7×7 (até 49)",3)
	view_distance_choice.add_item("Leve · 5×5 (até 25)",2)
	view_distance_choice.add_item("Muito leve · 3×3 (até 9)",1)
	view_distance_choice.tooltip_text="Setores visíveis e orçamento de carregamento só neste PC. O mundo, colisão e raio de simulação continuam completos."
	view_distance_choice.item_selected.connect(func(index:int):set_local_view_distance(view_distance_choice.get_item_id(index)))
	row.add_child(view_distance_choice);parent.add_child(row)
	apply_local_view_distance()

func valid_stream_key(key:Vector2i)->bool:
	return key.x*SIZE>=MIN_X and key.x*SIZE<MAX_X and key.y*SIZE>=MIN_Z and key.y*SIZE<MAX_Z

# Light modes spread outer-sector building over smaller slices. If the player
# approaches an as-yet-unbuilt sector, finish only that collision sector and
# keep this physics step horizontal at the current safe position.
func protect_local_stream_motion(dt:float)->bool:
	if view_distance_radius==STREAM_RADIUS or terrain_generation==0 or not is_instance_valid(player):return false
	var horizontal:=Vector3(player.velocity.x,0,player.velocity.z)
	if horizontal.length_squared()<.00001:return false
	var delta:=horizontal*dt+horizontal.normalized()*.35
	for offset:Vector3 in [Vector3(delta.x,0,0),Vector3(0,0,delta.z),delta]:
		var target:=player.position+offset
		var key:=sector_at(Vector3i(floori(target.x),0,floori(target.z)))
		if valid_stream_key(key) and not chunks.has(key):
			build_sector(key)
			player.velocity.x=0;player.velocity.z=0
			return true
	return false

func refresh_stream(center: Vector2i) -> void:
	if terrain_generation==0 or center==stream_center: return
	stream_center=center
	if terrain_generation in [9,10]:refresh_distributed_water()
	if terrain_generation in [11,12]:refresh_inferno_water()
	stream_queue.clear()
	for key: Vector2i in chunks.keys():
		if maxi(absi(key.x-center.x),absi(key.y-center.y))>STREAM_RADIUS:
			unload_sector(key)
	for z in range(center.y-STREAM_RADIUS,center.y+STREAM_RADIUS+1):
		for x in range(center.x-STREAM_RADIUS,center.x+STREAM_RADIUS+1):
			var key:=Vector2i(x,z)
			if x*SIZE<MIN_X or x*SIZE>=MAX_X or z*SIZE<MIN_Z or z*SIZE>=MAX_Z: continue
			if not chunks.has(key): stream_queue.append(key)
	stream_queue.sort_custom(func(a: Vector2i,b: Vector2i): return a.distance_squared_to(center)<b.distance_squared_to(center))
	if not stream_job.is_empty():
		var key: Vector2i=stream_job["key"]
		if maxi(absi(key.x-center.x),absi(key.y-center.y))>STREAM_RADIUS:
			stream_job.clear()
			unload_sector(key)
		else: stream_queue.erase(key)
	refresh_local_sector_visibility()

func ensure_near(pos: Vector3) -> void:
	if terrain_generation==0: return
	var center := sector_at(Vector3i(floori(pos.x),0,floori(pos.z)))
	refresh_stream(center)
	for z in range(center.y-1,center.y+2):
		for x in range(center.x-1,center.x+2):
			var key:=Vector2i(x,z)
			if not chunks.has(key): build_sector(key)
			stream_queue.erase(key)

func stream_step(_dt: float) -> void:
	if not performance_logger.enabled:
		_perf_stream_step(_dt)
		return
	var started:=Time.get_ticks_usec()
	_perf_stream_step(_dt)
	performance_logger.record_work("stream",Time.get_ticks_usec()-started)

func _perf_stream_step(_dt: float) -> void:
	var center := sector_at(Vector3i(floori(player.position.x),0,floori(player.position.z)))
	refresh_stream(center)
	if view_distance_radius<STREAM_RADIUS and not stream_job.is_empty() and not stream_queue.is_empty():
		var active_key:Vector2i=stream_job["key"]
		if sector_distance_from(active_key,center)>1 and sector_distance_from(stream_queue[0],center)<=1:
			stream_job.clear()
			if not chunks.has(active_key) and not stream_queue.has(active_key):stream_queue.append(active_key)
			stream_queue.sort_custom(func(a:Vector2i,b:Vector2i):return a.distance_squared_to(center)<b.distance_squared_to(center))
	if stream_job.is_empty():
		if stream_queue.is_empty(): return
		var key: Vector2i=stream_queue.pop_front()
		if chunks.has(key): return
		ensure_dynamic_tree(key)
		var tool:=SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		var glass:=SurfaceTool.new()
		glass.begin(Mesh.PRIMITIVE_TRIANGLES)
		var torch:=SurfaceTool.new()
		torch.begin(Mesh.PRIMITIVE_TRIANGLES)
		stream_job={"key":key,"tool":tool,"glass":glass,"torch":torch,"row":key.y*SIZE,"col":key.x*SIZE,"faces":Vector3i.ZERO,"usec":0}
	var key: Vector2i=stream_job["key"]
	var tool: SurfaceTool=stream_job["tool"]
	var row: int=stream_job["row"]
	# Default keeps the old adaptive row budget. Light uses one row; very light
	# splits only outer rings into half rows, preserving order and exact geometry.
	# Cells of the immediate collision ring are never given the smaller budget.
	var col:int=int(stream_job.get("col",key.x*SIZE))
	var last_col:=(key.x+1)*SIZE
	var row_count:=1 if view_distance_radius<STREAM_RADIUS or stream_slice_ms>4.0 else 2
	var half_row:=view_distance_radius==1 and sector_distance_from(key,center)>1
	var end_col:=mini(col+SIZE/2,last_col) if half_row else last_col
	if col!=key.x*SIZE or end_col<last_col:row_count=1
	var end_row:=mini(row+row_count,(key.y+1)*SIZE)
	var start:=Time.get_ticks_usec()
	var glass:SurfaceTool=stream_job["glass"]
	var torch:SurfaceTool=stream_job["torch"]
	var faces:=append_sector_rows(key,tool,glass,torch,row,end_row,col,end_col)
	var elapsed:=Time.get_ticks_usec()-start
	stream_slice_ms=float(elapsed)/1000.0
	if performance_logger.enabled:performance_logger.record_work("stream_slice",elapsed)
	if end_col==last_col:
		stream_job["row"]=end_row
		stream_job["col"]=key.x*SIZE
	else:stream_job["col"]=end_col
	stream_job["faces"]=Vector3i(stream_job["faces"])+faces
	stream_job["usec"]=int(stream_job["usec"])+elapsed
	if int(stream_job["row"])==(key.y+1)*SIZE:
		finish_sector(key,tool,glass,torch,Vector3i(stream_job["faces"]),int(stream_job["usec"]))
		stream_job.clear()

# Natural sunlight, not a torch, nourishes grass. The immediate block
# above must be air (and not an incoming water fill), and the column must
# have a daylight route rather than a sealed rock roof.
func grass_sky_open(p: Vector3i) -> bool:
	return block_at(p+Vector3i.UP)==AIR and not water_target.has(p+Vector3i.UP) and cave_column_sees_sky(p)

func can_spread_grass(p: Vector3i) -> bool:
	if solid_at(p)!=DIRT or not grass_sky_open(p): return false
	for n: Vector3i in [Vector3i.LEFT,Vector3i.RIGHT,Vector3i.FORWARD,Vector3i.BACK]:
		var q := p+n
		if solid_at(q)==GRASS and grass_sky_open(q): return true
	return false

func consider_grass(p: Vector3i) -> void:
	if can_spread_grass(p) and not grass_marked.has(p):
		grass_marked[p]=true
		grass_queue.append(p)

func grass_after_edit(p: Vector3i) -> void:
	# Covering grass with any solid makes it plain soil.
	var below := p+Vector3i.DOWN
	if solid_at(p)==GRASS and block_at(p+Vector3i.UP)==WATER: changes[p]=DIRT
	if solid_at(below)==GRASS and block_at(p)!=AIR:
		changes[below]=DIRT
	# Consider newly exposed dirt, new dirt placements and nearby grass.
	for center: Vector3i in grass_edit_centers(p):
		consider_grass(center)
		for n: Vector3i in [Vector3i.LEFT,Vector3i.RIGHT,Vector3i.FORWARD,Vector3i.BACK]:
			consider_grass(center+n)

func advance_grass(dt: float) -> void:
	if grass_queue.is_empty(): return
	grass_timer+=dt
	if grass_timer<3.0: return
	grass_timer=0.0
	var p: Vector3i=grass_queue.pop_front()
	grass_marked.erase(p)
	if can_spread_grass(p):
		changes[p]=GRASS
		rebuild_around(p)
		grass_after_edit(p)

# LAN never uses the mutating solo grass_after_edit. Queue only candidate
# coordinates; each actual conversion is decided and broadcast by the host.
var lan_grass_pending: Dictionary={}
var lan_grass_scan: Array=[]
var lan_grass_scan_index:=0
var lan_grass_scan_timer:=0.0
var lan_grass_timer:=0.0

func grass_edit_centers(p: Vector3i) -> Array[Vector3i]:
	var centers: Array[Vector3i]=[p,p+Vector3i.DOWN]
	# A removed roof more than one block above a garden also exposes soil.
	if solid_at(p)==AIR:
		for y in range(p.y-1,MIN_Y-1,-1):
			var below:=Vector3i(p.x,y,p.z)
			if solid_at(below)!=AIR:
				if below!=p+Vector3i.DOWN: centers.append(below)
				break
	return centers

func grass_change_target(p: Vector3i) -> int:
	if solid_at(p)==GRASS and block_at(p+Vector3i.UP)!=AIR: return DIRT
	if can_spread_grass(p): return GRASS
	return -1

func lan_queue_grass_after_edit(p: Vector3i) -> void:
	for center: Vector3i in grass_edit_centers(p):
		for n: Vector3i in [Vector3i.ZERO,Vector3i.LEFT,Vector3i.RIGHT,Vector3i.FORWARD,Vector3i.BACK]:
			var cell:=center+n
			if not LAN_SESSION.STORE.valid_cell(cell.x,cell.y,cell.z) or lan_grass_pending.has(cell): continue
			if grass_change_target(cell)!=-1: lan_grass_pending[cell]=true

func lan_resume_grass() -> void:
	lan_grass_pending.clear()
	lan_grass_scan=changes.keys()
	lan_grass_scan_index=0
	lan_grass_scan_timer=0.0
	lan_grass_timer=0.0

func lan_next_grass_change(dt: float) -> Variant:
	# Resume old saves lazily so even 20,000 edits don't add a startup hitch.
	lan_grass_scan_timer+=dt
	if lan_grass_scan_index<lan_grass_scan.size() and lan_grass_scan_timer>=.25:
		lan_grass_scan_timer=0.0
		var end:=mini(lan_grass_scan_index+12,lan_grass_scan.size())
		while lan_grass_scan_index<end:
			lan_queue_grass_after_edit(lan_grass_scan[lan_grass_scan_index])
			lan_grass_scan_index+=1
		if lan_grass_scan_index>=lan_grass_scan.size(): lan_grass_scan.clear()
	if lan_grass_pending.is_empty(): return null
	lan_grass_timer+=dt
	if lan_grass_timer<3.0: return null
	lan_grass_timer=0.0
	# Invalidated candidates are cheaply discarded; maximum one edit per tick.
	for p: Vector3i in lan_grass_pending.keys().slice(0,8):
		lan_grass_pending.erase(p)
		var next:=grass_change_target(p)
		if next!=-1: return Vector4i(p.x,p.y,p.z,next)
	return null

func rebuild_door_neighborhood(base: Vector3i) -> void:
	rebuild_around(base,2)

# Sand gravity. Logical terrain always commits both cells together; falling
# cubes are cosmetic. A temporary destination collider preserves the physical
# settled block while its normal mesh is hidden for the short falling effect.
const SAND_SCAN_LIMIT:=24
const SAND_TRACKED_LIMIT:=20000
const SAND_STEPS_PER_TICK:=1 # one terrain rebuild transaction per 0.10 s
const SAND_VISUAL_LIMIT:=8
var sand_pending:Dictionary={} # sector -> unique columns
var sand_pending_count:=0
var sand_restore_scan:Array=[]
var sand_restore_index:=0
var sand_restore_retry:=false
var sand_sector_cursor:=0
var sand_tick:=0.0
var sand_visuals:Dictionary={} # destination -> transient node/proxy only

func sand_authority() -> bool:
	# A LAN input façade never owns world state. Only the real session may
	# inspect host authority and authorize a gravity transaction.
	return not lan_mode or (is_instance_valid(lan) and lan is LAN_SESSION and lan.hosting and lan.ready_for_play and not lan.save_failed and not lan.session_ending)

func sand_resume_edits() -> void:
	# A save during a cascade already includes all committed blocks. Rescan
	# edited supports lazily on restart, so any still unsupported sand resumes.
	sand_restore_scan=changes.keys()
	sand_restore_index=0
	sand_restore_retry=false

func sand_mark_column(cell:Vector3i) -> void:
	if not sand_authority() or cell.y<MIN_Y or cell.y>MAX_Y: return
	var key:=sector_at(cell)
	var column:=Vector2i(cell.x,cell.z)
	var columns:Dictionary=sand_pending.get(key,{})
	if columns.has(column): return
	if sand_pending_count>=SAND_TRACKED_LIMIT:
		sand_restore_retry=true
		return
	columns[column]=true
	sand_pending[key]=columns
	sand_pending_count+=1

func sand_note_edit(p:Vector3i) -> void:
	if not sand_authority(): return
	if solid_at(p)==SAND or (p.y<MAX_Y and solid_at(p+Vector3i.UP)==SAND): sand_mark_column(p)

func sand_candidate(column:Vector2i) -> Vector3i:
	# Lowest unsupported sand first; stacked grains settle bottom-up.
	for y in range(MIN_Y+1,MAX_Y+1):
		var p:=Vector3i(column.x,y,column.y)
		if solid_at(p)==SAND and solid_at(p+Vector3i.DOWN)==AIR: return p
	return Vector3i(column.x,MIN_Y,column.y)

func sand_target(source:Vector3i) -> Vector3i:
	if source.y<=MIN_Y or solid_at(source)!=SAND: return source
	var destination:=source
	for y in range(source.y-1,MIN_Y,-1):
		var next:=Vector3i(source.x,y,source.z)
		# Only air/water can be displaced. Other materials, including
		# protective structures, are never destroyed by sand gravity.
		if solid_at(next)!=AIR: break
		destination=next
	return destination

func sand_path_clear(source:Vector3i,destination:Vector3i) -> bool:
	if destination.y>=source.y or destination.x!=source.x or destination.z!=source.z: return false
	# A user-placed bucket source is protected exactly as during LAN block
	# placement. Sand can still fall through ordinary/natural water cells.
	if custom_water_sources.has(destination) or crop_growth.has(destination) or plantings.has(destination): return false
	for y in range(destination.y,source.y):
		var p:=Vector3i(source.x,y,source.z)
		if lan_mode:
			if not sand_authority() or lan._occupied(p): return false
		else:
			if is_instance_valid(player) and LAN_SESSION.player_body_box(player.position).intersects(AABB(Vector3(p),Vector3.ONE)): return false
			if is_instance_valid(mob_manager) and mob_manager.call("occupies",p): return false
			if is_instance_valid(goblin) and goblin_health>0 and AABB(goblin.position+Vector3(-.29,.02,-.29),Vector3(.58,1.58,.58)).intersects(AABB(Vector3(p),Vector3.ONE)): return false
	return true

func sand_active_sectors() -> Dictionary:
	var active:Dictionary={}
	for key:Vector2i in chunks: active[key]=true
	if lan_mode and sand_authority():
		# The host can authorize guest edits far from its own camera without
		# meshing that remote terrain. Limit activity to their local vicinity.
		for id:int in lan.positions:
			var pos:Vector3=player.position if id==1 else lan.positions[id]
			var key:=sector_at(Vector3i(floori(pos.x),0,floori(pos.z)))
			for dz in range(-1,2):
				for dx in range(-1,2): active[key+Vector2i(dx,dz)]=true
	return active

func advance_sand_authority(dt:float) -> void:
	if not sand_authority(): return
	sand_tick+=dt
	if sand_tick<.10: return
	sand_tick=0.0
	# Discover old unsupported columns using only saved edits, without a full
	# terrain scan. A full queue can request another bounded scan later.
	if sand_restore_retry and sand_pending_count<SAND_TRACKED_LIMIT/2 and sand_restore_scan.is_empty(): sand_resume_edits()
	var end:=mini(sand_restore_index+SAND_SCAN_LIMIT,sand_restore_scan.size())
	while sand_restore_index<end:
		var edited:Vector3i=sand_restore_scan[sand_restore_index]
		# Do not evaluate unloaded remote terrain just to rediscover a column.
		# Actual solids are queried only when an edited air/sand column is active.
		if int(changes.get(edited,-1)) in [AIR,SAND]: sand_mark_column(edited)
		sand_restore_index+=1
	if sand_restore_index>=sand_restore_scan.size(): sand_restore_scan.clear(); sand_restore_index=0
	if sand_pending_count==0: return
	var keys:Array=sand_active_sectors().keys()
	if keys.is_empty(): return
	var attempted:=0
	for i in range(keys.size()):
		var idx:=posmod(sand_sector_cursor+i,keys.size())
		var key:Vector2i=keys[idx]
		if not sand_pending.has(key): continue
		var columns:Dictionary=sand_pending[key]
		if columns.is_empty(): sand_pending.erase(key); continue
		var column:Vector2i=columns.keys()[0]
		# Rotate blocked columns instead of starving other work in this sector.
		columns.erase(column)
		var from:=sand_candidate(column)
		var keep:=from.y>MIN_Y
		if keep:
			var to:=sand_target(from)
			if to!=from:
				if lan_mode: lan.commit_sand_move(from,to)
				elif sand_path_clear(from,to): sand_apply_final(from,to)
			# Revisit one column per tick until all of its sand settles; if it
			# was obstructed by a body, retry only while its sector is active.
		if keep: columns[column]=true
		else: sand_pending_count-=1
		if columns.is_empty(): sand_pending.erase(key)
		attempted+=1
		if attempted>=SAND_STEPS_PER_TICK:
			sand_sector_cursor=idx+1
			return
	sand_sector_cursor+=1

func sand_end_visual(cell:Vector3i,rebuild:bool=true) -> void:
	if not sand_visuals.has(cell): return
	var view:Dictionary=sand_visuals[cell]
	sand_visuals.erase(cell)
	if is_instance_valid(view["node"]): view["node"].queue_free()
	if is_instance_valid(view["proxy"]): view["proxy"].queue_free()
	if rebuild and chunks.has(sector_at(cell)): build_sector(sector_at(cell))

func sand_begin_visual(source:Vector3i,destination:Vector3i) -> void:
	if not chunks.has(sector_at(destination)) or sand_visuals.size()>=SAND_VISUAL_LIMIT or not dropped_block_meshes.has(SAND): return
	var node:=MeshInstance3D.new()
	node.name="AreiaCaindo"
	node.mesh=dropped_block_meshes[SAND]
	node.material_override=material
	node.scale=Vector3.ONE/.32
	node.position=Vector3(source)+Vector3.ONE*.5
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	var proxy:=StaticBody3D.new()
	proxy.name="AreiaColisaoTemporaria"
	proxy.position=Vector3(destination)+Vector3.ONE*.5
	proxy.collision_layer=1
	proxy.collision_mask=0
	var collider:=CollisionShape3D.new()
	var box:=BoxShape3D.new()
	box.size=Vector3.ONE
	collider.shape=box
	proxy.add_child(collider)
	add_child(proxy)
	sand_visuals[destination]={"node":node,"proxy":proxy,"origin":node.position,"end":proxy.position,"elapsed":0.0,"duration":clampf(sqrt(float(source.y-destination.y)/12.0),.18,.65)}

func advance_sand_visuals(dt:float) -> void:
	var reveal_budget:=1 # do not rebuild many chunks on a single late frame
	for p:Vector3i in sand_visuals.keys():
		var view:Dictionary=sand_visuals[p]
		if not chunks.has(sector_at(p)) or solid_at(p)!=SAND:
			sand_end_visual(p,chunks.has(sector_at(p)))
			continue
		view["elapsed"]=float(view["elapsed"])+dt
		var t:=clampf(float(view["elapsed"])/float(view["duration"]),0.0,1.0)
		var node:MeshInstance3D=view["node"]
		if is_instance_valid(node): node.position=Vector3(view["origin"]).lerp(Vector3(view["end"]),t*t)
		if t>=1.0 and reveal_budget>0:
			reveal_budget-=1
			sand_end_visual(p)

func sand_apply_final(source:Vector3i,destination:Vector3i) -> void:
	# Called by the local solo authority or by a host-authorized reliable RPC.
	# Both overrides exist before physics rebuild/save: no falling entity in
	# the save, no drop, no transfer of inventory and no partial transaction.
	if not lan_mode:
		detach_solo_rug(source+Vector3i.UP)
		detach_solo_rug(destination)
	sand_end_visual(source,false)
	sand_end_visual(destination,false)
	changes[source]=AIR
	changes[destination]=SAND
	if lan_mode:
		lan_clear_blocked_placement(source)
		if is_instance_valid(lan) and lan.hosting:
			lan_queue_grass_after_edit(source)
			lan_queue_grass_after_edit(destination)
	else:
		grass_after_edit(source)
		grass_after_edit(destination)
	sand_begin_visual(source,destination)
	var keys:Dictionary={sector_at(source):true}
	for n:Vector3i in [Vector3i.LEFT,Vector3i.RIGHT,Vector3i.FORWARD,Vector3i.BACK]: keys[sector_at(source+n)]=true
	# Source and destination have the same X/Z; water must be recalculated
	# even when the origin is above its allowed region but destination is wet.
	if water_region(source) or water_region(destination): recompute_water(keys)
	if not stream_job.is_empty() and keys.has(stream_job["key"]):
		var key:Vector2i=stream_job["key"]
		stream_job.clear()
		stream_queue.push_front(key)
	for key:Vector2i in keys:
		if chunks.has(key): build_sector(key)

func rebuild_around(p: Vector3i,radius: int=1) -> void:
	if sand_visuals.has(p) and solid_at(p)!=SAND: sand_end_visual(p,false)
	sand_note_edit(p)
	var keys: Dictionary = {sector_at(p):true}
	for offset in [Vector3i(1,0,0),Vector3i(-1,0,0),Vector3i(0,0,1),Vector3i(0,0,-1)]:
		for distance in range(1,radius+1):
			keys[sector_at(p+offset*distance)]=true
	if water_region(p): recompute_water(keys)
	if not stream_job.is_empty() and keys.has(stream_job["key"]):
		var key: Vector2i=stream_job["key"]
		stream_job.clear()
		stream_queue.push_front(key)
	for key: Vector2i in keys:
		if chunks.has(key):
			build_sector(key)
func structure_item(kind: int) -> int:
	if kind in BED_PARTS: return TORCH_RULES.bed_item(kind)
	if kind in DOOR_PARTS: return TORCH_RULES.door_item(kind)
	if kind==WOOD_GATE_OPEN: return WOOD_GATE
	return kind

func bed_direction(turn: int) -> Vector3i:
	return [Vector3i.BACK,Vector3i.RIGHT,Vector3i.FORWARD,Vector3i.LEFT][posmod(turn,4)]

func bed_floor_ok(p: Vector3i) -> bool:
	return block_at(p) in [GRASS,DIRT,STONE,BEDROCK,WOOD,PLANKS,COAL_ORE,IRON_ORE,HAY_BLOCK]+SPECIES.EXTRA_WOODS+SPECIES.EXTRA_PLANKS

func bed_base_for(p: Vector3i) -> Vector3i:
	var kind:=block_at(p)
	if kind not in BED_PARTS: return NO_BED_SPAWN
	var turn:=int(structure_orientation.get(p,-1))
	if turn<0: return NO_BED_SPAWN
	var item:=TORCH_RULES.bed_item(kind)
	var base:=p if kind in BED_ITEMS else p-bed_direction(turn)
	var head:=base+bed_direction(turn)
	if block_at(base)!=item or block_at(head)!=TORCH_RULES.bed_head(item) or int(structure_orientation.get(base,-1))!=turn or int(structure_orientation.get(head,-1))!=turn:
		return NO_BED_SPAWN
	return base

func bed_cell_free(p: Vector3i) -> bool:
	if p.y<=MIN_Y or p.y>=MAX_Y or p.x<MIN_X or p.x>=MAX_X or p.z<MIN_Z or p.z>=MAX_Z: return false
	if block_at(p)!=AIR or not bed_floor_ok(p+Vector3i.DOWN): return false
	var box:=AABB(Vector3(p),Vector3.ONE)
	if is_instance_valid(player) and AABB(player.position+Vector3(-.32,0,-.32),Vector3(.64,1.67,.64)).intersects(box): return false
	if is_instance_valid(goblin) and goblin_health>0 and AABB(goblin.position+Vector3(-.29,.02,-.29),Vector3(.58,1.58,.58)).intersects(box): return false
	if is_instance_valid(mob_manager) and mob_manager.call("occupies",p): return false
	return true

func bed_safe_position(base: Vector3i,peer_id: int=0) -> Vector3:
	if base==NO_BED_SPAWN or bed_base_for(base)!=base: return Vector3.INF
	var head:=base+bed_direction(int(structure_orientation[base]))
	if not bed_floor_ok(base+Vector3i.DOWN) or not bed_floor_ok(head+Vector3i.DOWN): return Vector3.INF
	for half: Vector3i in [base,head]:
		for side: Vector3i in [Vector3i.RIGHT,Vector3i.LEFT,Vector3i.BACK,Vector3i.FORWARD]:
			var cell:=half+side
			if cell==base or cell==head or block_at(cell)!=AIR or block_at(cell+Vector3i.UP)!=AIR or not bed_floor_ok(cell+Vector3i.DOWN): continue
			var point:=Vector3(cell)+Vector3(.5,.05,.5)
			if not position_is_clear(point): continue
			if lan_mode and peer_id>0 and is_instance_valid(lan) and lan.bed_spawn_occupied(point,peer_id): continue
			if is_instance_valid(goblin) and goblin_health>0 and goblin.position.distance_to(point)<1.35: continue
			if is_instance_valid(mob_manager) and (mob_manager.call("occupies",cell) or mob_manager.call("occupies",cell+Vector3i.UP)): continue
			return point
	return Vector3.INF

func set_bed_spawn(p: Vector3i) -> bool:
	if lan_mode: return false
	var base:=bed_base_for(p)
	if base==NO_BED_SPAWN or not bed_safe_position(base).is_finite():
		hit_text="Cama sem local seguro para renascer. Libere dois espaços ao lado."
		return false
	bed_respawn=base
	hit_text="Ponto de renascimento definido na cama!"
	if day_clock>=DAY_SECONDS:
		if sleep_phase==0: begin_sleep_presentation()
		hit_text="Descansando..."
	return true

func respawn_position() -> Vector3:
	if not lan_mode or (is_instance_valid(lan) and lan.hosting):
		var near_bed:=bed_safe_position(bed_respawn,1 if lan_mode else 0)
		if near_bed.is_finite(): return near_bed
	return safe_spawn()

func saved_bed_spawn() -> Array:
	return [] if bed_respawn==NO_BED_SPAWN else [bed_respawn.x,bed_respawn.y,bed_respawn.z]

func restore_bed_spawn(raw: Variant) -> void:
	bed_respawn=NO_BED_SPAWN
	if not raw is Array or raw.size()!=3: return
	for component in raw:
		if not component is int and not component is float: return
	var p:=Vector3i(int(raw[0]),int(raw[1]),int(raw[2]))
	if p.x<MIN_X or p.x>=MAX_X or p.z<MIN_Z or p.z>=MAX_Z or p.y<=MIN_Y or p.y>=MAX_Y: return
	if bed_base_for(p)==p: bed_respawn=p

func chest_break_plan(cell:Vector3i)->Dictionary:
	var existing:=0
	for id:int in apple_drops:existing+=drop_amount(id)
	return CHEST_LAYOUT.break_loot(chest_contents.get(cell,{}),inventory_kinds(),not lan_mode,LAN_SESSION.STORE.MAX_GROUND_ITEMS-existing)

func _spawn_chest_spill(cell:Vector3i,rows:Array)->void:
	for i in range(rows.size()):
		var row:Array=rows[i]
		var id:=next_apple_id
		drop_item(cell,int(row[0]))
		apple_drops[id]=CHEST_LAYOUT.spill_position(cell,i)
		drop_amounts[id]=int(row[1])
		drop_batches[id]=[[int(row[1]),300.0]]
		drop_pickup_delay[id]=1.25
		if int(row[2])>0:drop_club_durability[id]=int(row[2])

func _break_chest_solo(cell:Vector3i)->int:
	var plan:=chest_break_plan(cell)
	if plan.is_empty():
		hit_text="Sem espaço no chão para soltar todo o baú. Recolha itens antes."
		hud_update()
		return AIR
	var peer:=chest_pair_for(cell)
	lan_close_broken_chest(cell,peer)
	changes[cell]=AIR
	structure_orientation.erase(cell)
	chest_contents.erase(cell)
	chest_slot_layouts.erase(cell)
	grass_after_edit(cell)
	rebuild_around(cell)
	if peer!=cell:rebuild_around(peer)
	_spawn_chest_spill(cell,plan["rows"])
	return CHEST

func dig_structure(p: Vector3i,kind: int,to_ground: bool=false) -> int:
	var item:=structure_item(kind)
	if item==WOOD_SIGN: _apply_sign_text(p,"")
	if item==CHEST:return _break_chest_solo(p)
	if item==FURNACE:
		var state: Dictionary=furnace_states.get(p,{})
		if FURNACE_QUEUE.has_contents(state):
			hit_text="Retire a produção da fornalha antes de quebrar."
			return AIR
	if item==FURNACE: furnace_states.erase(p)
	if item in BED_ITEMS:
		var base:=bed_base_for(p)
		if base==NO_BED_SPAWN: base=p
		var head:=base+bed_direction(int(structure_orientation.get(base,0)))
		var paired:=bed_base_for(base)==base
		var cells: Array[Vector3i]=[]
		cells.append(base if paired else p)
		if paired: cells.append(head)
		if bed_respawn==base or bed_respawn==p: bed_respawn=NO_BED_SPAWN
		for cell: Vector3i in cells:
			changes[cell]=AIR
			structure_orientation.erase(cell)
			grass_after_edit(cell)
		for cell: Vector3i in cells: rebuild_around(cell)
	elif item in DOOR_ITEMS:
		var base:=p-Vector3i.UP if kind in TORCH_RULES.DOOR_TOPS else p
		for cell: Vector3i in [base,base+Vector3i.UP]:
			if block_at(cell) in DOOR_PARTS and TORCH_RULES.door_item(block_at(cell))==item:
				changes[cell]=AIR
				structure_orientation.erase(cell)
				grass_after_edit(cell)
		rebuild_door_neighborhood(base)
	else:
		changes[p]=AIR
		structure_orientation.erase(p)
		torch_cells.erase(p)
		if torch_lights.has(p):
			torch_lights[p].queue_free()
			torch_lights.erase(p)
		grass_after_edit(p)
		rebuild_around(p)
	if to_ground or inventory_room(item)<1: drop_mined(p,item)
	else: change_stock(item,1)
	return item

func make_falling_tree_part(parent: Node3D,cells: Array[Vector3i],kind: int,pivot: Vector3) -> void:
	if cells.is_empty(): return
	var box:=BoxMesh.new()
	box.size=Vector3.ONE*.99
	var instances:=MultiMesh.new()
	instances.transform_format=MultiMesh.TRANSFORM_3D
	var typed:=kind in SPECIES.EXTRA_FULL_BLOCKS and dropped_block_meshes.has(kind)
	instances.mesh=dropped_block_meshes[kind] if typed else box
	instances.instance_count=cells.size()
	# Dropped block mesh is .32m; retain full-scale falling tree with its real
	# species atlas, not the legacy oak-only standalone material dictionary.
	var scale_basis:=Basis.IDENTITY.scaled(Vector3.ONE*(.99/.32)) if typed else Basis.IDENTITY
	for i in range(cells.size()):
		instances.set_instance_transform(i,Transform3D(scale_basis,Vector3(cells[i])+Vector3.ONE*.5-pivot))
	var node:=MultiMeshInstance3D.new()
	node.multimesh=instances
	node.material_override=material if typed else dropped_block_materials.get(kind,material)
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)

# The player's bottom-trunk cut fells the tree, preserving manually edited blocks.
# The low-level dig_block remains useful for programmatic edits and ordinary gradual leaf decay.
func player_dig_block(p:Vector3i)->int:
	var result:=_player_dig_block(p)
	if not lan_mode and result!=AIR:play_break_sfx(result,p)
	return result

func _player_dig_block(p: Vector3i) -> int:
	if selected_material() in [ITEM_WOOD_SWORD,ITEM_STONE_SWORD]: return AIR
	var kind:=block_at(p)
	if LAN_SESSION.hard_rock(kind):
		var tool:=selected_material()
		return dig_block(p,true,LAN_SESSION.mining_yields(kind,tool if tool_remaining(tool)>0 else 0))
	if kind not in SPECIES.WOODS or changes.has(p) or not trunk_tree_owner.has(p):
		return dig_block(p,true)
	var owner: Vector2i=trunk_tree_owner[p]
	var record: Dictionary=tree_records.get(owner,{})
	var trunks: Array=record.get("trunks",[])
	if trunks.size()<2 or trunks[0]!=p: return dig_block(p,true)
	var stems: Array[Vector3i]=[]
	var leaves: Array[Vector3i]=[]
	for pos: Vector3i in trunks:
		if not changes.has(pos) and trunk_tree_owner.get(pos)==owner and solid_at(pos)==kind:
			stems.append(pos)
	for pos: Vector3i in record.get("leaves",[]):
		if not changes.has(pos) and leaf_tree_owner.get(pos)==owner and solid_at(pos) in SPECIES.LEAVES and not lan_leaf_supported(pos,owner):
			leaves.append(pos)
	if stems.size()<2: return dig_block(p,true)
	var pivot:=Vector3(p)+Vector3(.5,0.0,.5)
	if falling_trees.size()<4 and chunks.has(sector_at(p)):
		var falling:=Node3D.new()
		add_child(falling)
		falling.position=pivot
		make_falling_tree_part(falling,stems,kind,pivot)
		make_falling_tree_part(falling,leaves,SPECIES.LEAVES[SPECIES.WOODS.find(kind)],pivot)
		var away:=pivot-player.position if is_instance_valid(player) else Vector3.RIGHT
		away.y=0.0
		if away.length_squared()<.01: away=Vector3.RIGHT
		var axis:=Vector3.UP.cross(away.normalized()).normalized()
		falling_trees.append({"node":falling,"axis":axis,"elapsed":0.0})
	var dirty: Dictionary={}
	var wet:=false
	var cells: Array[Vector3i]=[]
	cells.append_array(stems)
	cells.append_array(leaves)
	for pos: Vector3i in cells:
		changes[pos]=AIR
		grass_after_edit(pos)
		wet=wet or water_region(pos)
		for offset: Vector3i in [Vector3i.ZERO,Vector3i.LEFT,Vector3i.RIGHT,Vector3i.FORWARD,Vector3i.BACK]:
			dirty[sector_at(pos+offset)]=true
	for pos: Vector3i in stems:
		lan_queue_tree_decay_after_edit(pos)
		detach_solo_torches(pos)
		detach_solo_rug(pos+Vector3i.UP)
		drop_mined(pos,kind)
	for pos: Vector3i in leaves: maybe_drop_apple(pos)
	if wet: recompute_water(dirty)
	for key: Vector2i in dirty:
		if chunks.has(key): build_sector(key)
	hit_text="Árvore derrubada!"
	return kind

func advance_falling_trees(dt: float) -> void:
	for i in range(falling_trees.size()-1,-1,-1):
		var entry: Dictionary=falling_trees[i]
		var node: Node3D=entry["node"]
		var axis: Vector3=entry["axis"]
		entry["elapsed"]=float(entry["elapsed"])+dt
		var progress:=clampf(float(entry["elapsed"])/.9,0.0,1.0)
		node.basis=Basis(axis,progress*progress*PI*.50)
		if progress>=1.0:
			node.queue_free()
			falling_trees.remove_at(i)

func dig_block(p: Vector3i,to_ground: bool=false,yield_material: bool=true) -> int:
	var kind := block_at(p)
	if kind in [AIR,BEDROCK,WATER,LAVA]:
		return AIR
	if kind in STRUCTURE_BLOCKS: return dig_structure(p,kind,to_ground)
	var natural_leaf:=kind in SPECIES.LEAVES and not changes.has(p) and int(feature_blocks.get(p,AIR)) in SPECIES.LEAVES
	changes[p]=AIR
	detach_solo_torches(p)
	detach_solo_rug(p+Vector3i.UP)
	drop_detached_crop(p+Vector3i.UP)
	drop_detached_sapling(p+Vector3i.UP)
	if natural_leaf: maybe_drop_apple(p)
	grass_after_edit(p)
	rebuild_around(p)
	if kind in SPECIES.WOODS and trunk_tree_owner.has(p):lan_queue_tree_decay_after_edit(p)
	# Without shears, manual leaf removal only rolls natural apples/saplings.
	if yield_material and kind in [DIRT,STONE,GRASS,FARMLAND,WORKBENCH,COAL_ORE,IRON_ORE,SAND,HAY_BLOCK]+SPECIES.WOODS+SPECIES.PLANKS:
		var material:=DIRT if kind in [GRASS,FARMLAND] else kind
		if to_ground or inventory_room(material)<1: drop_mined(p,material)
		else: change_stock(material,1)
	return kind

func stock(kind: int) -> int:
	match kind:
		GRASS: return grass_count
		DIRT: return dirt_count
		STONE: return stone_count
		WOOD: return wood_count
		LEAVES: return leaf_count
		ITEM_APPLE: return apple_count
		ITEM_SAPLING: return sapling_count
		PLANKS: return plank_count
		ITEM_STICK: return stick_count
		ITEM_BUCKET: return bucket_count
		ITEM_WATER_BUCKET: return water_bucket_count
		ITEM_IRON_BUCKET,ITEM_IRON_WATER_BUCKET: return tool_durability.get(kind,[]).size()
		ITEM_CLUB: return club_durability.size()
		WORKBENCH: return workbench_count
		ITEM_WOOD_SWORD: return sword_durability.size()
		ITEM_SEED: return seed_count
		ITEM_CARROT: return carrot_count
		ITEM_RABBIT_HIDE: return rabbit_hide_count
		ITEM_WOLF_HIDE: return wolf_hide_count
		ITEM_WHEAT_SEED,ITEM_WHEAT,ITEM_POTATO_SEED,ITEM_POTATO,ITEM_BREAD,ITEM_WOOD_BOWL,ITEM_VEGETABLE_STEW: return int(farm_stock.get(kind,0))
		COAL_ORE: return coal_ore_count
		IRON_ORE: return iron_ore_count
		ITEM_IRON_INGOT: return iron_ingot_count
		ITEM_ARROW: return arrow_count
	if kind in NEW_TOOLS: return tool_durability.get(kind,[]).size()
	if kind in STRUCTURE_ITEMS+SPECIES.EXTRA_ITEMS: return int(structure_counts.get(kind,0))
	if kind==ITEM_CHARCOAL: return charcoal_count
	return 0

func torch_mount_supported(p: Vector3i,mount: int) -> bool:
	if mount<4 or mount>8 or block_at(p)!=AIR: return false
	var support:=p-TORCH_RULES.torch_normal(mount)
	ensure_dynamic_tree(sector_at(support))
	return block_at(support) in TORCH_RULES.TORCH_SUPPORT

# Legacy 0..3 torches remain as originally saved. New mounts drop with support.
func attached_torches(support: Vector3i) -> Array[Vector3i]:
	var out: Array[Vector3i]=[]
	for normal: Vector3i in TORCH_RULES.TORCH_NORMALS:
		var p:=support+normal
		var mount:=int(structure_orientation.get(p,0))
		if mount>=4 and mount<=8 and TORCH_RULES.torch_normal(mount)==normal and block_at(p)==TORCH: out.append(p)
	return out

func wall_sign_supported(p:Vector3i,mount:int)->bool:
	if not TORCH_RULES.wall_sign_mount(mount):return false
	var support:=p-TORCH_RULES.torch_normal(mount)
	ensure_dynamic_tree(sector_at(support))
	# A generated tree can be suppressed by neighboring construction after streaming.
	# Only player-placed wood is a stable backing; loose sand/foliage are excluded.
	return block_at(support) in TORCH_RULES.WALL_SIGN_SUPPORT and not generated_tree_cell(support)

func attached_wall_signs(support:Vector3i)->Array[Vector3i]:
	return TORCH_RULES.wall_sign_cells(support,block_at,structure_orientation)

func detach_solo_torches(support: Vector3i) -> void:
	if lan_mode: return
	for p: Vector3i in attached_torches(support): dig_structure(p,TORCH,true)
	for p:Vector3i in attached_wall_signs(support):dig_structure(p,WOOD_SIGN,true)

func rug_supported(p:Vector3i)->bool:
	return p.y>MIN_Y and p.y<=MAX_Y and block_at(p)==AIR and not flooded.has(p) and not water_target.has(p) and not crop_growth.has(p) and not plantings.has(p) and solid_at(p+Vector3i.DOWN) in TORCH_RULES.RUG_SUPPORT

func detach_solo_rug(cell:Vector3i)->void:
	if lan_mode or block_at(cell)!=RABBIT_RUG:return
	dig_structure(cell,RABBIT_RUG,true)

func place_block(p: Vector3i, kind: int, mount: int=4) -> bool:
	if kind not in [GRASS,DIRT,STONE,WOOD,LEAVES,PLANKS,WORKBENCH,DOOR,WINDOW_DOOR,RABBIT_RUG,WOOD_FENCE,WOOD_GATE,WOOD_LADDER,CHEST,FURNACE,TORCH,WOOD_STAIRS,COAL_ORE,IRON_ORE,BED,BED_LEATHER,SAND,GLASS,HAY_BLOCK,WOOD_SLAB,WOOD_ROOF,WOOD_SIGN]+SPECIES.EXTRA_PLACEABLE or stock(kind)<=0 or block_at(p) not in [AIR,WATER]:
		return false
	if p.x<MIN_X or p.x>=MAX_X or p.z<MIN_Z or p.z>=MAX_Z or p.y<=MIN_Y or p.y>MAX_Y:
		return false
	if kind==TORCH and not torch_mount_supported(p,mount): return false
	if kind==WOOD_SIGN and (mount<4 or mount>8 or (TORCH_RULES.wall_sign_mount(mount) and (not wall_sign_supported(p,mount) or block_at(p)!=AIR or water_target.has(p)))):return false
	if kind==RABBIT_RUG and not rug_supported(p):return false
	if kind==WOOD_ROOF and mount not in [TORCH_RULES.ROOF_MOUNT_NORMAL,TORCH_RULES.ROOF_MOUNT_INVERTED]:return false
	if kind==CHEST:
		var turn:=TORCH_RULES.chest_turn_toward(p,player.position,player.rotation.y) if is_instance_valid(player) else 0
		if mount==12: turn+=12
		if not TORCH_RULES.chest_placement_allowed(p,turn,block_at,structure_orientation):
			hit_text="Use Shift + direito para colocar um baú separado ao lado."
			return false
	if is_instance_valid(mob_manager) and mob_manager.call("occupies",p) and kind not in [TORCH,RABBIT_RUG]: return false
	var airborne_foot_block:=false
	if is_instance_valid(player) and kind not in [TORCH,RABBIT_RUG]:
		var top:=float(p.y)+1.0
		# Same capsule envelope as LAN, with only physics margin at the foot.
		var bridge_at_feet:=top<=player.position.y+.005
		if LAN_SESSION.placement_overlaps_player(p,player.position): return false
		var near_footprint:=absf(player.position.x-float(p.x)-.5)<.82 and absf(player.position.z-float(p.z)-.5)<.82
		airborne_foot_block=bridge_at_feet and top>=player.position.y-.25 and near_footprint and not player.is_on_floor() and not edge_anchor and not swimming
		if airborne_foot_block and airborne_support_placed: return false
	if is_instance_valid(goblin) and goblin_health>0 and kind not in [TORCH,RABBIT_RUG]:
		var npc_bounds:=AABB(goblin.position+Vector3(-.29,.02,-.29),Vector3(.58,1.58,.58))
		if npc_bounds.intersects(AABB(Vector3(p),Vector3.ONE)): return false
	if kind in BED_ITEMS:
		if lan_mode: return false
		var turn:=structure_turn(kind)
		var head:=p+bed_direction(turn)
		if not bed_cell_free(p) or not bed_cell_free(head):
			hit_text="A cama precisa de dois blocos secos e de chão firme."
			return false
		changes[head]=TORCH_RULES.bed_head(kind)
		structure_orientation[head]=turn
		grass_after_edit(head)
	if kind in DOOR_ITEMS:
		var top:=p+Vector3i.UP
		if is_instance_valid(mob_manager) and mob_manager.call("occupies",top): return false
		if top.y>MAX_Y or block_at(top) not in [AIR,WATER] or solid_at(p+Vector3i.DOWN)==AIR: return false
		if is_instance_valid(player):
			if LAN_SESSION.placement_overlaps_player(top,player.position): return false
		if is_instance_valid(goblin) and goblin_health>0:
			var mob_box:=AABB(goblin.position+Vector3(-.29,.02,-.29),Vector3(.58,1.58,.58))
			if mob_box.intersects(AABB(Vector3(top),Vector3.ONE)): return false
		lan_displace_water_source(top)
		changes[top]=TORCH_RULES.door_top(kind)
		structure_orientation[top]=structure_turn(kind)
		grass_after_edit(top)
	if kind in STRUCTURE_BLOCKS:
		structure_orientation[p]=TORCH_RULES.chest_turn_toward(p,player.position,player.rotation.y)+(12 if kind==CHEST and mount==12 else 0) if kind in [CHEST,FURNACE] and is_instance_valid(player) else structure_turn(kind)
		if kind==WOOD_ROOF and mount==TORCH_RULES.ROOF_MOUNT_INVERTED:structure_orientation[p]+=4
		if kind==WOOD_SIGN and TORCH_RULES.wall_sign_mount(mount):structure_orientation[p]=mount
		if kind==TORCH:
			structure_orientation[p]=mount
			torch_cells[p]=true
	lan_displace_water_source(p)
	changes[p]=kind
	if airborne_foot_block: airborne_support_placed=true
	grass_after_edit(p)
	_selected_hotbar_debit(kind)
	match kind:
		GRASS: grass_count-=1
		DIRT: dirt_count-=1
		STONE: stone_count-=1
		WOOD: wood_count-=1
		LEAVES: leaf_count-=1
		PLANKS: plank_count-=1
		WORKBENCH: workbench_count-=1
		COAL_ORE: coal_ore_count-=1
		IRON_ORE: iron_ore_count-=1
		_: 
			if kind in STRUCTURE_ITEMS+SPECIES.EXTRA_FULL_BLOCKS: change_stock(kind,-1)
	if kind in DOOR_ITEMS: rebuild_door_neighborhood(p)
	else: rebuild_around(p)
	if kind==CHEST:
		var pair:=chest_pair_for(p)
		if pair!=p:
			clear_chest_lid(pair)
			rebuild_around(pair)
			if open_chest_cells.has(pair): lan_chest_view_sync(p,true)
			if inventory_open and active_storage_kind==CHEST and active_storage_cell in [p,pair]: refresh_storage_panel()
	if kind in BED_ITEMS: rebuild_around(p+bed_direction(int(structure_orientation[p])))
	return true

func structure_turn(kind: int) -> int:
	if not is_instance_valid(player): return 0
	var facing: Vector3=-player.basis.z
	var angle:=atan2(facing.x,facing.z)
	var turn:=posmod(roundi(angle/(PI*.5)),4)
	return turn

func toggle_structure(p: Vector3i) -> bool:
	var kind:=block_at(p)
	if kind in DOOR_PARTS:
		var base:=p-Vector3i.UP if kind in TORCH_RULES.DOOR_TOPS else p
		var base_kind:=block_at(base)
		if base_kind not in TORCH_RULES.DOOR_BASES or block_at(base+Vector3i.UP)!=TORCH_RULES.door_top(base_kind):return false
		var open:=base_kind in TORCH_RULES.DOOR_OPEN_PARTS
		var item:=TORCH_RULES.door_item(base_kind)
		if open and is_instance_valid(player):
			var body_box:=AABB(player.position+Vector3(-.3,0,-.3),Vector3(.6,1.65,.6))
			if body_box.intersects(AABB(Vector3(base),Vector3(1,2,1))): return false
		changes[base]=item if open else item+1
		changes[base+Vector3i.UP]=TORCH_RULES.door_top(int(changes[base]))
		rebuild_door_neighborhood(base)
		hit_text="Porta fechada" if open else "Porta aberta"
		return true
	if kind in [WOOD_GATE,WOOD_GATE_OPEN]:
		var open:=kind==WOOD_GATE_OPEN
		if open and is_instance_valid(player):
			var body_box:=AABB(player.position+Vector3(-.3,0,-.3),Vector3(.6,1.65,.6))
			if body_box.intersects(AABB(Vector3(p),Vector3.ONE)): return false
		changes[p]=WOOD_GATE if open else WOOD_GATE_OPEN
		rebuild_around(p)
		hit_text="Portão fechado" if open else "Portão aberto"
		return true
	return false

func lan_apply_chest_state(cell: Vector3i,rows: Array,slots:Array=[]) -> void:
	var items:Dictionary={}
	for row in rows: items[int(row[0])]=[int(row[1]),[]]
	if items.is_empty():
		chest_contents.erase(cell)
		chest_slot_layouts.erase(cell)
	else:
		chest_contents[cell]=items
		chest_slot_layouts[cell]=CHEST_LAYOUT.reconcile(items,slots)
	if inventory_open and active_storage_kind==CHEST and cell in chest_group(active_storage_cell): refresh_storage_panel()

# Close every local view of a paired chest before a half is removed. A new
# view of the surviving half must be opened explicitly, with its new layout.
func lan_close_broken_chest(cell:Vector3i,peer:Vector3i)->void:
	if inventory_open and active_storage_kind==CHEST and active_storage_cell in [cell,peer]:set_inventory(false)
	for p:Vector3i in [cell,peer]:
		open_chest_cells.erase(p)
		clear_chest_lid(p)

func lan_chest_removed(cell: Vector3i) -> void:
	open_chest_cells.erase(cell)
	clear_chest_lid(cell)
	chest_contents.erase(cell)
	chest_slot_layouts.erase(cell)
	if inventory_open and active_storage_kind in [CHEST,FURNACE] and active_storage_cell==cell: set_inventory(false)
	elif inventory_open and active_storage_kind==CHEST: refresh_storage_panel()

func lan_apply_furnace_state(cell: Vector3i,state: Dictionary) -> void:
	if state.is_empty(): furnace_states.erase(cell)
	else: furnace_states[cell]=state.duplicate(true)
	furnace_fire_timer=.35
	if inventory_open and active_storage_kind==FURNACE and active_storage_cell==cell: refresh_storage_panel()

func lan_furnace_transfer_result(cell: Vector3i,serial: int,ok: bool) -> void:
	if furnace_pending_cell!=cell or furnace_pending_serial!=serial: return
	furnace_pending_serial=0
	if not ok: hit_text="Fornalha: transferência recusada. Confira os itens e tente novamente."
	if inventory_open and active_storage_kind==FURNACE: refresh_storage_panel()

func _apply_sign_text(cell:Vector3i,text:String) -> void:
	if text.is_empty():
		sign_texts.erase(cell)
		if sign_nodes.has(cell):
			sign_nodes[cell].queue_free()
			sign_nodes.erase(cell)
	else:
		sign_texts[cell]=text
		if sign_nodes.has(cell): sign_nodes[cell].text=text
	if is_instance_valid(player): advance_signs(.7)

func set_sign_text(cell:Vector3i,raw:String) -> bool:
	if block_at(cell)!=WOOD_SIGN: return false
	var text:=LAN_SESSION.STORE.clean_sign(raw)
	if lan_mode:
		if not is_instance_valid(lan): return false
		lan.call("request_sign",cell,text)
	else:
		if not text.is_empty() and not sign_texts.has(cell) and sign_texts.size()>=LAN_SESSION.STORE.MAX_SIGNS: return false
		_apply_sign_text(cell,text)
	return true

func lan_apply_sign(cell:Vector3i,text:String) -> void:
	_apply_sign_text(cell,LAN_SESSION.STORE.clean_sign(text))

func advance_signs(dt:float) -> void:
	sign_timer+=dt
	if sign_timer<.65: return
	sign_timer=0.0
	var nearby:Array[Vector3i]=[]
	for p:Vector3i in sign_texts:
		if chunks.has(sector_at(p)) and player.position.distance_squared_to(Vector3(p))<324.0: nearby.append(p)
	nearby.sort_custom(func(a:Vector3i,b:Vector3i): return player.position.distance_squared_to(Vector3(a))<player.position.distance_squared_to(Vector3(b)))
	if nearby.size()>32: nearby.resize(32)
	for p:Vector3i in sign_nodes.keys():
		if p not in nearby:
			sign_nodes[p].queue_free()
			sign_nodes.erase(p)
	for p:Vector3i in nearby:
		if sign_nodes.has(p): continue
		if block_at(p)!=WOOD_SIGN: continue
		var label:=Label3D.new()
		var turn:=int(structure_orientation.get(p,0))
		var wall:=TORCH_RULES.wall_sign_mount(turn)
		var yaw:=float(TORCH_RULES.sign_wall_turn(turn) if wall else turn)*PI*.5
		label.position=Vector3(p)+Vector3(.5,.5 if wall else .815,.5)+Vector3(0,0,.383 if wall else -.077).rotated(Vector3.UP,yaw)
		label.rotation.y=yaw+PI
		label.text=str(sign_texts[p])
		label.font_size=20
		label.pixel_size=.0055
		label.width=155
		label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		label.modulate=Color("#372c1d")
		label.outline_size=0
		label.no_depth_test=false
		add_child(label)
		sign_nodes[p]=label

func make_sign_editor() -> void:
	sign_dialog=ConfirmationDialog.new()
	sign_dialog.title="Editar placa"
	sign_dialog.ok_button_text="Salvar"
	var box:=VBoxContainer.new()
	box.custom_minimum_size=Vector2(340,70)
	var hint:=Label.new()
	hint.text="Escreva até 40 caracteres"
	box.add_child(hint)
	sign_entry=LineEdit.new()
	sign_entry.max_length=40
	sign_entry.placeholder_text="Ex.: Casa do Davi"
	box.add_child(sign_entry)
	sign_dialog.add_child(box)
	add_child(sign_dialog)
	sign_dialog.confirmed.connect(func():
		set_sign_text(editing_sign,sign_entry.text)
		Input.mouse_mode=Input.MOUSE_MODE_CAPTURED)
	sign_dialog.canceled.connect(func(): Input.mouse_mode=Input.MOUSE_MODE_CAPTURED)
	sign_dialog.close_requested.connect(func(): Input.mouse_mode=Input.MOUSE_MODE_CAPTURED)

func open_sign_editor(cell:Vector3i) -> void:
	cancel_mining()
	if not is_instance_valid(sign_dialog) or block_at(cell)!=WOOD_SIGN: return
	editing_sign=cell
	sign_entry.text=str(sign_texts.get(cell,""))
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	sign_dialog.popup_centered(Vector2i(380,170))
	sign_entry.grab_focus()

func lan_set_structure_orientation(cell: Vector3i,turn: int) -> void:
	if turn<0: structure_orientation.erase(cell)
	else: structure_orientation[cell]=turn if block_at(cell)==CHEST and TORCH_RULES.chest_orientation_valid(turn) else clampi(turn,0,8 if block_at(cell) in [TORCH,WOOD_SIGN] else (7 if block_at(cell)==WOOD_ROOF else 3))

func lan_update_torch_cell(cell: Vector3i,kind: int) -> void:
	if kind==TORCH:
		torch_cells[cell]=true
	else:
		torch_cells.erase(cell)
		if torch_lights.has(cell):
			torch_lights[cell].queue_free()
			torch_lights.erase(cell)

func advance_torches(dt: float) -> void:
	torch_timer+=dt
	if torch_timer<.7: return
	torch_timer=0.0
	var nearby: Array[Vector3i]=[]
	for p: Vector3i in torch_cells:
		if chunks.has(sector_at(p)) and player.position.distance_squared_to(Vector3(p))<576.0: nearby.append(p)
	nearby.sort_custom(func(a: Vector3i,b: Vector3i): return player.position.distance_squared_to(Vector3(a))<player.position.distance_squared_to(Vector3(b)))
	if nearby.size()>12: nearby.resize(12)
	for p: Vector3i in torch_lights.keys():
		if p not in nearby:
			torch_lights[p].queue_free()
			torch_lights.erase(p)
	for p: Vector3i in nearby:
		if torch_lights.has(p): continue
		var light:=OmniLight3D.new()
		light.light_color=Color("#ffb963")
		light.light_energy=1.35
		light.omni_range=7.0
		light.shadow_enabled=false
		light.position=Vector3(p)+TORCH_RULES.torch_transform(int(structure_orientation.get(p,0)))*Vector3(.5,.76,.5)
		add_child(light)
		torch_lights[p]=light

func player_on_ladder() -> bool:
	return ladder_near_position(player.position)

func ladder_near_position(pos: Vector3) -> bool:
	var base:=Vector3i(floori(pos.x),floori(pos.y+.6),floori(pos.z))
	for p: Vector3i in [base,base+Vector3i.DOWN,base+Vector3i.LEFT,base+Vector3i.RIGHT,base+Vector3i.FORWARD,base+Vector3i.BACK]:
		if block_at(p)==WOOD_LADDER and pos.distance_to(Vector3(p)+Vector3(.5,-.1,.5))<1.2: return true
	return false

func _paint_species_texture(atlas:Image,noise:FastNoiseLite)->void:
	# Distinguish species by both luminance and non-colour grain geometry:
	# ipê deeper irregular vertical grooves / broad leaves / narrow seams;
	# pine pale knot rings / needle cross-lines / spaced board joins.
	for sp:int in [1,2]:
		var pine:=sp==2
		var first:=15+(sp-1)*4
		for y in range(32):
			for x in range(32):
				var grain:=.91+noise.get_noise_2d(x*.85,y*.14)*.15
				if (x+floori(2.0*sin(float(y)*.32)))%(7 if pine else 4)==0:grain*=.66
				var bark:=Color("#ad8855" if pine else "#634334")*Color(grain,grain,grain,1)
				atlas.set_pixel(first*32+x,y,bark)
				var rings:=sin(Vector2(float(x)-15.5,float(y)-15.5).length()*(1.4 if pine else .85)+noise.get_noise_2d(x*.3,y*.3)*.45)
				var end_color:=Color("#e0bb7c" if pine else "#926343")
				atlas.set_pixel((first+1)*32+x,y,end_color.darkened(.26 if rings>.45 else .04))
				var foliage:=Color("#345344" if pine else "#9aab55")
				var detail:=noise.get_noise_2d(x*1.2,y*1.2)
				if pine:
					if posmod(x+y,6)==0 or posmod(x-y,9)==0:foliage=foliage.lightened(.25)
					elif detail<-.15:foliage=foliage.darkened(.22)
				else:
					if detail>.18:foliage=foliage.lightened(.22)
					elif detail<-.22:foliage=foliage.darkened(.24)
					if posmod(x+floori(y*.45),8)==0:foliage=foliage.darkened(.14)
				atlas.set_pixel((first+2)*32+x,y,foliage)
				var plank:=Color("#e0c18b" if pine else "#8b5239")
				var stripe:=.93+noise.get_noise_2d(x*.15,y*2.2)*.13
				if pine:
					var knot:=Vector2(float(x)-11,float(y)-13).length()
					if absf(knot-3.8)<.65 or absf(knot-6.6)<.6:stripe*=.68
					if y in [15,16]:stripe*=.62
				else:
					if y in [7,15,23]:stripe*=.55
					elif y%4==0:stripe*=.89
				atlas.set_pixel((first+3)*32+x,y,plank*Color(stripe,stripe,stripe,1))

func make_texture() -> ImageTexture:
	var atlas := Image.create(ATLAS_WIDTH,32,false,Image.FORMAT_RGB8)
	var tiles: Array[Image] = []
	var organic := FastNoiseLite.new()
	organic.seed=7919
	organic.frequency=.18
	var soil := FastNoiseLite.new()
	soil.seed=1927
	soil.frequency=.10
	for k in range(4):
		var tile := Image.create(32,32,false,Image.FORMAT_RGB8)
		for y in range(32):
			for x in range(32):
				var f := float(absi(hash(Vector3i(x,y,k)))%19)/18.0
				var v := 0.82+f*.18
				var base: Color = COLORS[k+1]
				if k==0:
					# Fine, irregular natural-looking flecks, no repeated grass symbols.
					base=Color("#91b36a")
					v=.9+organic.get_noise_2d(x,y*1.55)*.17+(f-.5)*.13
					if organic.get_noise_2d(x*2.7,y*1.1)>.4: v-=.09
				elif k==1:
					# Broader earth clusters, with subtle specks rather than aligned dots.
					base=Color("#8b6248")
					v=.89+soil.get_noise_2d(x,y)*.22+(f-.5)*.12
					if organic.get_noise_2d(x+43,y+19)>.48: v+=.07
				tile.set_pixel(x,y,base*Color(v,v,v,1))
		tiles.append(tile)
		atlas.blit_rect(tile,Rect2i(0,0,32,32),Vector2i(k*32,0))
	atlas.blit_rect(tiles[1],Rect2i(0,0,32,32),Vector2i(128,0))
	for x in range(32):
		for y in range(5+(x%3)):
			atlas.set_pixel(128+x,y,tiles[0].get_pixel(x,y))
	for k in range(5,7):
		for y in range(32):
			for x in range(32):
				var base:=Color("#916337") if k==5 else Color("#63864d")
				var r := float(absi(hash(Vector3i(x,y,k)))%21)/20.0
				var v:=.82+r*.18
				if k==5 and organic.get_noise_2d(x*1.1,y*.18)>.15: v*=.75
				if k==6:
					v+=organic.get_noise_2d(x*1.7,y*1.7)*.22
				atlas.set_pixel(k*32+x,y,base*Color(v,v,v,1))
	# Continuous horizontal wood grain, not masonry joints.
	for y in range(32):
		for x in range(32):
			var grain:=.94+organic.get_noise_2d(x*.16,y*2.9)*.17
			grain+=.035*sin(float(y)*2.3+sin(float(x)*.23)*1.5)
			if y==10 or y==21: grain*=.69
			elif y==11 or y==22: grain*=1.05
			atlas.set_pixel(224+x,y,Color("#c4a271")*Color(grain,grain,grain,1))
	# Bench sides with dark legs and thicker worktop; top has a worn timber surface.
	for y in range(32):
		for x in range(32):
			var wood:=atlas.get_pixel(224+x,y)
			var side:=wood.darkened(.15)
			if y<6: side=wood.lightened(.08)
			elif x<4 or x>27: side=wood.darkened(.40)
			elif y>=26: side=wood.darkened(.30)
			atlas.set_pixel(256+x,y,side)
			var top:=wood.lightened(.06)
			if x==3 or x==28 or y==3 or y==28: top=wood.darkened(.30)
			atlas.set_pixel(288+x,y,top)
	# Ores use stone with fractured embedded clusters, not a uniform painted cube.
	for tile in range(10,12):
		atlas.blit_rect(tiles[2],Rect2i(0,0,32,32),Vector2i(tile*32,0))
		var mineral:=Color("#3e4246") if tile==10 else Color("#b98352")
		for point: Vector2i in [Vector2i(7,9),Vector2i(21,7),Vector2i(15,19),Vector2i(25,24),Vector2i(5,26)]:
			for dy in range(-3,4):
				for dx in range(-4,5):
					if absi(dx)+absi(dy)>4+absi(hash(Vector3i(point.x+dx,point.y+dy,tile)))%2: continue
					var x:=point.x+dx
					var y:=point.y+dy
					if x<=0 or y<=0 or x>=31 or y>=31: continue
					var v:=.82+float(absi(hash(Vector3i(x,y,tile)))%15)*.025
					atlas.set_pixel(tile*32+x,y,mineral*Color(v,v,v,1))
	# One-pixel perimeter and a subtle inner highlight; no extra mesh geometry.
	for k in range(12):
		for y in range(32):
			for x in range(32):
				var px := k*32+x
				var color := atlas.get_pixel(px,y)
				if x==0 or y==0 or x==31 or y==31:
					color=color.darkened(.20)
				elif x==1 or y==1:
					color=color.lightened(.045)
				else:
					continue
				atlas.set_pixel(px,y,color)
	for y in range(32):
		for x in range(32):
			var grain:=.88+float(absi(hash(Vector2i(x,y)))%19)/90.0
			atlas.set_pixel(384+x,y,Color("#d6bd82")*Color(grain,grain,grain,1))
	for y in range(32):
		for x in range(32):
			var strand:=.81+float(absi(hash(Vector2i(x,y)))%17)*.016
			# Distinct fiber ridges and two dark binding ropes for readability.
			var color:=Color("#c99a35").lightened((strand-.8)*.7)
			if y in [7,8,23,24]: color=Color("#8b6339")
			elif y%3==0: color=color.darkened(.17)
			if x in [0,31] or y in [0,31]: color=color.darkened(.17)
			atlas.set_pixel(416+x,y,color)
	# Neutral finely grained, seamless rabbit pelt / padded fabric.
	# Avoid the plank seams, ochre wood multiplication and high gloss.
	for y in range(32):
		for x in range(32):
			var a:=posmod(x,31)
			var b:=posmod(y,31)
			var fleck:=float(absi(hash(Vector3i(a,b,75)))%19)/18.0
			var weave:=.90+(fleck-.5)*.14+organic.get_noise_2d(a*1.7,b*1.7)*.10
			if (a+b)%4==0:weave-=.035
			atlas.set_pixel((BED_PELT_TILE-1)*32+x,y,Color(weave,weave,weave,1.0))
	_paint_species_texture(atlas,organic)
	return ImageTexture.create_from_image(atlas)

func make_glass_texture() -> ImageTexture:
	var img:=Image.create(32,32,false,Image.FORMAT_RGBA8)
	for y in range(32):
		for x in range(32):
			var border:=x==0 or y==0 or x==31 or y==31
			var reflection:bool=absi(x-y-8)<=1 and x>9 and x<24
			img.set_pixel(x,y,Color(.68,.90,.97,.78) if border else (Color(.9,.98,1,.40) if reflection else Color(.70,.87,.95,.14)))
	return ImageTexture.create_from_image(img)

func update_target() -> void:
	var origin := camera.global_position
	var query := PhysicsRayQueryParameters3D.create(origin,origin-camera.global_transform.basis.z*5.0,7|TORCH_RAY_LAYER,[player.get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	target_text="—"
	if not hit.is_empty():
		if hit.collider.has_meta("lan_peer"):
			target_text=str(hit.collider.get_meta("lan_label","Jogador LAN"))
			return
		if hit.collider.has_meta("creature_id") and is_instance_valid(mob_manager):
			target_text=mob_manager.call("target_name",hit.collider)
			return
		if hit.collider==goblin:
			target_text="%s %d/100" % [goblin_display_name(),goblin_health]
			return
		if hit.collider.has_meta("crop_cell"):
			var crop_cell: Vector3i=hit.collider.get_meta("crop_cell")
			target_text="%s %d%%" % [item_name(int(CROP_FOOD.get(crop_kinds.get(crop_cell,ITEM_SEED),ITEM_CARROT))),mini(100,roundi(float(crop_growth.get(crop_cell,0.0))*2.5))]
			return
		if hit.collider.has_meta("sapling_cell"):
			target_text="Muda plantada"
			return
		var point: Vector3=hit.position-hit.normal*.015
		var kind := block_at(Vector3i(floori(point.x),floori(point.y),floori(point.z)))
		target_text=item_name(kind)

func dry_spawn_column(x: int,z: int) -> Vector3:
	var start:=inferno_column(x,z).y-1 if terrain_generation in [11,12] else MAX_Y
	for y in range(start,MIN_Y-1,-1):
		var floor_cell:=Vector3i(x,y,z)
		var floor_kind:=block_at(floor_cell)
		if terrain_generation in [11,12] and (inferno_lava_cell(floor_cell) or inferno_lava_cell(floor_cell+Vector3i.UP)):return Vector3.INF
		if floor_kind in [AIR,WATER]: continue
		# Thin doors, ladders, beds, gates and other partial structures are not safe floors.
		if floor_kind in [GRASS,DIRT,STONE,BEDROCK,WOOD,LEAVES,PLANKS,WORKBENCH,FURNACE,COAL_ORE,IRON_ORE,SAND,GLASS,HAY_BLOCK]+SPECIES.EXTRA_FULL_BLOCKS and block_at(floor_cell+Vector3i.UP)==AIR and block_at(floor_cell+Vector3i.UP*2)==AIR:
			var point:=Vector3(x+.5,y+1.05,z+.5)
			if position_is_clear(point): return point
		break
	return Vector3.INF

func safe_spawn() -> Vector3:
	var fallback:=Vector3.INF
	for radius in range(17):
		for z in range(-radius,radius+1):
			for x in range(-radius,radius+1):
				if maxi(absi(x),absi(z))!=radius: continue
				var candidate:=dry_spawn_column(x,z)
				if not candidate.is_finite(): continue
				if not fallback.is_finite(): fallback=candidate
				if absi(floori(candidate.y)-1-height_at(x,z))<=2: return candidate
		if radius>=8 and fallback.is_finite(): return fallback
	# Fully rebuilt/flooded origin: probe distant terrain rather than respawn inside the obstruction.
	for radius: int in [24,32,48,64,96,128,256,512,1024,2048]:
		for direction: Vector2i in [Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1),Vector2i(1,1),Vector2i(-1,-1),Vector2i(1,-1),Vector2i(-1,1)]:
			var candidate:=dry_spawn_column(direction.x*radius,direction.y*radius)
			if candidate.is_finite(): return candidate
	if terrain_generation in [11,12]:
		# Never spawn above the sealed ceiling, even after extreme edits.
		return Vector3(.5,float(height_at(0,0))+1.05,.5)
	return Vector3(.5,float(MAX_Y)+1.05,.5)

func fall_damage(distance: float) -> int:
	return maxi(0,roundi(distance)-3)*10

func apply_damage(amount: int, reason: String="Dano de queda") -> void:
	if creative_mode:return
	if amount<=0: return
	var awaiting_fall_death:bool=lan_mode and is_instance_valid(lan) and not lan.hosting and health<=amount
	if not awaiting_fall_death:play_game_sfx("pain")
	if sleep_phase in [1,2,3,4]: cancel_sleep_presentation()
	regeneration_timer=-HUNGER_RULES.DAMAGE_DELAY
	health=maxi(0,health-amount)
	hit_flash=.55
	if is_instance_valid(hotbar): hotbar.call("flash_damage",amount)
	hit_text="%s: %d" % [reason,amount]
	if health==0:
		if lan_mode and is_instance_valid(lan) and not lan.hosting:
			# Fall damage is measured locally, but the host selects the respawn.
			health=1
			lan.request_fall_death()
			update_health()
			return
		lan_crouching=false
		player_knockback_timer=0.0
		player_knockback=Vector3.ZERO
		lan_clear_player_contact()
		health=100
		reset_survival()
		player.position=respawn_position()
		ensure_near(player.position)
		player.velocity=Vector3.ZERO
		fall_tracking=false
		edge_anchor=false
		hit_text="Você renasceu na cama." if bed_safe_position(bed_respawn).is_finite() else "Você morreu e voltou ao nascimento."
	update_health()

func reset_survival() -> void:
	lava_elapsed=0.0
	cancel_food_eating()
	regeneration_timer=-HUNGER_RULES.DAMAGE_DELAY
	suffocation_timer=0.0
	hunger=100.0
	oxygen=100.0
	drown_timer=0.0
	starving_timer=0.0

# World-volume check, independent of which meshes the host has loaded. Dense
# cuboids are full, partial solids follow their actual mesh dimensions, while
# foliage, torches, open/thin decorations and hollow chests remain breathable.
func suffocation_solid_point(pos: Vector3) -> bool:
	var cell:=Vector3i(floori(pos.x),floori(pos.y),floori(pos.z))
	var kind:=solid_at(cell)
	if kind==FARMLAND:return pos.y-float(cell.y)<FARMLAND_HEIGHT
	if kind in [GRASS,DIRT,STONE,BEDROCK,WOOD,PLANKS,WORKBENCH,COAL_ORE,IRON_ORE,SAND,GLASS,HAY_BLOCK]+SPECIES.EXTRA_WOODS+SPECIES.EXTRA_PLANKS: return true
	if kind not in [FURNACE,WOOD_SLAB,WOOD_STAIRS,WOOD_ROOF]: return false
	var local:=pos-Vector3(cell)
	if kind==FURNACE: return local.x>.025 and local.x<.975 and local.z>.025 and local.z<.975
	if kind==WOOD_SLAB: return local.y<.5
	var turn:=village_roof_turn(cell) if kind==WOOD_ROOF else int(structure_orientation.get(cell,0))
	if kind==WOOD_ROOF:
		local=roof_rotate_cardinal(local-Vector3(.5,0,.5),-turn)+Vector3(.5,0,.5)
		return (1.0-local.y if turn>=4 else local.y)<local.z
	var yaw:=float(posmod(turn,4))*PI*.5
	local=(local-Vector3(.5,0,.5)).rotated(Vector3.UP,-yaw)+Vector3(.5,0,.5)
	if kind==WOOD_STAIRS: return local.y<.5 or local.z>.5
	return false

func head_embedded_in_solid(head: Vector3) -> bool:
	if not head.is_finite() or head.y<MIN_Y or head.y>MAX_Y+1: return false
	var cell:=Vector3i(floori(head.x),floori(head.y),floori(head.z))
	ensure_dynamic_tree(sector_at(cell))
	if not suffocation_solid_point(head): return false
	# Require the entire small head core, not a capsule edge or nearby wall.
	# The probes also work across the seam of two adjacent solid blocks.
	for offset: Vector3 in [Vector3(.075,0,0),Vector3(-.075,0,0),Vector3(0,0,.075),Vector3(0,0,-.075),Vector3(0,.06,0),Vector3(0,-.06,0)]:
		var point:=head+offset
		var other:=Vector3i(floori(point.x),floori(point.y),floori(point.z))
		if sector_at(other)!=sector_at(cell): ensure_dynamic_tree(sector_at(other))
		if not suffocation_solid_point(point): return false
	return true

func survival_head_center(feet: Vector3,crouched: bool) -> Vector3:
	# The camera may lean across an edge, but the player's head center does not.
	return feet+Vector3.UP*(1.35 if crouched else 1.52)

func advance_suffocation(dt: float,embedded: bool) -> void:
	if lan_mode: return # LAN authority owns the only damage clock.
	var result:=SUFFOCATION.advance(suffocation_timer,dt,embedded)
	suffocation_timer=result.x
	if int(result.y)>0: apply_damage(int(result.y),"Sufocamento")

func advance_survival(dt: float,head_under: bool,moving: bool,running: bool,embedded: bool=false) -> void:
	if head_under:
		oxygen=maxf(0.0,oxygen-dt*(100.0/15.0))
		if oxygen<=0.0:
			drown_timer+=dt
			if drown_timer>=1.0:
				drown_timer-=1.0
				apply_damage(10,"Afogamento")
	else:
		oxygen=minf(100.0,oxygen+dt*25.0)
		drown_timer=0.0
	hunger=maxf(0.0,hunger-dt*HUNGER_RULES.activity(moving,running))
	if hunger<=0.0:
		starving_timer+=dt
		if starving_timer>=5.0:
			starving_timer-=5.0
			apply_damage(5,"Fome")
	else:
		starving_timer=0.0

	# Food itself never heals. A safe, well-fed player recovers slowly.
	var recovery:=HUNGER_RULES.regenerate(regeneration_timer,dt,health,hunger,not head_under and not embedded and oxygen>=99.99)
	regeneration_timer=recovery.x
	if recovery.y>0:
		health=mini(100,health+int(recovery.y))
		hunger=maxf(0.0,hunger-recovery.z)
		update_health()

func update_health() -> void:
	if is_instance_valid(hotbar):
		hotbar.call("set_health",health)
		hotbar.call("set_protection",armor_protection())

func recover_player() -> void:
	if lan_mode and (not is_instance_valid(lan) or not bool(lan.get("ready_for_play"))): return
	player.position=safe_spawn()
	ensure_near(player.position)
	player.velocity=Vector3.ZERO
	fall_tracking=false
	edge_anchor=false
	set_menu(false)
	hit_text="Você voltou a um local seguro."

func load_player_name(path:String=PLAYER_NAME_PATH)->String:
	var config:=ConfigFile.new()
	if config.load(path)!=OK:return ""
	return LAN_SESSION.STORE.clean_name(str(config.get_value("player","name","")))

func save_player_name(raw:String,path:String=PLAYER_NAME_PATH)->bool:
	var name:=LAN_SESSION.STORE.clean_name(raw)
	var config:=ConfigFile.new()
	config.set_value("player","name",name)
	return config.save(path)==OK

func _save_name_from_menu()->void:
	var clean:=LAN_SESSION.STORE.clean_name(player_name_entry.text)
	if not save_player_name(clean):
		player_name_status.text="Não foi possível guardar seu nome."
		return
	player_name_entry.text=clean
	if is_instance_valid(lan_nickname):lan_nickname.text=clean
	player_name_status.text="Nome salvo neste dispositivo." if not clean.is_empty() else "Sem apelido novo; nome padrão da sessão."
	player_name_entry.release_focus()

func play_game_sfx(event:String,source:Variant=null)->bool:
	if not is_instance_valid(game_sfx):return false
	var listener:=camera.global_position if is_instance_valid(camera) else Vector3.ZERO
	return bool(game_sfx.play(event,source,listener))

func play_break_sfx(kind:int,cell:Vector3i)->void:
	if kind not in [AIR,WATER,BEDROCK]:
		play_game_sfx(GAME_SFX.break_event(kind),Vector3(cell)+Vector3.ONE*.5)

# Animation calls only at accepted bite beats (solo and authoritative LAN).
func notify_food_chew(source:Variant=null)->void:
	play_game_sfx("chew",source)

func make_sfx_volume_option(parent:Container)->void:
	# Share the graphics settings row. A second full-height row pushes the
	# expanded pause menu beyond a 720p window on some font metrics.
	var row:Container=view_distance_choice.get_parent() if is_instance_valid(view_distance_choice) else HBoxContainer.new()
	if row.get_parent()==null:parent.add_child(row)
	var label:=Label.new();label.text="Som";label.tooltip_text="Volume dos efeitos";MENU_STYLE.label(label)
	row.add_child(label)
	sfx_volume_choice=OptionButton.new();sfx_volume_choice.name="LocalEffectsVolume"
	sfx_volume_choice.custom_minimum_size.x=94
	sfx_volume_choice.add_theme_font_size_override("font_size",16)
	for option:Array in [["Desligado",0],["Baixo",25],["Médio",45],["Normal",65],["Alto",85],["Máximo",100]]:
		sfx_volume_choice.add_item(option[0],option[1])
	var best:=0;var nearest:=INF
	for i in range(sfx_volume_choice.item_count):
		var diff:=absf(float(sfx_volume_choice.get_item_id(i))*.01-float(game_sfx.level))
		if diff<nearest:nearest=diff;best=i
	sfx_volume_choice.select(best)
	sfx_volume_choice.item_selected.connect(func(index:int):game_sfx.set_level(float(sfx_volume_choice.get_item_id(index))*.01))
	sfx_volume_choice.tooltip_text="Som local neste aparelho (não altera a partida LAN)."
	row.add_child(sfx_volume_choice)

# At ~2 Hz, choose just the nearest living wolf and goblin. The shared
# spatial pool and per-effect cooldown stop overlapping roars/spam.
func advance_game_sfx(dt:float)->void:
	if not is_instance_valid(game_sfx) or game_sfx.level<=0.0 or not is_instance_valid(player) or not is_instance_valid(camera):return
	if (menu_open and not lan_mode) or lan_exit_pending or lan_disconnected or (lan_mode and (not is_instance_valid(lan) or not lan.ready_for_play)):return
	sfx_nearby_tick-=dt
	sfx_ambient_tick-=dt
	if sfx_nearby_tick<=0.0:
		sfx_nearby_tick=.5
		var nearest_wolf:=Vector3.INF
		var best:=144.0
		var ear:=camera.global_position
		if is_instance_valid(mob_manager):
			for entry:Dictionary in mob_manager.creatures.values():
				if entry.get("species","")!="wolf" or int(entry.get("hp",0))<=0:continue
				var body:Node3D=entry.get("body")
				if not is_instance_valid(body):continue
				var point:=body.global_position+Vector3.UP*.55
				var d:=ear.distance_squared_to(point)
				if d<best:best=d;nearest_wolf=point
		if nearest_wolf.is_finite():play_game_sfx("wolf",nearest_wolf)
		if is_instance_valid(goblin) and goblin.visible and goblin_health>0:
			var point:=goblin.global_position+Vector3.UP*1.0
			if ear.distance_squared_to(point)<169.0:play_game_sfx("goblin",point)
	# Optional sparse natural ambience, never loops: only exposed terrain,
	# or nearby actual water, no expensive area scan or music.
	if sfx_ambient_tick<=0.0:
		sfx_ambient_tick=8.0+game_sfx.random.randf_range(0.0,3.0)
		var feet:=player.global_position
		var cell:=Vector3i(floori(feet.x),floori(feet.y),floori(feet.z))
		if in_water(camera.global_position):return
		for offset:Vector3i in [Vector3i(0,-1,0),Vector3i(2,-1,0),Vector3i(-2,-1,0),Vector3i(0,-1,2),Vector3i(0,-1,-2)]:
			var wet:=cell+offset
			if block_at(wet)==WATER:
				play_game_sfx("stream",Vector3(wet)+Vector3.ONE*.5)
				return
		if feet.y<float(height_at(cell.x,cell.z))+.4:return
		var biome:=biome_at(cell.x,cell.z) if world_biomes else 0
		var daylight:=day_clock<DAY_SECONDS
		if daylight and biome in [0,1]:
			play_game_sfx("bird",feet+Vector3(4,3,-4))
		elif biome in [2,3,4]:
			play_game_sfx("wind",feet+Vector3(3,1,2))

# The front menu shares the established world/LAN selectors, but deliberately
# never builds a player, terrain, inventory meshes, or simulation.
func make_front_menu()->void:
	var canvas:=CanvasLayer.new()
	add_child(canvas)
	var root:=Control.new()
	canvas.add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var background:=ColorRect.new()
	background.color=Color("#263f36")
	background.mouse_filter=Control.MOUSE_FILTER_IGNORE
	root.add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pause_panel=PanelContainer.new()
	root.add_child(pause_panel)
	MENU_STYLE.panel(pause_panel)
	var box:=VBoxContainer.new()
	box.add_theme_constant_override("separation",9)
	pause_panel.add_child(box)
	var title:=Label.new()
	title.text="Reino Goblin "+str(ProjectSettings.get_setting("application/config/version",""))
	title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	MENU_STYLE.label(title,true)
	box.add_child(title)
	var intro:=Label.new()
	intro.text="Escolha como jogar"
	intro.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	MENU_STYLE.label(intro)
	box.add_child(intro)
	var grid:=GridContainer.new()
	grid.columns=2
	grid.add_theme_constant_override("h_separation",10)
	grid.add_theme_constant_override("v_separation",8)
	box.add_child(grid)
	resume_menu_button=menu_button(grid,"Jogar sozinho","world",show_world_menu)
	menu_button(grid,"Hospedar LAN","host",show_lan_menu.bind(true))
	menu_button(grid,"Entrar LAN","join",show_lan_menu.bind(false))
	inferno_entry_button=menu_button(grid,"Inferno","flame",show_inferno_menu)
	menu_button(grid,"Atualizações","gear",func():updater.call("check_updates"))
	performance_button=menu_button(grid,"Diagnóstico: desligado","gear",_toggle_performance_log)
	performance_logger.ensure_identity()
	_update_performance_button()
	menu_button(grid,"Arquivos de diagnóstico","gear",_open_performance_folder)
	make_view_distance_option(box)
	make_sfx_volume_option(box)
	var name_row:=HBoxContainer.new()
	var name_label:=Label.new()
	name_label.text="Seu nome"
	MENU_STYLE.label(name_label)
	name_row.add_child(name_label)
	player_name_entry=LineEdit.new()
	player_name_entry.name="PlayerName"
	player_name_entry.placeholder_text="Ex.: Cleber, Davi"
	player_name_entry.max_length=16
	player_name_entry.text=load_player_name()
	player_name_entry.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	name_row.add_child(player_name_entry)
	player_name_entry.text_submitted.connect(func(_value:String):_save_name_from_menu())
	var name_save:=Button.new()
	name_save.text="Salvar"
	name_save.pressed.connect(_save_name_from_menu)
	name_row.add_child(name_save)
	box.add_child(name_row)
	player_name_status=Label.new()
	player_name_status.text="O nome aparece para os outros jogadores."
	MENU_STYLE.label(player_name_status)
	box.add_child(player_name_status)
	install_button=menu_button(box,"Instalar atualização","download",func():updater.call("download_and_install"))
	install_button.disabled=true
	update_label=Label.new()
	update_label.custom_minimum_size.x=380
	update_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	MENU_STYLE.label(update_label)
	box.add_child(update_label)
	menu_button(box,"Fechar jogo","exit",_save_and_quit)
	make_world_menu(root)
	make_lan_menu(root)
	make_inferno_menu(root)
	get_viewport().size_changed.connect(fit_game_menus)
	fit_game_menus.call_deferred()
	resume_menu_button.grab_focus()

# A separate family of saves and parties; nothing opens until a play button.
func make_inferno_menu(root:Control)->void:
	inferno_menu=PanelContainer.new()
	root.add_child(inferno_menu)
	MENU_STYLE.panel(inferno_menu)
	var box:=VBoxContainer.new()
	box.add_theme_constant_override("separation",10)
	inferno_menu.add_child(box)
	var heading:=Label.new()
	heading.text="Inferno"
	heading.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	MENU_STYLE.label(heading,true)
	box.add_child(heading)
	var hint:=Label.new()
	hint.text="Um reino separado. Seus mundos normais permanecem intactos."
	hint.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	hint.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	hint.custom_minimum_size.x=410
	MENU_STYLE.label(hint)
	box.add_child(hint)
	menu_button(box,"Jogar sozinho no Inferno","play",show_world_menu.bind(true))
	menu_button(box,"Hospedar Inferno LAN","host",show_lan_menu.bind(true,true))
	menu_button(box,"Entrar no Inferno LAN","join",show_lan_menu.bind(false,true))
	menu_button(box,"Voltar ao menu principal","back",close_inferno_menu)
	inferno_menu.hide()

func show_inferno_menu()->void:
	if not front_menu_only or not is_instance_valid(inferno_menu):return
	pause_panel.hide()
	inferno_menu.show()
	fit_game_menus.call_deferred()
	var controls:=inferno_menu.find_children("*","Button",true,false)
	if not controls.is_empty():controls[0].grab_focus()

func close_inferno_menu()->void:
	if not is_instance_valid(inferno_menu):return
	inferno_menu.hide()
	pause_panel.show()
	inferno_entry_button.grab_focus()

func start_front_menu()->void:
	front_menu_only=true
	terrain_generation=0
	menu_open=true
	set_physics_process(false)
	get_tree().auto_accept_quit=false
	get_window().title="Reino Goblin "+str(ProjectSettings.get_setting("application/config/version",""))
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	make_front_menu()
	updater=UPDATER.new()
	add_child(updater)
	updater.connect("status_changed",on_update_state)
	updater.connect("install_ready",install_update)
	on_update_state(updater.get_state())

func make_menu(canvas: CanvasLayer) -> void:
	var root := Control.new()
	canvas.add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter=Control.MOUSE_FILTER_IGNORE
	hotbar=HOTBAR.new()
	root.add_child(hotbar)
	hotbar.mouse_filter=Control.MOUSE_FILTER_IGNORE
	hotbar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	hotbar.offset_left=-250
	hotbar.offset_right=250
	hotbar.offset_top=-164
	hotbar.offset_bottom=-12
	hotbar.call("set_atlas",material.albedo_texture)
	hotbar.set_drag_forwarding(_hotbar_drag,_hotbar_accept_drop,_hotbar_receive_drop)
	update_health()
	pause_panel=PanelContainer.new()
	root.add_child(pause_panel)
	pause_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	pause_panel.offset_left=-292
	pause_panel.offset_right=292
	pause_panel.offset_top=-260
	pause_panel.offset_bottom=260
	MENU_STYLE.panel(pause_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation",8)
	pause_panel.add_child(box)
	var title := Label.new()
	title.text="Reino Goblin 0.1.116"
	title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	MENU_STYLE.label(title,true)
	box.add_child(title)
	menu_subtitle=Label.new()
	menu_subtitle.name="WorldMenuSubtitle"
	update_menu_subtitle()
	menu_subtitle.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	menu_subtitle.clip_text=true
	menu_subtitle.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	MENU_STYLE.label(menu_subtitle)
	box.add_child(menu_subtitle)
	if lan_mode:
		active_lan_name_row=HBoxContainer.new()
		box.add_child(active_lan_name_row)
		active_lan_title_field=world_title_field(active_lan_name_row,"Nome deste mapa LAN (só no anfitrião)")
		active_lan_rename_button=menu_button(active_lan_name_row,"Salvar nome","save",rename_active_lan_world)
		active_lan_title_field.text_submitted.connect(func(_value:String):rename_active_lan_world())
		active_lan_name_row.hide()
	make_view_distance_option(box)
	make_sfx_volume_option(box)
	var grid:=GridContainer.new()
	grid.columns=2
	grid.add_theme_constant_override("h_separation",10)
	grid.add_theme_constant_override("v_separation",10)
	box.add_child(grid)
	resume_menu_button=menu_button(grid,"Continuar","play",func():set_menu(false))
	if not lan_mode:
		menu_button(grid,"Meus mundos","world",show_world_menu.bind(SEEDS.is_inferno(terrain_generation)))
		menu_button(grid,"Criar LAN","host",show_lan_menu.bind(true,SEEDS.is_inferno(terrain_generation)))
		menu_button(grid,"Entrar LAN","join",show_lan_menu.bind(false,SEEDS.is_inferno(terrain_generation)))
	else:
		lan_rules_button=menu_button(grid,"Regras da partida","gear",show_lan_rules)
		lan_rules_button.hide()
	menu_button(grid,"Local seguro","home",recover_player)
	menu_button(grid,"Atualizações","gear",func():updater.call("check_updates"))
	menu_button(grid,"Salvar e voltar ao menu","exit",_save_to_main_menu)
	performance_button=menu_button(grid,"Diagnóstico: desligado","gear",_toggle_performance_log)
	performance_logger.ensure_identity()
	_update_performance_button()
	menu_button(grid,"Arquivos de diagnóstico","gear",_open_performance_folder)
	# Keep the expanded pause menu legible within the existing desktop height.
	grid.add_theme_constant_override("v_separation",6)
	for child:Node in grid.get_children():
		if child is Button:child.custom_minimum_size.y=46
	if not lan_mode:
		var name_row:=HBoxContainer.new()
		var name_label:=Label.new()
		name_label.text="Seu nome"
		MENU_STYLE.label(name_label)
		name_row.add_child(name_label)
		player_name_entry=LineEdit.new()
		player_name_entry.name="PlayerName"
		player_name_entry.placeholder_text="Ex.: Kleber, Davi, Paulo"
		player_name_entry.max_length=16
		player_name_entry.text=load_player_name()
		player_name_entry.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		name_row.add_child(player_name_entry)
		player_name_entry.text_submitted.connect(func(_value:String):_save_name_from_menu())
		var name_save:=Button.new()
		name_save.text="Salvar"
		name_save.pressed.connect(_save_name_from_menu)
		name_row.add_child(name_save)
		box.add_child(name_row)
		player_name_status=Label.new()
		player_name_status.text="O nome aparece para os outros jogadores."
		MENU_STYLE.label(player_name_status)
		box.add_child(player_name_status)
	install_button=menu_button(box,"Instalar atualização","download",func():updater.call("download_and_install"))
	install_button.disabled=true
	update_label=Label.new()
	update_label.custom_minimum_size.x=380
	update_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	update_label.text="Instalada: " + str(ProjectSettings.get_setting("application/config/version", ""))
	update_label.text+="\nAtualizações do Reino Goblin"
	MENU_STYLE.label(update_label)
	box.add_child(update_label)
	if not lan_mode:
		unsaved_exit_button=menu_button(box,"Sair sem salvar (preservar arquivo anterior)","exit",func():
			if unsaved_exit_button.text=="Confirmar sair sem salvar": get_tree().quit()
			else: unsaved_exit_button.text="Confirmar sair sem salvar")
		unsaved_exit_button.hide()
	pause_panel.hide()
	if lan_mode:make_lan_rules_menu(root)
	if not lan_mode:
		make_world_menu(root)
		make_lan_menu(root)
	make_command_panel(root)
	make_inventory(root)
	make_storage_panel(root)
	get_viewport().size_changed.connect(fit_game_menus)
	fit_game_menus.call_deferred()

func make_lan_rules_menu(root:Control)->void:
	lan_rules_panel=PanelContainer.new()
	root.add_child(lan_rules_panel)
	lan_rules_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	MENU_STYLE.panel(lan_rules_panel)
	var box:=VBoxContainer.new()
	box.add_theme_constant_override("separation",8)
	lan_rules_panel.add_child(box)
	var title:=Label.new()
	title.text="Regras da partida"
	title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	MENU_STYLE.label(title,true)
	box.add_child(title)
	lan_rules_pvp_button=menu_button(box,"PvP","gear",toggle_lan_pvp)
	var label:=Label.new()
	label.text="Quebra de blocos por jogador"
	MENU_STYLE.label(label)
	box.add_child(label)
	var scroll:=ScrollContainer.new()
	scroll.custom_minimum_size=Vector2(400,230)
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	box.add_child(scroll)
	lan_rules_players=VBoxContainer.new()
	lan_rules_players.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	scroll.add_child(lan_rules_players)
	menu_button(box,"Voltar","back",func():set_menu(true))
	lan_rules_panel.hide()

func show_lan_rules()->void:
	if not lan_mode or not is_instance_valid(lan) or not lan.hosting or not lan.ready_for_play:return
	pause_panel.hide()
	lan_rules_panel.show()
	refresh_lan_rules_menu()
	fit_game_menus.call_deferred()

func toggle_lan_pvp()->void:
	if not is_instance_valid(lan) or not lan.hosting:return
	lan.set_pvp_enabled(not lan.pvp)
	refresh_lan_rules_menu()

func toggle_guest_mining(id:int)->void:
	if not is_instance_valid(lan) or not lan.hosting:return
	lan.set_mining_allowed(id,not lan.can_break_blocks(id))
	refresh_lan_rules_menu()

func refresh_lan_rules_menu()->void:
	if not is_instance_valid(lan_rules_button) or not is_instance_valid(lan):return
	lan_rules_button.visible=lan.hosting and lan.ready_for_play
	lan_rules_button.text="Regras · PvP "+("ligado" if lan.pvp else "desligado")
	if not is_instance_valid(lan_rules_panel) or not lan_rules_panel.visible:return
	lan_rules_pvp_button.text="Desligar PvP" if lan.pvp else "Ligar PvP"
	for child:Node in lan_rules_players.get_children():
		lan_rules_players.remove_child(child)
		child.queue_free()
	var ids:Array=lan.participants.keys()
	ids.sort_custom(func(a:int,b:int):return int(lan.participant_slots.get(a,0))<int(lan.participant_slots.get(b,0)))
	for id:int in ids:
		if id==1:continue
		var label:String=lan._slot_label(int(lan.participant_slots.get(id,0)),str(lan.participant_names.get(id,"")))
		var allowed:bool=lan.can_break_blocks(id)
		var button:=menu_button(lan_rules_players,label+" · "+("Bloquear quebra" if allowed else "Desbloquear quebra"),"gear",toggle_guest_mining.bind(id))
		button.tooltip_text="Pode quebrar blocos" if allowed else "Quebra de blocos bloqueada"
	if lan_rules_players.get_child_count()==0:
		var empty:=Label.new()
		empty.text="Nenhum convidado conectado."
		lan_rules_players.add_child(empty)

func lan_rules_changed(pvp_enabled:bool,may_mine:bool)->void:
	if not may_mine:cancel_mining()
	hit_text="PvP "+("ligado" if pvp_enabled else "desligado")
	if not may_mine:hit_text+=" · Quebra de blocos bloqueada pelo anfitrião."
	refresh_lan_rules_menu()
	hud_update()

func update_menu_subtitle()->void:
	if not is_instance_valid(menu_subtitle):return
	var fallback:="INFERNO · SEMENTE "+str(terrain_seed) if SEEDS.is_inferno(terrain_generation) else ("SEMENTE "+str(terrain_seed) if terrain_generation in [5,6,7,8,9,10] else ("MUNDO LAN" if lan_mode else "MUNDO SALVO"))
	# Guest sees only the normal seed/label, never a locally named host map.
	var path: String=active_save_path() if not lan_mode else (str(lan.world_path) if is_instance_valid(lan) and lan.hosting else "")
	var title:=WORLD_NAMES.read_name(path)
	menu_subtitle.text=fallback if title.is_empty() else title+" · "+fallback
	menu_subtitle.tooltip_text=menu_subtitle.text

func fit_menu_panel(panel:PanelContainer,preferred:Vector2)->void:
	if not is_inside_tree() or not is_instance_valid(panel):return
	var available:=get_viewport().get_visible_rect().size
	var extent:=panel.get_combined_minimum_size().max(preferred)
	panel.size=extent
	panel.pivot_offset=extent*.5
	var factor:=clampf(minf((available.x-16.0)/maxf(extent.x,1.0),(available.y-16.0)/maxf(extent.y,1.0)),.10,1.0)
	panel.scale=Vector2.ONE*factor
	panel.position=(available-extent)*.5

func fit_game_menus()->void:
	fit_menu_panel(pause_panel,Vector2(584,460))
	fit_menu_panel(world_menu,Vector2(600,470))
	fit_menu_panel(lan_menu,Vector2(600,460))
	fit_menu_panel(lan_rules_panel,Vector2(584,460))
	fit_menu_panel(inferno_menu,Vector2(480,350))

func menu_button(box:Container,text:String,icon_name:String,action:Callable)->Button:
	var result:=Button.new()
	result.text=text
	MENU_STYLE.button(result,icon_name)
	result.pressed.connect(action)
	box.add_child(result)
	return result

func seed_field(box:Container)->LineEdit:
	var entry:=LineEdit.new()
	entry.placeholder_text="Semente (vazio = aleatória)"
	entry.max_length=10
	entry.custom_minimum_size.y=44
	entry.add_theme_font_size_override("font_size",18)
	entry.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	box.add_child(entry)
	return entry

# Display labels are deliberately separate from OptionButton metadata and save paths.
func world_title_field(box:Container,placeholder:String)->LineEdit:
	var entry:=LineEdit.new()
	entry.placeholder_text=placeholder
	entry.max_length=WORLD_NAMES.MAX_LENGTH
	entry.custom_minimum_size.y=42
	entry.add_theme_font_size_override("font_size",18)
	entry.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	box.add_child(entry)
	return entry

func world_choice_path(data:Dictionary,hosting:bool)->String:
	var profile:=int(data.get("profile",0))
	var seed:=int(data.get("seed",0))
	if profile in [5,6,7,8,9,10,SEEDS.INFERNO_PROFILE,SEEDS.INFERNO_NEW_PROFILE]:return SEEDS.path_for(seed,hosting,profile)
	if hosting:return [LAN_SESSION.HOST_SAVE,LAN_SESSION.HOST_CAVERN_SAVE,LAN_SESSION.HOST_BIOMES_SAVE,LAN_SESSION.HOST_VILLAGES_SAVE][profile-1] if profile in [1,2,3,4] else ""
	return {1:SAVE_PATH,-1:BIOMES_SAVE_PATH,2:CAVERN_V2_SAVE_PATH}.get(profile,"")

func world_choice_default_label(data:Dictionary,hosting:bool)->String:
	var profile:=int(data.get("profile",0))
	var seed:=int(data.get("seed",0))
	if SEEDS.is_inferno(profile):return "Criar novo Inferno · árvores secas" if seed==0 else ("Inferno anterior · semente " if profile==11 else "Inferno · árvores secas · semente ")+str(seed)
	if profile in [5,6,7,8,9,10]:
		if seed==0:return "Criar novo mundo (biomas + cavernas)"
		if profile==5:return "Antigo · semente "+str(seed)
		if profile==6:return ("Continuar · semente "+str(seed)+" (terreno anterior)") if hosting else ("Anterior · semente "+str(seed))
		return ("Continuar · semente " if hosting else "Mundo · semente ")+str(seed)
	var legacy: String=({1:"clássico",2:"cavernas",3:"biomas",4:"biomas e vilas"} if hosting else {1:"clássico",-1:"biomas",2:"cavernas"}).get(profile,"")
	return "Antigo · "+legacy

func world_choice_label(data:Dictionary,hosting:bool,fallback:String="")->String:
	if fallback.is_empty():fallback=world_choice_default_label(data,hosting)
	var title:=WORLD_NAMES.read_name(world_choice_path(data,hosting))
	if title.is_empty():return fallback
	var profile:=int(data["profile"])
	var seed:=int(data["seed"])
	var legacy:=fallback.trim_prefix("Antigo · ")
	if SEEDS.is_inferno(profile):return title+(" · Inferno anterior · semente " if profile==11 else " · Inferno · árvores secas · semente ")+str(seed)
	return title+" · semente "+str(seed)+" (v"+str(profile-4)+")" if profile in [5,6,7,8,9,10] else title+" · "+legacy

func refresh_world_title_selection(hosting:bool)->void:
	var choices:=lan_world_choice if hosting else world_list
	var entry:=lan_saved_world_title if hosting else world_saved_title
	var button:=lan_world_rename if hosting else world_rename_button
	if not is_instance_valid(choices) or not is_instance_valid(entry) or not is_instance_valid(button):return
	var data:Dictionary=choices.get_item_metadata(choices.selected) if choices.selected>=0 else {}
	var path:=world_choice_path(data,hosting)
	var exists:=SEEDS.exists(path)
	entry.text=WORLD_NAMES.read_name(path) if exists else ""
	entry.editable=exists
	button.disabled=not exists
	if hosting:
		lan_seed_row.visible=not exists
		lan_new_world_title.visible=not exists
		lan_rename_row.visible=exists

func rename_selected_world(hosting:bool)->void:
	var choices:=lan_world_choice if hosting else world_list
	var entry:=lan_saved_world_title if hosting else world_saved_title
	var status:=lan_menu_status if hosting else world_status
	if choices.selected<0:return
	var data:Dictionary=choices.get_item_metadata(choices.selected)
	var path:=world_choice_path(data,hosting)
	if not SEEDS.exists(path):status.text="Não encontrei esse mundo salvo.";return
	var title:=WORLD_NAMES.clean(entry.text)
	if not WORLD_NAMES.write_name(path,title):status.text="Não foi possível salvar o nome. O mapa não foi alterado.";return
	entry.text=title
	choices.set_item_text(choices.selected,world_choice_label(data,hosting))
	choices.set_item_tooltip(choices.selected,world_choice_label(data,hosting))
	status.text="Nome padrão restaurado. Seu mundo está intacto." if title.is_empty() else "Nome salvo: "+title+". Seu mundo está intacto."
	update_menu_subtitle()

func refresh_active_lan_title()->void:
	if not is_instance_valid(active_lan_name_row):return
	var hosting:bool=lan_mode and is_instance_valid(lan) and lan.hosting and lan.ready_for_play and not lan_exit_pending
	active_lan_name_row.visible=hosting
	if hosting:active_lan_title_field.text=WORLD_NAMES.read_name(lan.world_path)

func rename_active_lan_world()->void:
	if not lan_mode or not is_instance_valid(lan) or not lan.hosting or not lan.ready_for_play or lan_exit_pending:return
	var path:String=lan.world_path
	if not SEEDS.exists(path):hit_text="Mapa LAN ainda não foi salvo.";hud_update();return
	var title:=WORLD_NAMES.clean(active_lan_title_field.text)
	if not WORLD_NAMES.write_name(path,title):hit_text="Não foi possível guardar o nome; o mapa está intacto.";hud_update();return
	active_lan_title_field.text=title
	update_menu_subtitle()
	hit_text="Nome padrão restaurado." if title.is_empty() else "Mapa LAN: "+title
	hud_update()

func make_world_menu(root:Control)->void:
	world_menu=PanelContainer.new()
	root.add_child(world_menu)
	world_menu.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	world_menu.offset_left=-300
	world_menu.offset_right=300
	world_menu.offset_top=-235
	world_menu.offset_bottom=235
	MENU_STYLE.panel(world_menu)
	var box:=VBoxContainer.new()
	box.add_theme_constant_override("separation",10)
	world_menu.add_child(box)
	var heading:=Label.new()
	world_menu_heading=heading
	heading.text="Meus mundos"
	heading.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	MENU_STYLE.label(heading,true)
	box.add_child(heading)
	var info:=Label.new()
	world_menu_info=info
	info.text="Biomas, cavernas e vilas no mesmo mundo."
	info.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	MENU_STYLE.label(info)
	box.add_child(info)
	if front_menu_only:
		var name_hint:=Label.new()
		name_hint.text="Nome do mundo novo (antes de jogar)"
		MENU_STYLE.label(name_hint)
		box.add_child(name_hint)
	world_new_title=world_title_field(box,"Ex.: Casa do Davi (opcional)" if front_menu_only else "Nome do novo mundo (opcional)")
	var row:=HBoxContainer.new()
	box.add_child(row)
	world_seed_input=seed_field(row)
	menu_button(row,"Sortear","dice",func():world_seed_input.text=str(SEEDS.random_unused(false,SEEDS.INFERNO_NEW_PROFILE if world_menu_inferno else SEEDS.NEW_PROFILE)))
	menu_button(box,"Jogar · criar novo mundo" if front_menu_only else "Criar novo mundo","new",func():
		var raw:=world_seed_input.text.strip_edges()
		var profile:=SEEDS.INFERNO_NEW_PROFILE if world_menu_inferno else SEEDS.NEW_PROFILE
		var seed:=SEEDS.random_unused(false,profile) if raw.is_empty() else SEEDS.parse(raw)
		var new_title:=world_new_title.text
		if front_menu_only and WORLD_NAMES.clean(new_title).is_empty():new_title=("Inferno " if world_menu_inferno else "Mundo ")+str(seed)
		world_status.text=open_seeded_world(seed,false,profile,new_title))
	var sep:=HSeparator.new()
	box.add_child(sep)
	var saved_label:=Label.new()
	saved_label.text="Continuar um mundo salvo"
	MENU_STYLE.label(saved_label)
	box.add_child(saved_label)
	world_list=OptionButton.new()
	world_list.custom_minimum_size.y=44
	world_list.fit_to_longest_item=false
	world_list.add_theme_font_size_override("font_size",18)
	box.add_child(world_list)
	world_continue_button=menu_button(box,"Jogar · mundo salvo" if front_menu_only else "Continuar mundo salvo","play",continue_selected_world)
	var rename_row:=HBoxContainer.new()
	box.add_child(rename_row)
	world_saved_title=world_title_field(rename_row,"Editar nome do mundo salvo")
	world_rename_button=menu_button(rename_row,"Salvar nome","save",rename_selected_world.bind(false))
	world_list.item_selected.connect(func(_index:int):refresh_world_title_selection(false))
	world_saved_title.text_submitted.connect(func(_value:String):rename_selected_world(false))
	world_status=Label.new()
	world_status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	world_status.custom_minimum_size.x=520
	MENU_STYLE.label(world_status)
	box.add_child(world_status)
	menu_button(box,"Voltar","back",close_world_menu)
	world_menu.hide()

func append_world_choice(list:OptionButton,label:String,profile:int,seed:int=0,id:int=-1)->void:
	var data:Dictionary={"profile":profile,"seed":seed}
	var visible_name:=world_choice_label(data,list==lan_world_choice,label)
	list.add_item(visible_name,id)
	list.set_item_metadata(list.item_count-1,data)
	list.set_item_tooltip(list.item_count-1,visible_name)

func show_world_menu(inferno:bool=false)->void:
	if not is_instance_valid(world_menu) or lan_mode:return
	world_menu_inferno=inferno
	world_menu_heading.text="Meus mundos · Inferno" if inferno else "Meus mundos"
	world_menu_info.text="Mundos do Inferno, separados dos mundos normais." if inferno else "Biomas, cavernas e vilas no mesmo mundo."
	if is_instance_valid(inferno_menu):inferno_menu.hide()
	pause_panel.hide()
	world_menu.show()
	world_list.clear()
	world_seed_input.text=""
	world_new_title.text=""
	world_status.text=""
	if inferno:
		for seed:int in SEEDS.existing(false,SEEDS.INFERNO_NEW_PROFILE):append_world_choice(world_list,"Inferno · árvores secas · semente "+str(seed),SEEDS.INFERNO_NEW_PROFILE,seed)
		for seed:int in SEEDS.existing(false,SEEDS.INFERNO_PROFILE):append_world_choice(world_list,"Inferno anterior · semente "+str(seed),SEEDS.INFERNO_PROFILE,seed)
	else:
		for seed:int in SEEDS.existing(false,10):append_world_choice(world_list,"Mundo · semente "+str(seed),10,seed)
		for seed:int in SEEDS.existing(false,9):append_world_choice(world_list,"Mundo · semente "+str(seed),9,seed)
		for seed:int in SEEDS.existing(false,8):append_world_choice(world_list,"Mundo · semente "+str(seed),8,seed)
		for seed:int in SEEDS.existing(false,7):append_world_choice(world_list,"Anterior · semente "+str(seed),7,seed)
		for seed:int in SEEDS.existing(false,6):append_world_choice(world_list,"Anterior · semente "+str(seed),6,seed)
		for seed:int in SEEDS.existing(false,5):append_world_choice(world_list,"Antigo · semente "+str(seed),5,seed)
		for old:Array in [[1,SAVE_PATH,"Antigo · clássico"],[-1,BIOMES_SAVE_PATH,"Antigo · biomas"],[2,CAVERN_V2_SAVE_PATH,"Antigo · cavernas"]]:
			if SEEDS.exists(old[1]):append_world_choice(world_list,old[2],old[0])
	world_continue_button.disabled=world_list.item_count==0
	if world_list.item_count>0:world_list.select(0)
	refresh_world_title_selection(false)
	fit_game_menus.call_deferred()
	world_new_title.grab_focus()

func close_world_menu()->void:
	if not is_instance_valid(world_menu):return
	world_menu.hide()
	if front_menu_only and world_menu_inferno:
		show_inferno_menu()
		return
	if menu_open:
		pause_panel.show()
		resume_menu_button.grab_focus()

func continue_selected_world()->void:
	if world_list.selected<0:return
	var data:Dictionary=world_list.get_item_metadata(world_list.selected)
	var profile:=int(data["profile"])
	if profile in [5,6,7,8,9,10,SEEDS.INFERNO_PROFILE,SEEDS.INFERNO_NEW_PROFILE]:world_status.text=open_seeded_world(int(data["seed"]),true,profile)
	else:world_status.text=world_command(PackedStringArray(["/mundo","biomas" if profile==-1 else ("cavernas" if profile==2 else "classico")]))

func open_seeded_world(seed:int,continuing:bool,profile:int=SEEDS.NEW_PROFILE,new_world_title:String="")->String:
	if profile not in [5,6,7,8,9,10,SEEDS.INFERNO_PROFILE,SEEDS.INFERNO_NEW_PROFILE]:return "Perfil de terreno inválido."
	if not SEEDS.valid(seed):return "Digite uma semente de 1 a 2147483647 ou use Sortear."
	if not front_menu_only and terrain_generation==profile and terrain_seed==seed:return "Você já está neste mundo."
	var found:=SEEDS.exists(SEEDS.path_for(seed,false,profile))
	if continuing and not found:return "Não encontrei um save para essa semente."
	if continuing and not bool(SOLO_STORE.recover(SEEDS.path_for(seed,false,profile),true,profile,seed).get("ok",false)):return "Save inválido; os arquivos foram preservados."
	if not continuing and found:return "Já existe um mundo com essa semente. Use Continuar."
	if lan_mode:return "Saia da LAN antes de abrir outro mundo."
	if not front_menu_only and not save_lab():return "Não foi possível salvar o mundo atual. Troca cancelada."
	if not continuing and not WORLD_NAMES.write_name(SEEDS.path_for(seed,false,profile),new_world_title):return "Não foi possível guardar o nome; nenhum mapa foi renomeado."
	return switch_scene_args(PackedStringArray([SEEDS.solo_arg(profile),str(seed)]))

func switch_scene_args(args:PackedStringArray)->String:
	# Save is completed before switching. Godot frees the full old scene,
	# including chunks, maps and menus, before instantiating the new scene.
	# Keep the application window/process and OS command-line unchanged.
	if get_tree().current_scene!=self:return "Abra o jogo normal para trocar de mundo."
	if scene_switch_pending:return "Já estamos abrindo o menu ou mundo."
	if update_in_progress():return "Aguarde a atualização antes de trocar de mundo."
	if lan_mode and lan_disconnected and multiplayer.multiplayer_peer!=null:
		multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer=OfflineMultiplayerPeer.new()
	var window:=get_tree().root
	window.set_meta(BOOT_ARGS_META,args)
	scene_switch_pending=true
	var error:=get_tree().change_scene_to_file("res://startup_menu.tscn" if "--main-menu" in args else "res://lab.tscn")
	if error!=OK:
		window.remove_meta(BOOT_ARGS_META)
		scene_switch_pending=false
		return "Não foi possível abrir o mundo: "+error_string(error)
	return ""

func update_in_progress()->bool:
	return is_instance_valid(updater) and str(updater.get_state().get("phase","")) in ["checking","downloading","verified","installing"]

func current_solo_boot_args()->PackedStringArray:
	if terrain_generation in [5,6,7,8,9,10,SEEDS.INFERNO_PROFILE,SEEDS.INFERNO_NEW_PROFILE]:return PackedStringArray([SEEDS.solo_arg(terrain_generation),str(terrain_seed)])
	if terrain_generation==2:return PackedStringArray(["--cavernas-v2"])
	if world_biomes:return PackedStringArray(["--biomas"])
	return PackedStringArray(["--classico"])

func make_lan_menu(root: Control) -> void:
	lan_discovery=LAN_DISCOVERY.new()
	add_child(lan_discovery)
	lan_discovery.connect("hosts_changed",refresh_discovered_hosts)
	lan_menu=PanelContainer.new()
	root.add_child(lan_menu)
	lan_menu.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	lan_menu.offset_left=-300
	lan_menu.offset_right=300
	lan_menu.offset_top=-230
	lan_menu.offset_bottom=230
	MENU_STYLE.panel(lan_menu)
	var box:=VBoxContainer.new()
	box.add_theme_constant_override("separation",8)
	lan_menu.add_child(box)
	var heading:=Label.new()
	lan_menu_heading=heading
	heading.text="Jogar junto · até 8 jogadores"
	MENU_STYLE.label(heading,true)
	heading.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(heading)
	lan_disconnect_banner=Label.new()
	lan_disconnect_banner.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	lan_disconnect_banner.hide()
	box.add_child(lan_disconnect_banner)
	lan_host_options=VBoxContainer.new()
	box.add_child(lan_host_options)
	var host_hint:=Label.new()
	host_hint.text="Escolha o endereço Wi-Fi ou cabo deste PC.\nO mapa LAN é salvo neste computador, separado do solo."
	lan_host_options.add_child(host_hint)
	lan_address_list=OptionButton.new()
	lan_host_options.add_child(lan_address_list)
	lan_world_choice=OptionButton.new()
	lan_world_choice.add_theme_font_size_override("font_size",18)
	lan_world_choice.custom_minimum_size.y=42
	lan_world_choice.fit_to_longest_item=false
	lan_host_options.add_child(lan_world_choice)
	lan_new_world_title=world_title_field(lan_host_options,"Nome do novo mundo LAN (opcional)")
	lan_rename_row=HBoxContainer.new()
	lan_host_options.add_child(lan_rename_row)
	lan_saved_world_title=world_title_field(lan_rename_row,"Editar nome do mundo LAN salvo")
	lan_world_rename=menu_button(lan_rename_row,"Salvar nome","save",rename_selected_world.bind(true))
	lan_saved_world_title.text_submitted.connect(func(_value:String):rename_selected_world(true))
	lan_seed_row=HBoxContainer.new()
	lan_host_options.add_child(lan_seed_row)
	lan_seed_input=seed_field(lan_seed_row)
	menu_button(lan_seed_row,"Sortear","dice",func():lan_seed_input.text=str(SEEDS.random_unused(true,SEEDS.INFERNO_NEW_PROFILE if lan_menu_inferno else SEEDS.NEW_PROFILE)))
	lan_world_choice.item_selected.connect(func(_index:int):
		refresh_world_title_selection(true)
		refresh_lan_pvp_choice())
	refresh_lan_world_choices()
	lan_pvp_option=CheckBox.new()
	lan_pvp_option.text="Permitir combate entre jogadores (PvP)"
	lan_host_options.add_child(lan_pvp_option)
	lan_start_button=Button.new()
	lan_start_button.text="Jogar · hospedar LAN" if front_menu_only else "Abrir para LAN"
	MENU_STYLE.button(lan_start_button,"host")
	lan_start_button.pressed.connect(start_lan_from_menu)
	lan_host_options.add_child(lan_start_button)
	lan_join_options=VBoxContainer.new()
	box.add_child(lan_join_options)
	var guest_hint:=Label.new()
	guest_hint.text="Partidas encontradas na mesma rede:"
	lan_join_options.add_child(guest_hint)
	lan_nickname=LineEdit.new()
	lan_nickname.placeholder_text="Seu nome (opcional)"
	lan_nickname.text=load_player_name()
	lan_nickname.max_length=16
	lan_join_options.add_child(lan_nickname)
	lan_host_list=OptionButton.new()
	lan_join_options.add_child(lan_host_list)
	lan_join_button=Button.new()
	lan_join_button.text="Entrar na partida selecionada"
	MENU_STYLE.button(lan_join_button,"join")
	lan_join_button.disabled=true
	lan_join_button.pressed.connect(join_discovered_lan)
	lan_join_options.add_child(lan_join_button)
	var alternate:=Label.new()
	alternate.text="Ou digite o IP do anfitrião:"
	lan_join_options.add_child(alternate)
	var manual:=HBoxContainer.new()
	lan_join_options.add_child(manual)
	lan_manual_ip=LineEdit.new()
	lan_manual_ip.placeholder_text="192.168.0.10"
	lan_manual_ip.max_length=15
	lan_manual_ip.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	lan_manual_ip.text_submitted.connect(func(_value: String): join_lan_from_menu(lan_manual_ip.text))
	manual.add_child(lan_manual_ip)
	lan_manual_button=Button.new()
	lan_manual_button.text="Entrar por IP"
	MENU_STYLE.button(lan_manual_button,"join",44)
	lan_manual_button.pressed.connect(func(): join_lan_from_menu(lan_manual_ip.text))
	manual.add_child(lan_manual_button)
	lan_menu_status=Label.new()
	lan_menu_status.custom_minimum_size.x=440
	lan_menu_status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	box.add_child(lan_menu_status)
	var back:=Button.new()
	back.text="Voltar ao menu"
	MENU_STYLE.button(back,"back",44)
	back.pressed.connect(func():
		if lan_disconnected: call_deferred("leave_lan_session",true,true)
		else: close_lan_menu())
	box.add_child(back)
	lan_menu.hide()

func show_lan_menu(hosting: bool,inferno:bool=false) -> void:
	if (lan_mode and (not lan_disconnected or hosting)) or not is_instance_valid(lan_menu): return
	lan_menu_inferno=inferno
	lan_menu_heading.text="Inferno LAN · até 8 jogadores" if inferno else "Jogar junto · até 8 jogadores"
	if is_instance_valid(inferno_menu):inferno_menu.hide()
	lan_discovery.call("stop_listening")
	pause_panel.hide()
	lan_menu.show()
	lan_host_options.visible=hosting
	lan_join_options.visible=not hosting
	fit_game_menus.call_deferred()
	if hosting:
		refresh_lan_world_choices()
		lan_seed_input.text=""
		lan_new_world_title.text=""
		lan_address_list.clear()
		var addresses:=LAN_SESSION.local_addresses()
		for address: String in addresses:
			lan_address_list.add_item(address)
		lan_start_button.disabled=addresses.is_empty()
		lan_menu_status.text="Nenhum endereço local disponível. Confira o Wi-Fi ou cabo." if addresses.is_empty() else "Somente computadores desta rede poderão entrar."
		lan_world_choice.grab_focus()
	else:
		refresh_discovered_hosts([])
		if not bool(lan_discovery.call("start_listening")):
			lan_menu_status.text="Não foi possível procurar partidas. Use o IP manual."
		else: lan_menu_status.text="Procurando partidas... mantenha o outro jogo aberto."
		lan_nickname.grab_focus()

func close_lan_menu() -> void:
	if lan_disconnected or not is_instance_valid(lan_menu): return
	lan_menu.hide()
	lan_discovery.call("stop_listening")
	if front_menu_only and lan_menu_inferno:
		show_inferno_menu()
		return
	if menu_open:
		pause_panel.show()
		resume_menu_button.grab_focus()

func refresh_discovered_hosts(hosts: Array) -> void:
	if not is_instance_valid(lan_host_list): return
	var prev: String=""
	if lan_host_list.selected>=0 and lan_host_list.item_count>0: prev=str(lan_host_list.get_item_metadata(lan_host_list.selected))
	lan_host_list.clear()
	for host: Dictionary in hosts:
		var address: String=host["address"]
		var profile:=int(host.get("terrain_generation",1))
		if (SEEDS.is_inferno(profile))!=lan_menu_inferno:continue
		var terrain_label: String="Inferno" if SEEDS.is_inferno(profile) else ["Clássico","Cavernas naturais","Biomas distintos","Biomas e vilas naturais","Mundo unificado","Mundo unificado · rios","Mundo unificado · rios e vegetação","Mundo unificado · vilas com telhados","Mundo unificado · lagos e rios distantes","Mundo unificado · espécies de árvores"][clampi(profile,1,10)-1]
		var host_name:=LAN_SESSION.STORE.clean_name(str(host.get("host_name","")))
		lan_host_list.add_item("Reino Goblin · %s · %s · %s · %d/%d · PvP %s" % [host_name if not host_name.is_empty() else "Anfitrião",address,terrain_label,int(host.get("players",1)),int(host.get("capacity",8)),"ligado" if host["pvp"] else "desligado"])
		lan_host_list.set_item_metadata(lan_host_list.item_count-1,address)
		if address==prev: lan_host_list.select(lan_host_list.item_count-1)
	lan_join_button.disabled=lan_host_list.item_count==0
	if lan_menu.visible and lan_join_options.visible:
		lan_menu_status.text="Procurando partidas... ou use o IP manual." if lan_host_list.item_count==0 else "%d partida(s) encontrada(s)." % lan_host_list.item_count

func refresh_lan_world_choices()->void:
	lan_world_choice.clear()
	if lan_menu_inferno:
		append_world_choice(lan_world_choice,"Criar novo Inferno · árvores secas",SEEDS.INFERNO_NEW_PROFILE,0)
		for seed:int in SEEDS.existing(true,SEEDS.INFERNO_NEW_PROFILE):append_world_choice(lan_world_choice,"Inferno · árvores secas · semente "+str(seed),SEEDS.INFERNO_NEW_PROFILE,seed)
		for seed:int in SEEDS.existing(true,SEEDS.INFERNO_PROFILE):append_world_choice(lan_world_choice,"Inferno anterior · semente "+str(seed),SEEDS.INFERNO_PROFILE,seed)
	else:
		append_world_choice(lan_world_choice,"Criar novo mundo (biomas + cavernas)",SEEDS.NEW_PROFILE,0)
		for seed:int in SEEDS.existing(true,10):append_world_choice(lan_world_choice,"Continuar · semente "+str(seed),10,seed)
		for seed:int in SEEDS.existing(true,9):append_world_choice(lan_world_choice,"Continuar · semente "+str(seed),9,seed)
		for seed:int in SEEDS.existing(true,8):append_world_choice(lan_world_choice,"Continuar · semente "+str(seed),8,seed)
		for seed:int in SEEDS.existing(true,7):append_world_choice(lan_world_choice,"Continuar · semente "+str(seed)+" (terreno anterior)",7,seed)
		for seed:int in SEEDS.existing(true,6):append_world_choice(lan_world_choice,"Continuar · semente "+str(seed)+" (terreno anterior)",6,seed)
		for seed:int in SEEDS.existing(true,5):append_world_choice(lan_world_choice,"Antigo · semente "+str(seed),5,seed)
		for old:Array in [[1,LAN_SESSION.HOST_SAVE,"Antigo · clássico"],[2,LAN_SESSION.HOST_CAVERN_SAVE,"Antigo · cavernas"],[3,LAN_SESSION.HOST_BIOMES_SAVE,"Antigo · biomas"],[4,LAN_SESSION.HOST_VILLAGES_SAVE,"Antigo · biomas e vilas"]]:
			if SEEDS.exists(old[1]):append_world_choice(lan_world_choice,old[2],old[0])
	lan_world_choice.select(0)
	refresh_world_title_selection(true)
	refresh_lan_pvp_choice()

func refresh_lan_pvp_choice()->void:
	if not is_instance_valid(lan_pvp_option) or lan_world_choice.selected<0:return
	var info:Dictionary=lan_world_choice.get_item_metadata(lan_world_choice.selected)
	var profile:=int(info["profile"])
	var seed:=int(info["seed"])
	var path: String=SEEDS.path_for(seed,true,profile) if profile in [5,6,7,8,9,10,SEEDS.INFERNO_PROFILE,SEEDS.INFERNO_NEW_PROFILE] and seed>0 else ([LAN_SESSION.HOST_SAVE,LAN_SESSION.HOST_CAVERN_SAVE,LAN_SESSION.HOST_BIOMES_SAVE,LAN_SESSION.HOST_VILLAGES_SAVE][profile-1] if profile in [1,2,3,4] else "")
	var recovered:=LAN_SESSION.STORE.load_recovery(path,false,profile,seed) if not path.is_empty() else {}
	lan_pvp_option.button_pressed=bool(recovered.get("data",{}).get("pvp",false))

func start_lan_from_menu() -> void:
	if lan_address_list.selected<0 or lan_world_choice.selected<0:return
	var address:=lan_address_list.get_item_text(lan_address_list.selected)
	var data:Dictionary=lan_world_choice.get_item_metadata(lan_world_choice.selected)
	var profile:=int(data["profile"])
	var seed:=int(data["seed"])
	var args:=PackedStringArray(["/lan"])
	var new_name:Variant=null
	if profile in [5,6,7,8,9,10,SEEDS.INFERNO_PROFILE,SEEDS.INFERNO_NEW_PROFILE]:
		if seed==0:
			new_name=lan_new_world_title.text
			var raw:=lan_seed_input.text.strip_edges()
			seed=SEEDS.random_unused(true,profile) if raw.is_empty() else SEEDS.parse(raw)
			if not SEEDS.valid(seed):
				lan_menu_status.text="Digite uma semente de 1 a 2147483647 ou use Sortear."
				return
			if front_menu_only and WORLD_NAMES.clean(str(new_name)).is_empty():new_name=("Inferno LAN " if SEEDS.is_inferno(profile) else "Mundo LAN ")+str(seed)
			if SEEDS.exists(SEEDS.path_for(seed,true,profile)):
				lan_menu_status.text="Já existe um mundo com essa semente. Escolha Continuar."
				return
		args.append_array(PackedStringArray([SEEDS.host_action(profile),address,str(seed)]))
	else:
		args.append_array(PackedStringArray([["host","host-cavernas","host-biomas","host-vilas"][profile-1],address]))
	if lan_pvp_option.button_pressed:args.append("pvp")
	var result:=lan_command(args,new_name)
	if not result.is_empty():lan_menu_status.text=result

func join_lan_from_menu(address: String) -> void:
	var args:=PackedStringArray(["/lan","join",address.strip_edges()])
	if is_instance_valid(lan_nickname):
		var clean:=LAN_SESSION.STORE.clean_name(lan_nickname.text)
		if not save_player_name(clean):
			lan_menu_status.text="Não foi possível guardar seu nome."
			return
		if not clean.is_empty():args.append(clean)
	var result:=lan_command(args,null,SEEDS.INFERNO_NEW_PROFILE if lan_menu_inferno else 1)
	if not result.is_empty(): lan_menu_status.text=result

func join_discovered_lan() -> void:
	if lan_host_list.selected<0 or lan_host_list.item_count==0: return
	join_lan_from_menu(str(lan_host_list.get_item_metadata(lan_host_list.selected)))

func item_name(kind: int) -> String:
	if kind==LAVA:return "Lava"
	var wood_name:=SPECIES.wood_name(kind)
	if not wood_name.is_empty():return wood_name
	if kind in TORCH_RULES.WINDOW_DOOR_PARTS:return "Porta com janela aberta" if kind in TORCH_RULES.DOOR_OPEN_PARTS else "Porta de madeira com janela"
	if kind==ITEM_IRON_PICK:return "Picareta de ferro"
	if kind==ITEM_WOOD_BOWL:return "Gamela de madeira"
	if kind==ITEM_VEGETABLE_STEW:return "Ensopado de legumes"
	if kind in [BED,BED_HEAD]: return "Cama de feno"
	if kind in [BED_LEATHER,BED_LEATHER_HEAD]: return "Cama de couro de coelho"
	match kind:
		ITEM_HELMET: return "Capacete de ferro"
		ITEM_CHESTPLATE: return "Peitoral de ferro"
		ITEM_LEGGINGS: return "Calças de ferro"
		ITEM_BOOTS: return "Botas de ferro"
		ITEM_SHIELD: return "Escudo"
		ITEM_BOW: return "Arco"
		ITEM_ARROW: return "Flecha"
	if kind==HAY_BLOCK: return "Bloco de palha"
	if kind==RABBIT_RUG:return "Tapete de pele de coelho"
	if kind==ITEM_RABBIT_HIDE: return "Couro de coelho"
	if kind==ITEM_WOLF_HIDE:return "Couro de lobo"
	if kind==FARMLAND:return "Terra arada"
	if kind==ITEM_WOOD_HOE:return "Enxada de madeira"
	if kind in WOLF_ARMOR_ITEMS:return ["Gorro de couro de lobo","Jaqueta de couro de lobo","Calça de couro de lobo","Botas de couro de lobo"][kind-68]
	if kind==SAND: return "Areia"
	if kind==GLASS: return "Vidro"
	if kind==WOOD_SLAB: return "Laje de madeira"
	if kind==WOOD_ROOF: return "Telhado inclinado"
	if kind==WOOD_SIGN: return "Placa de madeira"
	if kind==ITEM_SEED: return "Semente de cenoura"
	if kind==ITEM_CARROT: return "Cenoura"
	if kind==ITEM_WHEAT_SEED: return "Semente de trigo"
	if kind==ITEM_WHEAT: return "Trigo"
	if kind==ITEM_POTATO_SEED: return "Batata-semente"
	if kind==ITEM_POTATO: return "Batata"
	if kind==ITEM_BREAD: return "Pão"
	if kind==COAL_ORE: return "Minério de carvão"
	if kind==IRON_ORE: return "Minério de ferro"
	if kind==ITEM_IRON_INGOT: return "Lingote de ferro"
	if kind==ITEM_BUCKET: return "Balde de madeira"
	if kind==ITEM_WATER_BUCKET: return "Balde de madeira com água"
	if kind==ITEM_IRON_BUCKET: return "Balde de ferro"
	if kind==ITEM_IRON_WATER_BUCKET: return "Balde de ferro com água"
	return ["—","Grama","Terra","Pedra","Base resistente","Madeira","Folhas","Água","Maçã","Muda","Tábuas","Gravetos","Balde vazio","Balde de água","Porrete","Bancada","Espada de madeira","Picareta de madeira","Picareta de pedra","Machado de madeira","Machado de pedra","Pá de madeira","Pá de pedra","Espada de pedra","Porta de madeira","Porta aberta","Cerca de madeira","Portão de madeira","Portão aberto","Escada de mão","Baú","Fornalha","Tocha","Porta de madeira","Porta aberta","Degraus de madeira","Carvão vegetal"][kind]

func inventory_kinds() -> Array:
	return [GRASS,DIRT,STONE,WOOD,LEAVES,ITEM_APPLE,ITEM_SAPLING,PLANKS,ITEM_STICK,ITEM_BUCKET,ITEM_WATER_BUCKET,ITEM_IRON_BUCKET,ITEM_IRON_WATER_BUCKET,ITEM_CLUB,WORKBENCH,ITEM_WOOD_SWORD,ITEM_WOOD_PICK,ITEM_STONE_PICK,ITEM_IRON_PICK,ITEM_WOOD_AXE,ITEM_STONE_AXE,ITEM_WOOD_SHOVEL,ITEM_STONE_SHOVEL,ITEM_STONE_SWORD,DOOR,WINDOW_DOOR,RABBIT_RUG,WOOD_FENCE,WOOD_GATE,WOOD_LADDER,CHEST,FURNACE,TORCH,WOOD_STAIRS,ITEM_CHARCOAL,COAL_ORE,IRON_ORE,ITEM_SEED,ITEM_CARROT,ITEM_IRON_INGOT,BED,BED_LEATHER,ITEM_HELMET,ITEM_CHESTPLATE,ITEM_LEGGINGS,ITEM_BOOTS,ITEM_SHIELD,ITEM_BOW,ITEM_ARROW,SAND,GLASS,WOOD_SLAB,WOOD_ROOF,WOOD_SIGN,ITEM_WHEAT_SEED,ITEM_WHEAT,ITEM_POTATO_SEED,ITEM_POTATO,ITEM_BREAD,HAY_BLOCK,ITEM_RABBIT_HIDE,ITEM_WOLF_HIDE,ITEM_WOOD_BOWL,ITEM_VEGETABLE_STEW]+WOLF_ARMOR_ITEMS+[ITEM_WOOD_HOE]+SPECIES.EXTRA_ITEMS

# Counts remain authoritative; split them into actual 64-unit stacks for
# capacity and view. Durable items each occupy one slot.
func inventory_snapshot()->Dictionary:
	var result:Dictionary={}
	for kind:int in inventory_kinds():
		if stock(kind)>0:result[kind]=stock(kind)
	return result

func _apply_hotbar_layout(layout:Dictionary)->void:
	if layout.is_empty():return
	slot_items.assign(layout["slots"])
	slot_amounts.assign(layout["amounts"])
	if layout.has("bag_rows"):backpack_slots=layout["bag_rows"].duplicate(true)

func _reconcile_hotbar(legacy:bool=false)->void:
	if hotbar_syncing:return
	if lan_mode:
		backpack_slots=BAG_LAYOUT.reconcile(backpack_snapshot(),backpack_slots)
		return
	var snapshot:=inventory_snapshot()
	var source_rows:Array=[] if legacy else backpack_slots
	var previous:=LAN_SESSION.STORE.physical_layout(snapshot,slot_items,[] if legacy else slot_amounts,source_rows,false)
	var projected:=LAN_SESSION.STORE.physical_layout(snapshot,slot_items,[] if legacy else slot_amounts,source_rows,true)
	if previous["slots"]!=projected["slots"]:
		var tools:=_equipment_snapshot()
		var reordered:=LAN_SESSION.STORE.physical_spill_tool_order(tools,previous,projected,source_rows.is_empty() or BAG_LAYOUT.occupied(source_rows)==0)
		if not tools.is_empty() and reordered.is_empty():projected=previous
		else:_apply_equipment_order(reordered)
	_apply_hotbar_layout(projected)

func backpack_snapshot()->Dictionary:
	return LAN_SESSION.STORE.hotbar_backpack(inventory_snapshot(),slot_items,slot_amounts)

func backpack_stock(kind:int)->int:
	var total:=stock(kind)
	for i in range(slot_items.size()):
		if slot_items[i]==kind:total-=slot_amounts[i]
	return maxi(0,total)

func inventory_occupied()->int:
	_reconcile_hotbar()
	return maxi(BAG_LAYOUT.occupied(backpack_slots),LAN_SESSION.STORE.inventory_occupied(backpack_snapshot()))

func inventory_room(kind:int)->int:
	_reconcile_hotbar()
	return LAN_SESSION.STORE.inventory_room(inventory_snapshot(),kind,slot_items,slot_amounts,backpack_slots)

func inventory_recipe_fits(needs:Dictionary,result:int,amount:int,batches:int=1)->bool:
	_reconcile_hotbar()
	return LAN_SESSION.STORE.inventory_recipe_fits(inventory_snapshot(),needs,result,amount,batches,slot_items,slot_amounts,backpack_slots)

func inventory_craft_limit(needs:Dictionary,result:int,amount:int,maximum:int=1664)->int:
	_reconcile_hotbar()
	return LAN_SESSION.STORE.inventory_recipe_limit(inventory_snapshot(),needs,result,amount,maximum,slot_items,slot_amounts,backpack_slots)

# The visible grid preserves the real slot index, even with empty cells.
# Search is a filtered view; each result retains its real cell identity.
# Legacy overflow search exposes matching recoverable items without pages.
func inventory_cell_rows(query:String="")->Array:
	_reconcile_hotbar()
	var rows:Array=[]
	if not query.is_empty():
		for i in range(backpack_slots.size()):
			var row:Array=backpack_slots[i]
			if int(row[0])>0 and inventory_search_key(item_name(int(row[0]))).contains(query):
				rows.append([i,int(row[0]),int(row[1])])
			if rows.size()>=INVENTORY_PAGE_SIZE:break
		# The aggregate is still retained if a pathological legacy count
		# exceeds the bounded stored layout. Make it withdrawable by search.
		if rows.size()<INVENTORY_PAGE_SIZE:
			var represented:=BAG_LAYOUT.counts(backpack_slots)
			for kind:int in backpack_snapshot():
				if not inventory_search_key(item_name(kind)).contains(query):continue
				var remaining:=int(backpack_snapshot()[kind])-int(represented.get(kind,0))
				while remaining>0 and rows.size()<INVENTORY_PAGE_SIZE:
					var n:=mini(remaining,LAN_SESSION.STORE.inventory_stack_size(kind));rows.append([-1,kind,n]);remaining-=n
	else:
		for i in range(INVENTORY_PAGE_SIZE):
			var row:Array=backpack_slots[i]
			var kind:=int(row[0])
			if kind>0 and (query.is_empty() or inventory_search_key(item_name(kind)).contains(query)):rows.append([i,kind,int(row[1])])
			else:rows.append([i,0,0])
	while rows.size()<INVENTORY_PAGE_SIZE:rows.append([-1,0,0])
	return rows

func inventory_visible_stacks(query:String="")->Array[Vector2i]:
	var result:Array[Vector2i]=[]
	for row:Array in inventory_cell_rows(query):
		if int(row[1])>0:result.append(Vector2i(int(row[1]),int(row[2])))
	return result

func inventory_capacity_count_text()->String:
	# Overflow is not an extra writable backpack page. It is legacy stock to
	# recover through the existing view/search; only 20 physical cells exist.
	return "%d/%d" % [mini(inventory_occupied(),INVENTORY_PAGE_SIZE),INVENTORY_PAGE_SIZE]

func inventory_capacity_text()->String:
	var used:=inventory_occupied()
	if used>INVENTORY_PAGE_SIZE:
		return "%d pilhas antigas para resgatar · busque pelo nome e guarde no baú ou descarte. Novas coletas bloqueadas." % (used-INVENTORY_PAGE_SIZE)
	return "Mochila: %d/%d · Hotbar: %d/6 · 64 por pilha" % [used,INVENTORY_PAGE_SIZE,6-slot_items.count(AIR)]

func durable_item(kind: int) -> bool:
	return kind==ITEM_CLUB or kind==ITEM_WOOD_SWORD or kind in NEW_TOOLS or kind in BUCKET_ITEMS

func equipment_items(kind: int) -> Array:
	if kind==ITEM_CLUB: return club_durability
	if kind==ITEM_WOOD_SWORD: return sword_durability
	if not tool_durability.has(kind): tool_durability[kind]=[]
	return tool_durability[kind]

func chest_pair_for(cell: Vector3i) -> Vector3i:
	return TORCH_RULES.chest_pair(cell,block_at,structure_orientation)

func chest_group(cell: Vector3i) -> Array[Vector3i]:
	return TORCH_RULES.chest_cells(cell,block_at,structure_orientation)

func _chest_group_items(cell: Vector3i) -> Dictionary:
	var merged: Dictionary={}
	for p: Vector3i in chest_group(cell):
		for kind: int in chest_contents.get(p,{}):
			var item: Array=chest_contents[p][kind]
			var previous:Array=merged.get(kind,[0,[]])
			previous[0]+=int(item[0])
			previous[1].append_array(item[1])
			merged[kind]=previous
	return merged

func chest_slots_at(cell:Vector3i)->Array:
	var rows:=CHEST_LAYOUT.reconcile(chest_contents.get(cell,{}),chest_slot_layouts.get(cell,[]))
	chest_slot_layouts[cell]=rows
	return rows

func chest_set_slots(cell:Vector3i,rows:Array)->void:
	var items:=CHEST_LAYOUT.aggregate(rows)
	if items.is_empty():
		chest_contents.erase(cell)
		chest_slot_layouts.erase(cell)
	else:
		chest_contents[cell]=items
		chest_slot_layouts[cell]=rows

func _chest_group_used(cell:Vector3i)->int:
	var used:=0
	for p:Vector3i in chest_group(cell):used+=CHEST_LAYOUT.occupied(chest_slots_at(p))
	return used

func _chest_group_room(cell:Vector3i,kind:int)->int:
	var result:=0
	for p:Vector3i in chest_group(cell):
		var rows:=chest_slots_at(p)
		if rows.size()>LAN_SESSION.STORE.CHEST_SLOTS:return 0
		result+=CHEST_LAYOUT.room(rows,kind)
	return result

func chest_reposition(cell:Vector3i,source:Vector3i,source_slot:int,target:Vector3i,target_slot:int,kind:int,amount:int)->bool:
	if lan_mode or block_at(cell)!=CHEST:return false
	var group:=chest_group(cell)
	if source not in group or target not in group:return false
	var change:=CHEST_LAYOUT.reposition(chest_slots_at(source),source_slot,chest_slots_at(target),target_slot,source==target,kind,amount)
	if change.is_empty():return false
	chest_set_slots(source,change["source"])
	if target!=source:chest_set_slots(target,change["target"])
	refresh_storage_panel()
	return true

func _chest_hotbar_layout()->Dictionary:
	return {"slots":slot_items,"amounts":slot_amounts,"bag_rows":backpack_slots}

func _chest_hotbar_row(slot:int)->Array:
	return LAN_SESSION.STORE.chest_hotbar_row(_chest_hotbar_layout(),_equipment_snapshot(),slot)

# Shared preview and transaction path for the actual two physical GUI slots.
func _chest_hotbar_plan(chest_cell:Vector3i,chest_index:int,hot_slot:int,from_hot:bool,expected_chest:Array,expected_hot:Array)->Dictionary:
	if not _hotbar_editable() or active_storage_kind!=CHEST or chest_cell not in chest_group(active_storage_cell) or craft_hotbar_reserved.has(hot_slot):return {}
	return LAN_SESSION.STORE.chest_hotbar_exchange(inventory_snapshot(),_chest_hotbar_layout(),_equipment_snapshot(),chest_slots_at(chest_cell),chest_index,hot_slot,from_hot,expected_chest,expected_hot,not lan_mode)

func _chest_hotbar_commit(chest_cell:Vector3i,chest_index:int,hot_slot:int,from_hot:bool,expected_chest:Array,expected_hot:Array)->bool:
	var plan:=_chest_hotbar_plan(chest_cell,chest_index,hot_slot,from_hot,expected_chest,expected_hot)
	if plan.is_empty():return false
	if lan_mode:return lan.request_chest_hotbar_exchange(active_storage_cell,chest_cell,chest_index,hot_slot,from_hot,expected_chest,expected_hot)
	var before:=inventory_snapshot()
	for kind:int in inventory_kinds():
		if durable_item(kind):
			if int(before.get(kind,0))>0 or plan["tools"].has(kind):equipment_items(kind).assign(plan["tools"].get(kind,[]))
		else:
			var delta:=int(plan["inventory"].get(kind,0))-int(before.get(kind,0))
			if delta!=0:change_stock(kind,delta)
	_apply_hotbar_layout(plan)
	chest_set_slots(chest_cell,plan["rows"])
	_queue_recipe_book_availability();hud_update();refresh_storage_panel()
	return true

func _chest_hotbar_target(data:Dictionary,button:Button)->Dictionary:
	if not is_instance_valid(button) or not data.has("hotbar_slot") or data.get("cell")!=active_storage_cell or not data.get("hotbar_expected") is Array:return {}
	var cell:Vector3i=button.get_meta("chest_source",Vector3i(0,-999,0))
	var index:=int(button.get_meta("chest_slot",-1));var slot:=int(data["hotbar_slot"])
	if cell not in chest_group(active_storage_cell):return {}
	var rows:=chest_slots_at(cell)
	if index<0 or index>=rows.size():return {}
	var expected:Array=rows[index].duplicate()
	var wanted:Array=data["hotbar_expected"]
	if _chest_hotbar_plan(cell,index,slot,true,expected,wanted).is_empty():return {}
	return {"cell":cell,"index":index,"slot":slot,"chest":expected,"hot":wanted}

func _hotbar_chest_target(data:Dictionary,slot:int)->Dictionary:
	if data.get("from_inventory",true) or data.get("cell")!=active_storage_cell or not data.get("chest_expected") is Array or not data.get("source") is Vector3i:return {}
	var cell:Vector3i=data["source"];var index:=int(data.get("source_slot",-1));var expected:Array=data["chest_expected"]
	var hot:=_chest_hotbar_row(slot)
	if _chest_hotbar_plan(cell,index,slot,false,expected,hot).is_empty():return {}
	return {"cell":cell,"index":index,"slot":slot,"chest":expected,"hot":hot}

func chest_bag_swap(cell:Vector3i,chest_cell:Vector3i,chest_index:int,bag_index:int,from_bag:bool,kind:int,amount:int)->bool:
	if lan_mode or block_at(cell)!=CHEST or chest_cell not in chest_group(cell):return false
	_reconcile_hotbar()
	var rows:=chest_slots_at(chest_cell)
	if bag_index<0 or bag_index>=INVENTORY_PAGE_SIZE or chest_index<0 or chest_index>=CHEST_LAYOUT.CAPACITY or rows.size()>CHEST_LAYOUT.CAPACITY or backpack_slots.size()>INVENTORY_PAGE_SIZE:return false
	var bag:Array=backpack_slots[bag_index].duplicate();var chest:Array=rows[chest_index].duplicate()
	if int(bag[0])==0 or int(chest[0])==0 or int(bag[0])==int(chest[0]):return false
	var origin:Array=bag if from_bag else chest
	if int(origin[0])!=kind or int(origin[1])!=amount:return false
	var bk:=int(bag[0]);var ck:=int(chest[0]);var wear:=0
	var bag_offset:=slot_items.count(bk)+BAG_LAYOUT.offset(backpack_slots,bag_index,bk)
	if durable_item(bk):
		if bag_offset>=equipment_items(bk).size():return false
		wear=int(equipment_items(bk)[bag_offset])
	if durable_item(ck) and int(chest[2])<=0:return false
	var new_bag:=backpack_slots.duplicate(true);new_bag[bag_index]=[ck,int(chest[1])]
	var new_chest:=rows.duplicate(true);new_chest[chest_index]=[bk,int(bag[1]),wear]
	if durable_item(bk):equipment_items(bk).pop_at(bag_offset)
	else:change_stock(bk,-int(bag[1]))
	if durable_item(ck):equipment_items(ck).insert(slot_items.count(ck)+BAG_LAYOUT.offset(new_bag,bag_index,ck),int(chest[2]))
	else:change_stock(ck,int(chest[1]))
	backpack_slots=new_bag
	chest_set_slots(chest_cell,new_chest)
	hud_update();refresh_storage_panel()
	return true

func _chest_bag_swap_allowed(data:Dictionary,target_inventory:bool,button:Button)->bool:
	if not is_instance_valid(button) or data.has("hotbar_slot"):return false
	var bag_index:=int(button.get_meta("bag_index",-1)) if target_inventory else int(data.get("bag_source",-1))
	var chest_index:=int(data.get("source_slot",-1)) if target_inventory else int(button.get_meta("chest_slot",-1))
	var chest_cell:Vector3i=data.get("source",Vector3i(0,-999,0)) if target_inventory else button.get_meta("chest_source",Vector3i(0,-999,0))
	if bag_index<0 or bag_index>=INVENTORY_PAGE_SIZE or chest_index<0 or chest_index>=CHEST_LAYOUT.CAPACITY or chest_cell not in chest_group(active_storage_cell):return false
	var rows:=chest_slots_at(chest_cell)
	if rows.size()>CHEST_LAYOUT.CAPACITY or backpack_slots.size()>INVENTORY_PAGE_SIZE:return false
	var bag:Array=backpack_slots[bag_index];var chest:Array=rows[chest_index]
	if int(bag[0])<=0 or int(chest[0])<=0 or int(bag[0])==int(chest[0]) or not _chest_item_allowed(int(bag[0])) or not _chest_item_allowed(int(chest[0])):return false
	var origin:Array=chest if target_inventory else bag
	return int(origin[0])==int(data.get("chest_item",0)) and int(origin[1])==int(data.get("amount",0))

func chest_transfer(cell:Vector3i,kind:int,deposit:bool,amount:int,stack_offset:int=0,source:Vector3i=Vector3i(0,-999,0),hotbar_source:int=0,target:Vector3i=Vector3i(0,-999,0),target_slot:int=-1,source_slot:int=-1,bag_source:int=-1,bag_target:int=-1)->int:
	if lan_mode or block_at(cell)!=CHEST or amount<=0:return 0
	var group:=chest_group(cell)
	var moved:=0
	if deposit:
		if _chest_group_room(cell,kind)<=0:return 0
		if target_slot>=0:
			if target not in group:return 0
			return _chest_transfer_half(target,kind,true,amount,stack_offset,hotbar_source,target_slot,-1,bag_source)
		for p:Vector3i in group:
			moved+=_chest_transfer_half(p,kind,true,mini(amount,64)-moved,stack_offset if durable_item(kind) else 0,hotbar_source,-1,-1,bag_source)
			if moved>=mini(amount,64):break
	else:
		if source.y!=-999:
			if source not in group:return 0
			return _chest_transfer_half(source,kind,false,amount,stack_offset,0,-1,source_slot,-1,bag_target)
		for p:Vector3i in group:
			moved+=_chest_transfer_half(p,kind,false,mini(amount,64)-moved,stack_offset if p==cell else 0)
			if moved>=mini(amount,64):break
	return moved

func _chest_transfer_half(cell:Vector3i,kind:int,deposit:bool,amount:int,stack_offset:int=0,hotbar_source:int=0,target_slot:int=-1,source_slot:int=-1,bag_source:int=-1,bag_target:int=-1)->int:
	if lan_mode or block_at(cell)!=CHEST or kind not in inventory_kinds() or amount<=0:return 0
	var rows:=chest_slots_at(cell)
	if deposit:
		_reconcile_hotbar()
		var owned:=backpack_stock(kind)
		if bag_source>=0:
			if bag_source>=backpack_slots.size() or int(backpack_slots[bag_source][0])!=kind:return 0
			owned=int(backpack_slots[bag_source][1])
			stack_offset=BAG_LAYOUT.offset(backpack_slots,bag_source,kind)
		if hotbar_source>0:
			if hotbar_source>6 or slot_items[hotbar_source-1]!=kind:return 0
			owned=slot_amounts[hotbar_source-1]
		var available:=mini(mini(owned,mini(amount,64)),CHEST_LAYOUT.room(rows,kind,target_slot))
		if available<=0:return 0
		var wear:Array=[]
		var offset:=0
		if durable_item(kind):
			var uses:=equipment_items(kind)
			offset=LAN_SESSION.STORE.hotbar_tool_index(slot_items,hotbar_source,kind) if hotbar_source>0 else clampi(stack_offset+slot_items.count(kind),0,uses.size())
			available=mini(available,uses.size()-offset)
			if available<=0:return 0
			wear=uses.slice(offset,offset+available)
		var result:=CHEST_LAYOUT.deposit(rows,kind,available,wear,target_slot)
		if result.is_empty():return 0
		var moved:=int(result["moved"])
		if bag_source>=0 and hotbar_source==0:
			var next_bag:=BAG_LAYOUT.remove_exact(backpack_slots,bag_source,kind,moved)
			if next_bag.is_empty():return 0
			backpack_slots=next_bag
		if durable_item(kind):
			for i in range(moved):equipment_items(kind).pop_at(offset)
		else:change_stock(kind,-moved)
		if hotbar_source>0:
			slot_amounts[hotbar_source-1]-=moved
			if slot_amounts[hotbar_source-1]==0:slot_items[hotbar_source-1]=AIR
		chest_set_slots(cell,result["rows"])
		hud_update()
		return moved
	var allowed:=mini(mini(amount,64),inventory_room(kind))
	if bag_target>=0:
		if bag_target>=INVENTORY_PAGE_SIZE or backpack_slots.size()>INVENTORY_PAGE_SIZE:return 0
		var dest:Array=backpack_slots[bag_target]
		if int(dest[0]) not in [0,kind]:return 0
		allowed=mini(allowed,BAG_LAYOUT.limit(kind)-int(dest[1]))
	var result:=CHEST_LAYOUT.withdraw(rows,kind,allowed,stack_offset,source_slot)
	if result.is_empty():return 0
	var moved:=int(result["moved"])
	if bag_target>=0:
		var next_bag:=BAG_LAYOUT.place_exact(backpack_slots,bag_target,kind,moved)
		if next_bag.is_empty():return 0
		if durable_item(kind):
			var offset:=slot_items.count(kind)+BAG_LAYOUT.offset(backpack_slots,bag_target,kind)
			for i in range(moved):equipment_items(kind).insert(offset+i,result["wear"][i])
		backpack_slots=next_bag
		if not durable_item(kind):change_stock(kind,moved)
	elif durable_item(kind):equipment_items(kind).append_array(result["wear"])
	else:change_stock(kind,moved)
	chest_set_slots(cell,result["rows"])
	hud_update()
	return moved

func furnace_output(raw: int) -> int:
	return FURNACE_QUEUE.recipe(raw)

# Single-item backward compatible API; visual UI deposits actual stacks.
func furnace_start(cell: Vector3i,raw: int,fuel: int) -> bool:
	var state: Dictionary=furnace_states.get(cell,FURNACE_QUEUE.blank()).duplicate(true)
	var needs_fuel:=FURNACE_QUEUE.fuel_uses(state)<=0
	if lan_mode or block_at(cell)!=FURNACE or raw not in FURNACE_QUEUE.RAWS or fuel not in FURNACE_QUEUE.FUELS or FURNACE_QUEUE.has_contents(state) or stock(raw)<1 or (needs_fuel and stock(fuel)<1): return false
	change_stock(raw,-1)
	FURNACE_QUEUE.deposit(state,FURNACE_QUEUE.RAW,raw,1)
	if needs_fuel:
		change_stock(fuel,-1)
		FURNACE_QUEUE.deposit(state,FURNACE_QUEUE.FUEL,fuel,1)
	furnace_states[cell]=state
	furnace_fire_timer=.35
	hud_update()
	return true

func furnace_take(cell: Vector3i) -> bool:
	return furnace_transfer(cell,FURNACE_QUEUE.RESULT,false,AIR,FURNACE_QUEUE.LIMIT)

func furnace_transfer(cell:Vector3i,slot:int,deposit:bool,kind:int,amount:int,hotbar_source:int=0,bag_source:int=-1,bag_target:int=-1)->bool:
	if lan_mode or block_at(cell)!=FURNACE or slot not in [FURNACE_QUEUE.RAW,FURNACE_QUEUE.FUEL,FURNACE_QUEUE.RESULT] or amount<1 or amount>FURNACE_QUEUE.LIMIT: return false
	if not furnace_states.has(cell) and not deposit: return false
	var next: Dictionary=furnace_states.get(cell,FURNACE_QUEUE.blank()).duplicate(true)
	if deposit:
		var owned:=backpack_stock(kind)
		if bag_source>=0:
			if bag_source>=backpack_slots.size() or int(backpack_slots[bag_source][0])!=kind:return false
			owned=int(backpack_slots[bag_source][1])
		if hotbar_source>0:
			if hotbar_source>6 or slot_items[hotbar_source-1]!=kind:return false
			owned=slot_amounts[hotbar_source-1]
		var moved:=FURNACE_QUEUE.deposit(next,slot,kind,mini(owned,amount))
		if moved<=0:return false
		if bag_source>=0 and hotbar_source==0:
			var next_bag:=BAG_LAYOUT.remove_exact(backpack_slots,bag_source,kind,moved)
			if next_bag.is_empty():return false
			backpack_slots=next_bag
		if hotbar_source>0:
			slot_amounts[hotbar_source-1]-=moved
			if slot_amounts[hotbar_source-1]==0:slot_items[hotbar_source-1]=AIR
		change_stock(kind,-moved)
	else:
		var output:=FURNACE_QUEUE.slot_kind(next,slot)
		if output==0: return false
		var allowed:=mini(amount,inventory_room(output))
		if bag_target>=0:
			if bag_target>=INVENTORY_PAGE_SIZE or backpack_slots.size()>INVENTORY_PAGE_SIZE:return false
			var row:Array=backpack_slots[bag_target]
			if int(row[0]) not in [0,output]:return false
			allowed=mini(allowed,BAG_LAYOUT.limit(output)-int(row[1]))
		var take:=FURNACE_QUEUE.withdraw(next,slot,allowed)
		if take.y<=0:return false
		if bag_target>=0:
			var next_bag:=BAG_LAYOUT.place_exact(backpack_slots,bag_target,take.x,take.y)
			if next_bag.is_empty():return false
			backpack_slots=next_bag
		change_stock(take.x,take.y)
	if FURNACE_QUEUE.empty(next): furnace_states.erase(cell)
	else: furnace_states[cell]=next
	furnace_fire_timer=.35
	hud_update()
	return true

func advance_furnaces(dt: float) -> void:
	for cell: Vector3i in furnace_states:
		var state: Dictionary=furnace_states[cell]
		if not lan_mode:
			if FURNACE_QUEUE.advance(state,dt): furnace_fire_timer=.35
		elif float(state.get("remaining",0.0))>0.0:
			# Only the authority advances actual shared stocks/results.
			state["remaining"]=maxf(.01,float(state["remaining"])-dt)
	advance_furnace_fire(dt)
	if active_storage_kind==FURNACE:
		storage_refresh_timer+=dt
		if storage_refresh_timer>=.25:
			storage_refresh_timer=0.0
			refresh_storage_panel()

func _make_furnace_fire_material() -> void:
	var image:=Image.create(32,24,false,Image.FORMAT_RGBA8)
	image.fill(Color("#3b1e16"))
	# Small high-contrast coals/flame pixel art, independent of sky illumination.
	for x in range(32):
		var height:=9+roundi(sin(float(x)*.61)*4.0+sin(float(x)*1.27)*3.0)
		for y in range(24):
			var from_bottom:=23-y
			if from_bottom<=height:
				var color:=Color("#ed5120") if from_bottom>height-3 else Color("#ff9730")
				if from_bottom<height/2: color=Color("#ffd35c")
				if from_bottom<=2 and posmod(x,7)>=2: color=Color("#fff0ac")
				image.set_pixel(x,y,color)
	furnace_fire_material=StandardMaterial3D.new()
	furnace_fire_material.albedo_texture=ImageTexture.create_from_image(image)
	furnace_fire_material.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
	furnace_fire_material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	furnace_fire_material.cull_mode=BaseMaterial3D.CULL_DISABLED
	furnace_fire_mesh=QuadMesh.new()
	furnace_fire_mesh.size=Vector2(.44,.21)

func _create_furnace_fire(cell: Vector3i) -> Node3D:
	if not is_instance_valid(furnace_fire_material): _make_furnace_fire_material()
	var pivot:=Node3D.new()
	pivot.name="FurnaceFire"
	pivot.position=Vector3(cell)+Vector3(.5,0,.5)
	pivot.rotation.y=float(int(structure_orientation.get(cell,0)))*PI*.5
	add_child(pivot)
	var face:=MeshInstance3D.new()
	face.name="GlowingFront"
	face.mesh=furnace_fire_mesh
	face.material_override=furnace_fire_material
	face.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	face.position=Vector3(0,.27,-.4795)
	face.rotation.y=PI
	pivot.add_child(face)
	var light:=OmniLight3D.new()
	light.name="WarmGlow"
	light.light_color=Color("#ffad55")
	light.light_energy=.95
	light.omni_range=3.4
	light.shadow_enabled=false
	light.position=Vector3(0,.37,-.68)
	light.hide()
	pivot.add_child(light)
	return pivot

func advance_furnace_fire(dt: float) -> void:
	if not is_instance_valid(player): return
	furnace_fire_timer+=dt
	if furnace_fire_timer<.35: return
	furnace_fire_timer=0.0
	var nearby: Array[Vector3i]=[]
	for cell: Vector3i in furnace_states:
		if float(furnace_states[cell].get("remaining",0.0))<=0.0: continue
		if chunks.has(sector_at(cell)) and player.position.distance_squared_to(Vector3(cell))<324.0 and block_at(cell)==FURNACE:
			nearby.append(cell)
	nearby.sort_custom(func(a:Vector3i,b:Vector3i): return player.position.distance_squared_to(Vector3(a))<player.position.distance_squared_to(Vector3(b)))
	if nearby.size()>12: nearby.resize(12)
	for cell: Vector3i in furnace_fire_nodes.keys():
		if cell not in nearby:
			furnace_fire_nodes[cell].hide()
			furnace_fire_nodes[cell].queue_free()
			furnace_fire_nodes.erase(cell)
	for i in range(nearby.size()):
		var cell:=nearby[i]
		if not furnace_fire_nodes.has(cell): furnace_fire_nodes[cell]=_create_furnace_fire(cell)
		var pivot:Node3D=furnace_fire_nodes[cell]
		pivot.rotation.y=float(int(structure_orientation.get(cell,0)))*PI*.5
		# All nearby fronts glow using one cached mesh; only 3 cast local light.
		pivot.get_node("WarmGlow").visible=i<3

func _make_furnace_slot(parent: Control,description: String,callback: Callable) -> Button:
	var button:=Button.new()
	button.custom_minimum_size=Vector2(76,76)
	button.flat=true
	button.tooltip_text=description
	button.accessibility_name=description
	button.pressed.connect(callback)
	parent.add_child(button)
	var icon: Control=HOTBAR.new()
	button.add_child(icon)
	icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	icon.mouse_filter=Control.MOUSE_FILTER_IGNORE
	icon.call("set_atlas",material.albedo_texture)
	icon.call("set_inventory_icon",AIR,0)
	return button

func _furnace_pending() -> bool:
	if furnace_pending_serial!=0 and Time.get_ticks_msec()>=furnace_pending_until:
		furnace_pending_serial=0
		hit_text="Fornalha: transferência sem confirmação. Confira o estado."
	return furnace_pending_serial!=0

func _furnace_ui_transfer(slot:int,deposit:bool,kind:int,amount:int,hotbar_source:int=0,bag_source:int=-1,bag_target:int=-1)->void:
	if not inventory_open or active_storage_kind!=FURNACE or _furnace_pending(): return
	if lan_mode:
		if not is_instance_valid(lan) or not bool(lan.get("ready_for_play")): return
		furnace_pending_cell=active_storage_cell
		furnace_pending_serial=furnace_next_serial
		furnace_next_serial=posmod(furnace_next_serial,1999999999)+1
		furnace_pending_until=Time.get_ticks_msec()+3500
		lan.call("request_furnace_transfer",active_storage_cell,slot,deposit,kind,amount,furnace_pending_serial,hotbar_source,bag_source,bag_target)
	elif not furnace_transfer(active_storage_cell,slot,deposit,kind,amount,hotbar_source,bag_source,bag_target):
		hit_text="Fornalha: confira o espaço e os ingredientes."
	refresh_storage_panel()

func _furnace_input_kind(kind: int) -> int:
	return FURNACE_QUEUE.RAW if kind in FURNACE_QUEUE.RAWS else (FURNACE_QUEUE.FUEL if kind in FURNACE_QUEUE.FUELS else -1)

func _furnace_inventory_click(kind:int,amount:int=64,bag_source:int=-1)->void:
	var slot:=_furnace_input_kind(kind)
	if slot>=0: _furnace_ui_transfer(slot,true,kind,amount,0,bag_source)

# The main inventory is aggregate stock; operate on one visible stack
# (up to 64). Odd stacks round up when halved.
func _half_stack(amount: int) -> int:
	return ceili(float(clampi(amount,0,64))*.5)

func _furnace_inventory_right(event: InputEvent,kind: int) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_RIGHT:
		_furnace_inventory_click(kind,64 if event.shift_pressed else _half_stack(stock(kind)))
		get_viewport().set_input_as_handled()

func _furnace_withdraw(slot: int,amount: int=64) -> void:
	_furnace_ui_transfer(slot,false,AIR,amount)

func _furnace_slot_right(event: InputEvent,slot: int) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_RIGHT:
		var state: Dictionary=furnace_states.get(active_storage_cell,{})
		var amount:=FURNACE_QUEUE.LIMIT if event.shift_pressed else _half_stack(FURNACE_QUEUE.slot_count(state,slot))
		if amount>0: _furnace_withdraw(slot,amount)
		get_viewport().set_input_as_handled()

func _furnace_drag(_pos: Vector2,kind: int,source: Control) -> Variant:
	if not inventory_open or active_storage_kind!=FURNACE or _furnace_pending() or stock(kind)<=0:return null
	var preview: Control=HOTBAR.new()
	preview.size=Vector2(76,76)
	preview.call("set_atlas",material.albedo_texture)
	preview.call("set_inventory_icon",kind,mini(stock(kind),int(source.get_meta("chest_count",FURNACE_QUEUE.LIMIT))))
	preview.mouse_filter=Control.MOUSE_FILTER_IGNORE
	source.set_drag_preview(preview)
	return {"furnace_item":kind,"amount":int(source.get_meta("chest_count",FURNACE_QUEUE.LIMIT)),"inventory_item":kind,"inventory_amount":int(source.get_meta("chest_count",FURNACE_QUEUE.LIMIT)),"bag_source":int(source.get_meta("bag_index",-1))}

func _furnace_output_drag(_pos:Vector2,slot:int,button:Button)->Variant:
	if active_storage_kind!=FURNACE or _furnace_pending():return null
	var state:Dictionary=furnace_states.get(active_storage_cell,{})
	var kind:=FURNACE_QUEUE.slot_kind(state,slot)
	var amount:=FURNACE_QUEUE.slot_count(state,slot)
	if kind<=0 or amount<=0:return null
	var icon:Control=HOTBAR.new();icon.size=Vector2(76,76);icon.call("set_atlas",material.albedo_texture);icon.call("set_inventory_icon",kind,amount);icon.mouse_filter=Control.MOUSE_FILTER_IGNORE
	button.set_drag_preview(icon)
	return {"furnace_source_slot":slot,"furnace_item":kind,"amount":amount}

func _furnace_can_drop(_pos: Vector2,data: Variant,slot: int) -> bool:
	if not inventory_open or active_storage_kind!=FURNACE or _furnace_pending() or not data is Dictionary or not data.has("furnace_item"): return false
	var kind:=int(data["furnace_item"])
	if _furnace_input_kind(kind)!=slot or stock(kind)<=0: return false
	var state: Dictionary=furnace_states.get(active_storage_cell,{})
	var current:=FURNACE_QUEUE.slot_kind(state,slot)
	return (current==0 or current==kind) and FURNACE_QUEUE.slot_count(state,slot)<FURNACE_QUEUE.LIMIT

func _furnace_drop(pos: Vector2,data: Variant,slot: int) -> void:
	if _furnace_can_drop(pos,data,slot):
		_furnace_ui_transfer(slot,true,int(data["furnace_item"]),clampi(int(data.get("amount",FURNACE_QUEUE.LIMIT)),1,FURNACE_QUEUE.LIMIT),int(data.get("hotbar_slot",0)),int(data.get("bag_source",-1)))

func _furnace_source_available(state: Dictionary,kind: int) -> bool:
	var slot:=_furnace_input_kind(kind)
	var current:=FURNACE_QUEUE.slot_kind(state,slot)
	return slot>=0 and stock(kind)>0 and (current==0 or current==kind) and FURNACE_QUEUE.slot_count(state,slot)<FURNACE_QUEUE.LIMIT

func _refresh_furnace_panel() -> void:
	var state: Dictionary=furnace_states.get(active_storage_cell,{})
	var pending:=_furnace_pending()
	var remaining:=float(state.get("remaining",0.0))
	_refresh_station_player_inventory(FURNACE)
	for slot: int in [FURNACE_QUEUE.RAW,FURNACE_QUEUE.FUEL,FURNACE_QUEUE.RESULT]:
		var button: Button=furnace_input_slot if slot==FURNACE_QUEUE.RAW else (furnace_fuel_slot if slot==FURNACE_QUEUE.FUEL else furnace_output_slot)
		var kind:=FURNACE_QUEUE.slot_kind(state,slot)
		var count:=FURNACE_QUEUE.slot_count(state,slot)
		button.get_child(0).call("set_inventory_icon",kind,count)
		# Input/fuel controls stay enabled when empty so they can receive drops.
		button.disabled=pending or (slot==FURNACE_QUEUE.RESULT and count<=0)
		button.tooltip_text=("%s × %d/64 · clique para retirar; direito: metade; Shift+direito: tudo" % [item_name(kind),count]) if count>0 else ("Resultado" if slot==FURNACE_QUEUE.RESULT else "Arraste o ingrediente para este espaço")
	furnace_progress.value=clampf(5.0-remaining,0.0,5.0) if remaining>0.0 else (5.0 if FURNACE_QUEUE.slot_count(state,FURNACE_QUEUE.RESULT)>0 else 0.0)
	if pending:
		storage_summary.text="Aguardando confirmação do anfitrião…"
	elif remaining>0.0:
		storage_summary.text="Processando %s: %.1f s · pronto: %d/64" % [item_name(int(state["output"])),remaining,int(state["output_count"])]
	elif FURNACE_QUEUE.slot_count(state,FURNACE_QUEUE.RESULT)>0:
		storage_summary.text="%s pronto: %d/64. Clique no resultado para recolher." % [item_name(int(state["output"])),int(state["output_count"])]
	elif FURNACE_QUEUE.slot_count(state,FURNACE_QUEUE.RAW)>0:
		storage_summary.text="Aguardando combustível."
	elif FURNACE_QUEUE.slot_count(state,FURNACE_QUEUE.FUEL)>0 or FURNACE_QUEUE.fuel_uses(state)>0:
		storage_summary.text="Aguardando material."
	else:
		storage_summary.text="Coloque material e combustível. Fundição automática, 1 por vez, pilhas de até 64."
	var paid:=FURNACE_QUEUE.fuel_uses(state)
	if not pending:
		storage_summary.text+="\nCarvão mineral: 8 itens por unidade. Calor restante: %d item(ns)." % paid
	if not pending and paid>0:
		furnace_fuel_slot.tooltip_text+=" · %d uso(s) já pagos, não retirável" % paid

func _chest_item_allowed(kind: int) -> bool:
	if kind not in inventory_kinds(): return false
	# Do not route individual-durability tools through LAN's count-only chest.
	return not lan_mode or (kind in LAN_SESSION.ITEMS and kind not in LAN_SESSION.STORE.TOOL_IDS and not durable_item(kind))

func _chest_slot_kind(button: Control) -> int:
	return int(button.get_meta("chest_kind",AIR))

func _chest_amount(kind: int,deposit: bool) -> int:
	if not _chest_item_allowed(kind): return 0
	if deposit: return mini(stock(kind),64)
	var items: Dictionary=_chest_group_items(active_storage_cell)
	var entry: Array=items.get(kind,[0,[]])
	return mini(int(entry[0]),64)

func _chest_tile_amount(button: Button,deposit: bool) -> int:
	return mini(_chest_amount(_chest_slot_kind(button),true),int(button.get_meta("chest_count",0))) if deposit else int(button.get_meta("chest_count",0))

func _chest_possible(kind: int,deposit: bool) -> bool:
	if not inventory_open or active_storage_kind!=CHEST or block_at(active_storage_cell)!=CHEST or _chest_amount(kind,deposit)<=0: return false
	if lan_mode and (not is_instance_valid(lan) or not bool(lan.get("ready_for_play"))): return false
	if deposit:
		return _chest_group_room(active_storage_cell,kind)>0
	return inventory_room(kind)>0

func _chest_ui_transfer(kind:int,deposit:bool,amount:int,stack_offset:int=0,source:Vector3i=Vector3i(0,-999,0),hotbar_source:int=0,target:Vector3i=Vector3i(0,-999,0),target_slot:int=-1,source_slot:int=-1,bag_source:int=-1,bag_target:int=-1)->void:
	if not _chest_possible(kind,deposit) or amount<1: return
	amount=mini(amount,_chest_amount(kind,deposit))
	if lan_mode:
		lan.call("request_chest_transfer",active_storage_cell,kind,deposit,amount,source,hotbar_source,target,target_slot,source_slot,bag_source,bag_target)
	else:
		chest_transfer(active_storage_cell,kind,deposit,amount,stack_offset,source,hotbar_source,target,target_slot,source_slot,bag_source,bag_target)
	refresh_storage_panel()

func _chest_right(event: InputEvent,button: Button,deposit: bool) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_RIGHT:
		var kind:=_chest_slot_kind(button)
		var quantity:=_chest_tile_amount(button,deposit)
		# Half of the displayed transferable stack, rounded up (1 stays 1).
		var amount:=quantity if event.shift_pressed or Input.is_physical_key_pressed(KEY_SHIFT) else ceili(float(quantity)*.5)
		_chest_ui_transfer(kind,deposit,amount,int(button.get_meta("chest_offset",0)),button.get_meta("chest_source",Vector3i(0,-999,0)),0,Vector3i(0,-999,0),-1,int(button.get_meta("chest_slot",-1)) if not deposit else -1,int(button.get_meta("bag_index",-1)) if deposit else -1)
		get_viewport().set_input_as_handled()

func _chest_drag(_pos: Vector2,button: Button,deposit: bool) -> Variant:
	var kind:=_chest_slot_kind(button)
	var amount:=int(button.get_meta("chest_count",0)) if deposit else _chest_tile_amount(button,deposit)
	if not inventory_open or active_storage_kind!=CHEST or amount<=0: return null
	var preview: Control=HOTBAR.new()
	preview.size=Vector2(68,68)
	preview.call("set_atlas",material.albedo_texture)
	preview.call("set_inventory_icon",kind,amount)
	preview.mouse_filter=Control.MOUSE_FILTER_IGNORE
	button.set_drag_preview(preview)
	var data:Dictionary={"chest_item":kind,"from_inventory":deposit,"cell":active_storage_cell,"amount":amount,"offset":int(button.get_meta("chest_offset",0)),"source":button.get_meta("chest_source",Vector3i(0,-999,0)),"source_slot":int(button.get_meta("chest_slot",-1)) if not deposit else -1,"bag_source":int(button.get_meta("bag_index",-1)) if deposit else -1}
	if not deposit:
		var rows:=chest_slots_at(data["source"])
		var index:=int(data["source_slot"])
		if index>=0 and index<rows.size():data["chest_expected"]=rows[index].duplicate()
	if deposit:
		data["inventory_item"]=kind
		data["inventory_amount"]=amount
		data["inventory_offset"]=int(button.get_meta("chest_offset",0))
	return data

func _chest_can_drop(_pos:Vector2,data:Variant,target_inventory:bool,target_button:Button=null)->bool:
	if not target_inventory and is_instance_valid(target_button) and data is Dictionary and data.has("hotbar_slot"):return not _chest_hotbar_target(data,target_button).is_empty()
	if target_inventory and is_instance_valid(target_button) and (data is Dictionary and (data.get("from_inventory",false) or data.has("hotbar_slot"))):return _bag_can_drop(_pos,data,target_button)
	if target_inventory and _hotbar_return_accept(_pos,data):return true
	if not data is Dictionary or not data.has("chest_item") or not data.has("from_inventory") or not data.has("cell"):return false
	if not data["chest_item"] is int or not data["from_inventory"] is bool or not data.get("amount") is int or not data.get("offset") is int or not data.get("source") is Vector3i:return false
	if data["amount"]<1 or data["amount"]>64 or data["offset"]<0 or data["cell"]!=active_storage_cell:return false
	var kind:=int(data["chest_item"])
	if data["from_inventory"]!=target_inventory and _chest_bag_swap_allowed(data,target_inventory,target_button):return true
	if not target_inventory and is_instance_valid(target_button):
		var target:Vector3i=target_button.get_meta("chest_source",Vector3i(0,-999,0))
		var slot:=int(target_button.get_meta("chest_slot",-1))
		if target not in chest_group(active_storage_cell) or slot<0 or slot>=LAN_SESSION.STORE.CHEST_SLOTS:return false
		if data["from_inventory"]:
			return _chest_possible(kind,true) and CHEST_LAYOUT.room(chest_slots_at(target),kind,slot)>0
		var source:Vector3i=data["source"]
		var index:=int(data.get("source_slot",-1))
		if source not in chest_group(active_storage_cell):return false
		return not CHEST_LAYOUT.reposition(chest_slots_at(source),index,chest_slots_at(target),slot,source==target,kind,int(data["amount"])).is_empty()
	if target_inventory and is_instance_valid(target_button):
		var bag_target:=int(target_button.get_meta("bag_index",-1))
		if bag_target<0 or bag_target>=INVENTORY_PAGE_SIZE:return false
		var row:Array=backpack_slots[bag_target]
		if int(row[0]) not in [0,kind] or int(row[1])>=BAG_LAYOUT.limit(kind):return false
	if data["from_inventory"]==target_inventory:return false
	return _chest_possible(kind,not target_inventory)

func _chest_drop(pos:Vector2,data:Variant,target_inventory:bool,target_button:Button=null)->void:
	if not target_inventory and is_instance_valid(target_button) and data is Dictionary and data.has("hotbar_slot"):
		var move:=_chest_hotbar_target(data,target_button)
		if not move.is_empty():_chest_hotbar_commit(move["cell"],move["index"],move["slot"],true,move["chest"],move["hot"])
		return
	if target_inventory and is_instance_valid(target_button) and data is Dictionary and (data.get("from_inventory",false) or data.has("hotbar_slot")):
		_bag_drop(pos,data,target_button)
		return
	if target_inventory and _hotbar_return_accept(pos,data):
		_hotbar_return_drop(pos,data)
		return
	if not _chest_can_drop(pos,data,target_inventory,target_button):return
	if data["from_inventory"]!=target_inventory and _chest_bag_swap_allowed(data,target_inventory,target_button):
		var bag_index:=int(target_button.get_meta("bag_index",-1)) if target_inventory else int(data.get("bag_source",-1))
		var chest_index:=int(data["source_slot"]) if target_inventory else int(target_button.get_meta("chest_slot",-1))
		var chest_cell:Vector3i=data["source"] if target_inventory else target_button.get_meta("chest_source",Vector3i(0,-999,0))
		if lan_mode:lan.request_chest_bag_swap(active_storage_cell,chest_cell,chest_index,bag_index,not target_inventory,int(data["chest_item"]),int(data["amount"]))
		else:chest_bag_swap(active_storage_cell,chest_cell,chest_index,bag_index,not target_inventory,int(data["chest_item"]),int(data["amount"]))
		return
	var kind:=int(data["chest_item"])
	var target:Vector3i=Vector3i(0,-999,0)
	var target_slot:=-1
	var source_slot:=int(data.get("source_slot",-1))
	if not target_inventory and is_instance_valid(target_button):
		target=target_button.get_meta("chest_source",Vector3i(0,-999,0))
		target_slot=int(target_button.get_meta("chest_slot",-1))
		if not data["from_inventory"]:
			if lan_mode:lan.request_chest_reposition(active_storage_cell,data["source"],source_slot,target,target_slot,kind,int(data["amount"]))
			else:chest_reposition(active_storage_cell,data["source"],source_slot,target,target_slot,kind,int(data["amount"]))
			return
	_chest_ui_transfer(kind,not target_inventory,int(data["amount"]),int(data["offset"]),data["source"],int(data.get("hotbar_slot",0)),target,target_slot,source_slot,int(data.get("bag_source",-1)),int(target_button.get_meta("bag_index",-1)) if target_inventory and is_instance_valid(target_button) else -1)

func _make_chest_tile(parent: Control,kind: int,inventory_side: bool) -> Button:
	var button:=Button.new()
	button.custom_minimum_size=Vector2(66,66)
	button.flat=true
	button.focus_mode=Control.FOCUS_NONE
	button.set_meta("chest_kind",kind)
	parent.add_child(button)
	var icon: Control=HOTBAR.new()
	button.add_child(icon)
	icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	icon.mouse_filter=Control.MOUSE_FILTER_IGNORE
	icon.call("set_atlas",material.albedo_texture)
	icon.call("set_inventory_icon",AIR,0)
	button.gui_input.connect(_chest_right.bind(button,inventory_side))
	button.set_drag_forwarding(_chest_drag.bind(button,inventory_side),_chest_can_drop.bind(inventory_side,button),_chest_drop.bind(inventory_side,button))
	return button

func _make_storage_player_inventory(parent:Control,for_chest:bool) -> void:
	var frame:=VBoxContainer.new()
	parent.add_child(frame)
	var label:=Label.new()
	label.text="Seu inventário"
	frame.add_child(label)
	var search_row:=HBoxContainer.new()
	frame.add_child(search_row)
	var search:=LineEdit.new()
	search.placeholder_text="Buscar item por nome"
	search.clear_button_enabled=true
	search.max_length=48
	search.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	search_row.add_child(search)
	var count:=Label.new()
	count.custom_minimum_size.x=78
	count.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	search_row.add_child(count)
	var grid:=GridContainer.new()
	grid.columns=5
	grid.add_theme_constant_override("h_separation",8)
	grid.add_theme_constant_override("v_separation",6)
	frame.add_child(grid)
	var tiles:Array[Button]=[]
	for i:int in range(INVENTORY_PAGE_SIZE):
		var tile:Button
		if for_chest:tile=_make_chest_tile(grid,AIR,true)
		else:
			tile=_make_furnace_slot(grid,"Espaço livre",func():pass)
			tile.pressed.connect(_furnace_stack_click.bind(tile))
			tile.gui_input.connect(_furnace_stack_right.bind(tile))
			tile.set_drag_forwarding(_furnace_stack_drag.bind(tile),_bag_can_drop.bind(tile),_bag_drop.bind(tile))
		tile.custom_minimum_size=Vector2(86,78)
		tiles.append(tile)
	var navigation:=HBoxContainer.new()
	frame.add_child(navigation)
	var prev:=Button.new()
	prev.hide()
	prev.disabled=true
	navigation.add_child(prev)
	var page:=Label.new()
	page.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	page.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	page.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	navigation.add_child(page)
	var next:=Button.new()
	next.hide()
	next.disabled=true
	navigation.add_child(next)
	var key:=CHEST if for_chest else FURNACE
	station_inventory_views[key]={"frame":frame,"grid":grid,"search":search,"count":count,"prev":prev,"page":page,"next":next,"tiles":tiles,"blanks":[]}

	search.text_changed.connect(_station_inventory_search.bind(key))
	search.text_submitted.connect(func(_text:String):search.release_focus())
	prev.pressed.connect(_station_inventory_change_page.bind(-1,key))
	next.pressed.connect(_station_inventory_change_page.bind(1,key))
	if for_chest:
		for target:Control in [frame,grid]:
			target.set_drag_forwarding(Callable(),_chest_can_drop.bind(true),_chest_drop.bind(true))
	else:
		for target:Control in [frame,grid]:target.set_drag_forwarding(Callable(),_hotbar_return_accept,_hotbar_return_drop)

func _station_inventory_search(_text:String,key:int) -> void:
	if active_storage_kind!=key: return
	station_inventory_page=0
	refresh_storage_panel()

func _station_inventory_change_page(direction:int,key:int) -> void:
	if active_storage_kind!=key: return
	station_inventory_page+=direction
	station_inventory_views[key]["search"].release_focus()
	refresh_storage_panel()

func _refresh_station_player_inventory(key:int) -> void:
	if not station_inventory_views.has(key): return
	var view:Dictionary=station_inventory_views[key]
	var query:=inventory_search_key(view["search"].text)
	var buttons:Dictionary=chest_inventory_buttons if key==CHEST else furnace_available_buttons
	buttons.clear()
	var rows:=inventory_cell_rows(query)
	view["blanks"].clear()
	var furnace_state:Dictionary=furnace_states.get(active_storage_cell,{})
	station_inventory_page=0
	var offsets:Dictionary={}
	for index in range(INVENTORY_PAGE_SIZE):
		var tile:Button=view["tiles"][index]
		var cell:Array=rows[index]
		var row:=Vector2i(int(cell[1]),int(cell[2]))
		tile.set_meta("bag_index",int(cell[0]))
		tile.set_meta("chest_kind",row.x)
		tile.set_meta("chest_count",row.y)
		var offset:=BAG_LAYOUT.offset(backpack_slots,int(cell[0]),row.x) if int(cell[0])>=0 else 0
		tile.set_meta("chest_offset",offset)
		offsets[row.x]=offset+row.y
		tile.get_child(0).call("set_inventory_icon",row.x,row.y)
		if row.x>0 and not buttons.has(row.x):buttons[row.x]=tile
		tile.disabled=false # physical backpack cells remain drag targets in any station
		# A blank chest inventory tile must still accept drops from the chest.
		if row.x==AIR:view["blanks"].append(tile)
		tile.tooltip_text="%s × %d · pilha de até 64" % [item_name(row.x),row.y] if row.x>0 else "Espaço livre"
		if row.x>0 and durable_item(row.x):
			var uses:=equipment_items(row.x)
			offset+=slot_items.count(row.x)
			if offset<uses.size():tile.tooltip_text+=" · Durabilidade %d/%d" % [int(uses[offset]),CLUB_MAX_DURABILITY if row.x==ITEM_CLUB else tool_max(row.x)]
		tile.accessibility_name=tile.tooltip_text
	view["count"].text=inventory_capacity_count_text()
	view["page"].text=inventory_capacity_text()
	_fit_storage_panel.call_deferred()

func _furnace_stack_click(tile:Button)->void:
	_furnace_inventory_click(_chest_slot_kind(tile),int(tile.get_meta("chest_count",0)),int(tile.get_meta("bag_index",-1)))

func _furnace_stack_right(event:InputEvent,tile:Button)->void:
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_RIGHT:
		var amount:=int(tile.get_meta("chest_count",0))
		_furnace_inventory_click(_chest_slot_kind(tile),amount if event.shift_pressed else _half_stack(amount),int(tile.get_meta("bag_index",-1)))
		get_viewport().set_input_as_handled()

func _furnace_stack_drag(pos:Vector2,tile:Button)->Variant:
	var data:Variant=_furnace_drag(pos,_chest_slot_kind(tile),tile)
	if data is Dictionary:data["amount"]=int(tile.get_meta("chest_count",0))
	return data

func _make_chest_grid(parent: Control) -> void:
	chest_grid_panel=HBoxContainer.new()
	chest_grid_panel.add_theme_constant_override("separation",20)
	parent.add_child(chest_grid_panel)
	_make_storage_player_inventory(chest_grid_panel,true)
	var right:=VBoxContainer.new()
	right.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	chest_grid_panel.add_child(right)
	var chest_label:=Label.new()
	chest_label.text="Itens do baú"
	right.add_child(chest_label)
	var chest_grid:=GridContainer.new()
	chest_slot_grid=chest_grid
	chest_grid.columns=7
	chest_grid.add_theme_constant_override("h_separation",3)
	chest_grid.add_theme_constant_override("v_separation",3)
	right.add_child(chest_grid)
	for target:Control in [right,chest_grid]:
		target.set_drag_forwarding(Callable(),_chest_can_drop.bind(false),_chest_drop.bind(false))
	for i in range(LAN_SESSION.STORE.CHEST_SLOTS):
		chest_item_buttons.append(_make_chest_tile(chest_grid,AIR,false))
	# Historical/debug saves may already have more distinct item stacks than
	# fit on one page. Keep every stack accessible without allowing deposits
	# until the overflow is withdrawn.
	chest_page_controls=HBoxContainer.new()
	right.add_child(chest_page_controls)
	chest_previous_page=Button.new()
	chest_previous_page.text="‹"
	chest_previous_page.pressed.connect(_chest_change_page.bind(-1))
	chest_page_controls.add_child(chest_previous_page)
	chest_page_label=Label.new()
	chest_page_label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	chest_page_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	chest_page_controls.add_child(chest_page_label)
	chest_next_page=Button.new()
	chest_next_page.text="›"
	chest_next_page.pressed.connect(_chest_change_page.bind(1))
	chest_page_controls.add_child(chest_next_page)
	var instruction:=Label.new()
	instruction.text="Arraste a pilha · direito: metade
Shift + direito: até 64"
	instruction.add_theme_font_size_override("font_size",13)
	right.add_child(instruction)
	chest_grid_panel.hide()

func _chest_change_page(direction: int) -> void:
	chest_page+=direction
	_refresh_chest_grid()

func _refresh_chest_grid() -> void:
	var items: Dictionary=_chest_group_items(active_storage_cell)
	_refresh_station_player_inventory(CHEST)
	var group:=chest_group(active_storage_cell)
	var capacity:=LAN_SESSION.STORE.CHEST_SLOTS*group.size()
	while chest_item_buttons.size()<capacity: chest_item_buttons.append(_make_chest_tile(chest_slot_grid,AIR,false))
	while chest_item_buttons.size()>capacity:
		var extra:Button=chest_item_buttons.pop_back()
		chest_slot_grid.remove_child(extra)
		extra.queue_free()
	var pages:=1
	for p:Vector3i in group:pages=maxi(pages,ceili(float(chest_slots_at(p).size())/LAN_SESSION.STORE.CHEST_SLOTS))
	chest_page=clampi(chest_page,0,pages-1)
	chest_page_controls.visible=pages>1
	chest_page_label.text="Página %d/%d · retire itens excedentes" % [chest_page+1,pages]
	chest_previous_page.disabled=chest_page<=0
	chest_next_page.disabled=chest_page>=pages-1
	for i in range(chest_item_buttons.size()):
		var button:=chest_item_buttons[i]
		button.visible=i<capacity
		var p:Vector3i=group[i/LAN_SESSION.STORE.CHEST_SLOTS]
		var index:=chest_page*LAN_SESSION.STORE.CHEST_SLOTS+i%LAN_SESSION.STORE.CHEST_SLOTS
		var rows:=chest_slots_at(p)
		var row:Array=rows[index] if index<rows.size() else CHEST_LAYOUT.EMPTY
		button.set_meta("chest_source",p)
		button.set_meta("chest_slot",index)
		button.set_meta("chest_kind",int(row[0]))
		button.set_meta("chest_count",int(row[1]))
		var offset:=0
		for j in range(mini(index,rows.size())):
			if int(rows[j][0])==int(row[0]):offset+=int(rows[j][1])
		button.set_meta("chest_offset",offset)
		button.get_child(0).call("set_inventory_icon",int(row[0]),int(row[1]))
		button.tooltip_text=("%s × %d/64 · arraste/Shift + direito tudo; direito metade" % [item_name(int(row[0])),int(row[1])]) if int(row[0])!=AIR else "Espaço livre · arraste da mochila ou hotbar"
		if int(row[2])>0:button.tooltip_text+=" · Durabilidade "+str(int(row[2]))
		button.accessibility_name=button.tooltip_text

func make_storage_panel(root: Control) -> void:
	storage_panel=PanelContainer.new()
	root.add_child(storage_panel)
	storage_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	storage_panel.grow_horizontal=Control.GROW_DIRECTION_BOTH
	storage_panel.grow_vertical=Control.GROW_DIRECTION_BOTH
	get_viewport().size_changed.connect(_fit_storage_panel)
	storage_panel.minimum_size_changed.connect(func():_fit_storage_panel.call_deferred())
	var box:=VBoxContainer.new()
	storage_panel.add_child(box)
	storage_heading=Label.new()
	storage_heading.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(storage_heading)
	storage_select=OptionButton.new()
	storage_select.item_selected.connect(func(_index: int): refresh_storage_summary())
	box.add_child(storage_select)
	storage_summary=Label.new()
	storage_summary.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	storage_summary.custom_minimum_size.y=60
	box.add_child(storage_summary)
	storage_buttons=HBoxContainer.new()
	box.add_child(storage_buttons)
	var labels: Array[String]=["Guardar 1","Guardar até 64","Retirar 1","Retirar tudo"]
	for i in range(labels.size()):
		var button:=Button.new()
		button.text=labels[i]
		button.pressed.connect(storage_action.bind(i))
		storage_buttons.add_child(button)
	_make_chest_grid(box)
	furnace_buttons=HBoxContainer.new()
	furnace_buttons.add_theme_constant_override("separation",18)
	box.add_child(furnace_buttons)
	_make_storage_player_inventory(furnace_buttons,false)
	var ingredients:=VBoxContainer.new()
	ingredients.alignment=BoxContainer.ALIGNMENT_CENTER
	furnace_buttons.add_child(ingredients)
	var raw_label:=Label.new()
	raw_label.text="Material"
	raw_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	ingredients.add_child(raw_label)
	furnace_input_slot=_make_furnace_slot(ingredients,"Material para fundir",_furnace_withdraw.bind(FURNACE_QUEUE.RAW))
	furnace_input_slot.size_flags_horizontal=Control.SIZE_SHRINK_CENTER
	furnace_input_slot.set_drag_forwarding(_furnace_output_drag.bind(FURNACE_QUEUE.RAW,furnace_input_slot),_furnace_can_drop.bind(FURNACE_QUEUE.RAW),_furnace_drop.bind(FURNACE_QUEUE.RAW))
	furnace_input_slot.gui_input.connect(_furnace_slot_right.bind(FURNACE_QUEUE.RAW))
	var fuel_label:=Label.new()
	fuel_label.text="Combustível"
	fuel_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	ingredients.add_child(fuel_label)
	furnace_fuel_slot=_make_furnace_slot(ingredients,"Combustível da fornalha",_furnace_withdraw.bind(FURNACE_QUEUE.FUEL))
	furnace_fuel_slot.size_flags_horizontal=Control.SIZE_SHRINK_CENTER
	furnace_fuel_slot.set_drag_forwarding(_furnace_output_drag.bind(FURNACE_QUEUE.FUEL,furnace_fuel_slot),_furnace_can_drop.bind(FURNACE_QUEUE.FUEL),_furnace_drop.bind(FURNACE_QUEUE.FUEL))
	furnace_fuel_slot.gui_input.connect(_furnace_slot_right.bind(FURNACE_QUEUE.FUEL))
	var arrow:=Label.new()
	arrow.text="→"
	arrow.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	arrow.add_theme_font_size_override("font_size",30)
	furnace_buttons.add_child(arrow)
	var result_box:=VBoxContainer.new()
	result_box.alignment=BoxContainer.ALIGNMENT_CENTER
	result_box.custom_minimum_size.x=108
	furnace_buttons.add_child(result_box)
	var result_label:=Label.new()
	result_label.text="Resultado"
	result_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	result_box.add_child(result_label)
	furnace_output_slot=_make_furnace_slot(result_box,"Recolher resultado",_furnace_withdraw.bind(FURNACE_QUEUE.RESULT))
	furnace_output_slot.size_flags_horizontal=Control.SIZE_SHRINK_CENTER
	furnace_output_slot.gui_input.connect(_furnace_slot_right.bind(FURNACE_QUEUE.RESULT))
	furnace_output_slot.set_drag_forwarding(_furnace_output_drag.bind(FURNACE_QUEUE.RESULT,furnace_output_slot),Callable(),Callable())
	furnace_progress=ProgressBar.new()
	furnace_progress.max_value=5.0
	furnace_progress.custom_minimum_size=Vector2(108,21)
	result_box.add_child(furnace_progress)
	var close:=Button.new()
	close.text="Voltar (E)"
	close.pressed.connect(func(): set_inventory(false))
	box.add_child(close)
	storage_panel.hide()

func _fit_storage_panel() -> void:
	if not is_inside_tree() or not is_instance_valid(storage_panel) or not storage_panel.visible: return
	var viewport_size:=get_viewport().get_visible_rect().size
	var available:=Vector2(maxf(1.0,viewport_size.x-20),maxf(1.0,viewport_size.y-164.0-20.0))
	# Double chests expose all 56 slots; fit the complete frame, never scroll.
	var extent:=storage_panel.get_combined_minimum_size()
	if not storage_panel.size.is_equal_approx(extent): storage_panel.size=extent
	storage_panel.pivot_offset=extent*.5
	var factor:=clampf(minf(available.x/maxf(1.0,extent.x),available.y/maxf(1.0,extent.y)),.05,1.0)
	storage_panel.scale=Vector2.ONE*factor
	storage_panel.position=Vector2(viewport_size.x*.5,(viewport_size.y-164.0)*.5)-extent*.5

func storage_action(action: int) -> void:
	if active_storage_kind!=CHEST: return
	var kind:=storage_select.get_selected_id()
	if lan_mode:
		if is_instance_valid(lan): lan.call("request_chest_transfer",active_storage_cell,kind,action<2,1 if action in [0,2] else 64)
	else: chest_transfer(active_storage_cell,kind,action<2,1 if action in [0,2] else 64)
	refresh_storage_panel()

func refresh_storage_summary() -> void:
	if active_storage_kind!=CHEST: return
	var items: Dictionary=_chest_group_items(active_storage_cell)
	var kind:=storage_select.get_selected_id()
	if kind<=0:
		storage_summary.text="Baú: %d/%d espaços ocupados" % [_chest_group_used(active_storage_cell),LAN_SESSION.STORE.CHEST_SLOTS*chest_group(active_storage_cell).size()]
		return
	var entry: Array=items.get(kind,[0,[]])
	var occupied:=_chest_group_used(active_storage_cell)
	var capacity:=LAN_SESSION.STORE.CHEST_SLOTS*chest_group(active_storage_cell).size()
	storage_summary.text="Baú: %d/%d espaços ocupados · até 64 por espaço" % [occupied,capacity]
	if occupied>capacity: storage_summary.text+="\nBaú acima da capacidade: retire os itens excedentes antes de guardar mais."

func refresh_storage_panel() -> void:
	if not performance_logger.enabled:
		_perf_refresh_storage_panel()
		return
	var started:=Time.get_ticks_usec()
	_perf_refresh_storage_panel()
	performance_logger.record_work("storage",Time.get_ticks_usec()-started)

func _perf_refresh_storage_panel() -> void:
	if active_storage_kind==CHEST:
		storage_heading.text=("Baú duplo de madeira" if chest_group(active_storage_cell).size()==2 else "Baú de madeira")+(" · ferramentas ficam no inventário" if lan_mode else "")
		var selected_id:=storage_select.get_selected_id()
		storage_select.clear()
		var items: Dictionary=_chest_group_items(active_storage_cell)
		for kind: int in inventory_kinds():
			if not _chest_item_allowed(kind): continue
			if stock(kind)>0 or items.has(kind):
				var entry: Array=items.get(kind,[0,[]])
				storage_select.add_item("%s (você %d, baú %d)" % [item_name(kind),stock(kind),int(entry[0])],kind)
		for i in range(storage_select.item_count):
			if storage_select.get_item_id(i)==selected_id: storage_select.select(i)
		_refresh_chest_grid()
		refresh_storage_summary()
	elif active_storage_kind==FURNACE:
		storage_heading.text="Fornalha"
		_refresh_furnace_panel()

# At most one temporary hinge per nearby open chest. Closed collision remains
# fixed and the normal closed lids stay batched inside each sector mesh.
func _rebuild_chest_lid_cells(cells:Array)->void:
	var keys:Dictionary={}
	for p:Vector3i in cells:keys[sector_at(p)]=true
	for key:Vector2i in keys:
		if chunks.has(key):build_sector(key)

func clear_chest_lid(cell:Vector3i)->void:
	var found:Variant=_chest_lid_for(cell)
	if not found is Vector3i:return
	var anchor:Vector3i=found
	var entry:Dictionary=chest_lids[anchor]
	chest_lids.erase(anchor)
	if entry["tween"]!=null:entry["tween"].kill()
	entry["body"].queue_free()
	_rebuild_chest_lid_cells(entry.get("cells",[anchor]))

func animate_chest_lid(cell:Vector3i)->void:
	if block_at(cell)!=CHEST:return
	var cells:=chest_group(cell)
	cell=cells[0]
	for p:Vector3i in cells:
		if not chunks.has(sector_at(p)):return
	# If pairing changed while open, dispose of the previous single/pair
	# hinge before creating the new one.
	for p:Vector3i in cells:
		var old:Variant=_chest_lid_for(p)
		if old is Vector3i and chest_lids[old].get("cells",[])!=cells:clear_chest_lid(p)
	if not chest_lids.has(cell):
		var turn:=posmod(int(structure_orientation.get(cell,0)),4)
		if chest_lid_mesh==null:
			var st:=SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			_chest_lid_half(st,Vector3i.ZERO,0,0,true)
			chest_lid_mesh=st.commit()
			chest_lid_mesh.surface_set_material(0,material)
			chest_lid_shape=chest_lid_mesh.create_trimesh_shape()
		var lid_mesh:=chest_lid_mesh
		var lid_shape:=chest_lid_shape
		if cells.size()==2:
			var seam:=_chest_local_side(cell,cells[1],turn)
			var st:=SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			_chest_lid_half(st,Vector3i.ZERO,0,seam,true)
			_chest_lid_half(st,Vector3i(seam,0,0),0,-seam,false)
			lid_mesh=st.commit()
			lid_mesh.surface_set_material(0,material)
			lid_shape=lid_mesh.create_trimesh_shape()
		var center:=Vector3(.5,0,.5)
		var hinge:=Vector3(.5,.58,.95)
		var body:=StaticBody3D.new()
		body.position=Vector3(cell)+center
		body.rotation.y=float(turn)*PI*.5
		add_child(body)
		var collider:=CollisionShape3D.new()
		collider.shape=lid_shape
		collider.position=-center
		body.add_child(collider)
		var pivot:=Node3D.new()
		pivot.position=hinge-center
		body.add_child(pivot)
		var visual:=MeshInstance3D.new()
		visual.mesh=lid_mesh
		visual.position=-hinge
		visual.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pivot.add_child(visual)
		chest_lids[cell]={"body":body,"hinge":pivot,"tween":null,"closing":true,"cells":cells.duplicate()}
		_rebuild_chest_lid_cells(cells)
	var entry:Dictionary=chest_lids[cell]
	if not entry["closing"]:return
	entry["closing"]=false
	if entry["tween"]!=null:entry["tween"].kill()
	var tween:=create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	entry["tween"]=tween
	tween.tween_property(entry["hinge"],"rotation:x",deg_to_rad(78.0),.25)

func close_chest_lid(cell: Vector3i) -> void:
	if not chest_lids.has(cell): return
	if block_at(cell)!=CHEST:
		clear_chest_lid(cell)
		return
	var entry: Dictionary=chest_lids[cell]
	if entry["closing"]: return
	entry["closing"]=true
	if entry["tween"]!=null: entry["tween"].kill()
	var tween:=create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	entry["tween"]=tween
	tween.tween_property(entry["hinge"],"rotation:x",0.0,.20)
	tween.tween_callback(clear_chest_lid.bind(cell))

func lan_chest_view_sync(cell: Vector3i,opened: bool) -> void:
	if opened: open_chest_cells[cell]=true
	else: open_chest_cells.erase(cell)
	refresh_chest_lids()

func lan_clear_chest_views() -> void:
	open_chest_cells.clear()
	for cell: Vector3i in chest_lids.keys(): clear_chest_lid(cell)

func refresh_chest_lids() -> void:
	if not is_instance_valid(player):return
	for cell:Vector3i in chest_lids.keys():
		var members:Array=chest_lids[cell].get("cells",[cell])
		var loaded:=true
		var opened:=false
		for p:Vector3i in members:
			if block_at(p)!=CHEST or not chunks.has(sector_at(p)):loaded=false
			if open_chest_cells.has(p):opened=true
		if not loaded or Vector3(cell).distance_squared_to(player.position)>144.0 or chest_group(cell)!=members:
			clear_chest_lid(cell)
		elif not opened:close_chest_lid(cell)
	for cell:Vector3i in open_chest_cells:
		if block_at(cell)==CHEST and Vector3(cell).distance_squared_to(player.position)<=100.0:animate_chest_lid(cell)

func leave_chest_storage() -> void:
	if active_storage_kind!=CHEST: return
	if lan_mode:
		if is_instance_valid(lan): lan.request_chest_view(active_storage_cell,false)
	else:
		for p: Vector3i in chest_group(active_storage_cell): lan_chest_view_sync(p,false)

func open_storage(cell: Vector3i,kind: int) -> void:
	_reset_craft_gesture()
	cancel_mining()
	if kind!=CHEST or active_storage_cell!=cell:
		leave_chest_storage()
		chest_page=0
	active_storage_kind=kind
	active_storage_cell=cell
	if kind==CHEST:
		if lan_mode:
			if is_instance_valid(lan): lan.request_chest_view(cell,true)
		else:
			for p: Vector3i in chest_group(cell): lan_chest_view_sync(p,true)
	inventory_open=true
	inventory_panel.hide()
	storage_panel.show()
	hotbar.mouse_filter=Control.MOUSE_FILTER_STOP
	# Keep legacy actions callable, but the two graphical grids replace them.
	storage_select.hide()
	storage_buttons.hide()
	chest_grid_panel.visible=kind==CHEST
	station_inventory_page=0
	station_inventory_views[kind]["search"].text=""
	furnace_buttons.visible=kind==FURNACE
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	refresh_storage_panel()
	_fit_storage_panel.call_deferred()

func toggle_armor(kind:int,source_bag:int=-1,source_hot:int=0,expected_uses:int=-1)->bool:
	if kind not in ALL_ARMOR_ITEMS:return false
	var equip:=not worn_armor.has(kind)
	if lan_mode:
		if not is_instance_valid(lan) or not lan.ready_for_play:return false
		lan.request_wolf_armor(kind,equip,source_bag,source_hot,expected_uses)
		return true
	_reconcile_hotbar()
	var result:=LAN_SESSION.STORE.armor_transaction(inventory_snapshot(),{"slots":slot_items,"amounts":slot_amounts,"bag_rows":backpack_slots},_equipment_snapshot(),EQUIP.as_rows(worn_armor),kind,equip,selected,source_bag,source_hot,expected_uses)
	if result.is_empty():
		hit_text="Sem espaço ou peça indisponível."
		return false
	for k:int in ALL_ARMOR_ITEMS:equipment_items(k).assign(result["tools"].get(k,[]))
	_apply_hotbar_layout(result)
	worn_armor=result["armor"]
	hit_text=item_name(kind)+( " equipado" if equip else " removido")
	hud_update()
	return true

func armor_protection() -> int:
	var rating:=0
	for kind:int in ALL_ARMOR_ITEMS:
		if int(worn_armor.get(kind,0))>0:rating+=int(EQUIP.PROTECTION.get(kind,0))
	return clampi(rating,0,100)

func _armor_placeholder(slot:int)->Texture2D:
	# Distinct profiles in subdued high-contrast outline; no color-only cues.
	var paths:Array[String]=["M14 28V20Q14 9 32 9Q50 9 50 20V28H42V39H22V28Z","M8 19L22 10H42L56 19L48 35L42 31V53H22V31L16 35Z","M18 10H46L49 54H34L32 31L30 54H15Z","M12 12H26V37L30 42V53H7V42L12 37ZM38 12H52V37L57 42V53H34V42L38 37Z"]
	var image:=Image.new()
	image.load_svg_from_string('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64" width="64" height="64"><path d="'+paths[slot]+'" stroke="#a9b8b6" stroke-width="2.5" opacity=".62" fill="none" stroke-linejoin="round"/></svg>')
	return ImageTexture.create_from_image(image)

func _make_armor_column(parent:VBoxContainer)->void:
	var title:=Label.new()
	title.text="Armadura"
	title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(title)
	for i in range(4):
		var button:=Button.new()
		button.name="ArmorSlot"+str(i)
		button.custom_minimum_size=Vector2(78,88)
		button.size_flags_horizontal=Control.SIZE_SHRINK_CENTER
		button.pressed.connect(armor_button_pressed.bind(ARMOR_ITEMS[i]))
		button.set_drag_forwarding(Callable(),_armor_accept.bind(i),_armor_drop.bind(i))
		parent.add_child(button)
		var icon:=HOTBAR.new()
		icon.name="EquippedIcon"
		button.add_child(icon)
		icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		icon.offset_bottom=-12
		icon.mouse_filter=Control.MOUSE_FILTER_IGNORE
		icon.call("set_atlas",material.albedo_texture)
		var placeholder:=TextureRect.new()
		placeholder.name="EmptySlotIcon"
		placeholder.texture=_armor_placeholder(i)
		placeholder.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		placeholder.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		button.add_child(placeholder)
		placeholder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		placeholder.offset_left=9;placeholder.offset_top=9;placeholder.offset_right=-9;placeholder.offset_bottom=-9
		placeholder.mouse_filter=Control.MOUSE_FILTER_IGNORE
		var durability:=Label.new()
		durability.name="Durability"
		durability.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		durability.add_theme_font_size_override("font_size",12)
		durability.add_theme_color_override("font_outline_color",Color.BLACK)
		durability.add_theme_constant_override("outline_size",4)
		button.add_child(durability)
		durability.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		durability.offset_top=-15
		durability.mouse_filter=Control.MOUSE_FILTER_IGNORE
		armor_buttons.append(button)

func _armor_drag_source(data:Variant,slot:int)->Dictionary:
	if not inventory_open or active_storage_kind!=AIR or not data is Dictionary:return {}
	if lan_mode and (not is_instance_valid(lan) or not lan.ready_for_play or lan.hotbar_pending):return {}
	var kind:=int(data.get("inventory_item",data.get("hotbar_kind",0)))
	if EQUIP.slot(kind)!=slot or worn_armor.has(kind) or _craft_reserved(kind)>0:return {}
	var cell:=int(data.get("bag_source",-1))
	var hot:=int(data.get("hotbar_slot",0))
	if cell>=0:
		if hot!=0 or cell>=backpack_slots.size() or int(backpack_slots[cell][0])!=kind or int(backpack_slots[cell][1])!=1:return {}
	elif hot>0:
		if hot>slot_items.size() or int(slot_items[hot-1])!=kind or int(slot_amounts[hot-1])!=1:return {}
	else:return {}
	var index:=LAN_SESSION.STORE.armor_token_index(kind,slot_items,backpack_slots,hot-1,cell)
	var uses:=equipment_items(kind)
	if index<0 or index>=uses.size():return {}
	var expected:=int(data.get("armor_drag_uses",-1))
	if expected<1 or int(uses[index])!=expected:return {}
	return {"kind":kind,"bag":cell,"hot":hot,"uses":expected}

func _armor_accept(_pos:Vector2,data:Variant,slot:int)->bool:
	return not _armor_drag_source(data,slot).is_empty()

func _armor_drop(_pos:Vector2,data:Variant,slot:int)->void:
	var source:=_armor_drag_source(data,slot)
	if not source.is_empty() and toggle_armor(source["kind"],source["bag"],source["hot"],source["uses"]):refresh_inventory()

func refresh_armor_buttons() -> void:
	for i in range(armor_buttons.size()):
		var kind:int=armor_slot_item(i)
		var remaining:=int(worn_armor.get(kind,0))
		var label:String=["Cabeça","Tronco","Pernas","Pés"][i]
		var button:=armor_buttons[i]
		button.text=""
		button.get_node("EquippedIcon").visible=remaining>0
		button.get_node("EquippedIcon").call("set_inventory_icon",kind,1 if remaining>0 else 0)
		button.get_node("EmptySlotIcon").visible=remaining<=0
		button.get_node("Durability").text="%d/%d" % [remaining,tool_max(kind)] if remaining>0 else ""
		button.tooltip_text=(label+" · "+item_name(kind)+" · %d/%d · clique para retirar" % [remaining,tool_max(kind)]) if remaining>0 else label+" · arraste uma peça ou clique para equipar"
		button.accessibility_name=button.tooltip_text
		# Keep the empty Control enabled so Godot can accept validated drops.
		button.disabled=false

func armor_slot_item(i:int)->int:
	var wolf:int=WOLF_ARMOR_ITEMS[i]
	var iron:int=ARMOR_ITEMS[i]
	return wolf if worn_armor.has(wolf) or (not worn_armor.has(iron) and stock(wolf)>0) else iron

func armor_button_pressed(kind: int) -> void:
	if toggle_armor(armor_slot_item(ARMOR_ITEMS.find(kind))): refresh_inventory()

func shield_is_held() -> bool:
	return not menu_open and not command_open and not inventory_open and selected_material()==ITEM_SHIELD and tool_remaining(ITEM_SHIELD)>0 and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and (not lan_mode or (not lan_disconnected and not lan_exit_pending and sleep_phase==0 and not lan_sleeping and not (is_instance_valid(sign_dialog) and sign_dialog.visible)))

func combat_damage_amount(amount: int,attacker: Vector3,blocking: bool) -> int:
	if amount<=0 or lan_mode: return maxi(0,amount)
	var reduced:=amount
	var toward:=attacker-player.position
	toward.y=0.0
	var forward: Vector3=-player.basis.z
	forward.y=0.0
	if blocking and selected_material()==ITEM_SHIELD and tool_remaining(ITEM_SHIELD)>0 and toward.length_squared()>.001 and forward.normalized().dot(toward.normalized())>=.35:
		reduced=maxi(1,ceili(float(reduced)*.30))
		wear_tool(ITEM_SHIELD)
	var rating:=armor_protection()
	if rating>0:
		reduced=maxi(1,ceili(float(reduced)*(1.0-float(rating)/100.0)))
		for kind: int in ALL_ARMOR_ITEMS:
			if not worn_armor.has(kind): continue
			var uses:=int(worn_armor[kind])-1
			if uses<=0: worn_armor.erase(kind)
			else: worn_armor[kind]=uses
	return reduced

func apply_combat_damage(amount: int,attacker: Vector3,reason: String) -> void:
	apply_damage(combat_damage_amount(amount,attacker,shield_is_held()),reason)

func launch_bow(origin: Vector3,direction: Vector3) -> bool:
	if lan_mode:
		if selected_material()!=ITEM_BOW or tool_remaining(ITEM_BOW)<=0 or not is_instance_valid(lan):return false
		if stock(ITEM_ARROW)<=0:hit_text="Sem flechas";return false
		return bool(lan.request_bow_fire(player.rotation.y,look_pitch))
	if selected_material()!=ITEM_BOW or tool_remaining(ITEM_BOW)<=0 or bow_cooldown>0.0: return false
	if arrow_count<=0:
		hit_text="Sem flechas"
		return false
	if not origin.is_finite() or not direction.is_finite() or direction.length_squared()<.001 or bow_projectiles.size()>=8: return false
	var dir:=direction.normalized()
	var node:=MeshInstance3D.new()
	node.mesh=shot_mesh
	node.material_override=shot_material
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	node.global_position=origin+dir*.15
	node.look_at(node.global_position+dir,Vector3.FORWARD if absf(dir.dot(Vector3.UP))>.95 else Vector3.UP)
	bow_projectiles.append({"node":node,"dir":dir,"distance":0.0})
	change_stock(ITEM_ARROW,-1)
	wear_tool(ITEM_BOW)
	bow_cooldown=.75
	hit_text="Flecha lançada"
	hud_update()
	return true

# Only authority calls the physics trace. The guest visual projectile is
# never a gameplay collider, never creates loot, and never resolves hits.
func lan_bow_trace(start:Vector3,end:Vector3,exclude:Array[RID])->Dictionary:
	var query:=PhysicsRayQueryParameters3D.create(start,end,3,exclude)
	var ray:=get_world_3d().direct_space_state.intersect_ray(query)
	var hit:Dictionary={}
	if not ray.is_empty():
		hit={"distance":start.distance_to(ray.position)}
		if ray.collider==goblin:hit["mob"]=0
		elif is_instance_valid(ray.collider) and ray.collider.has_meta("creature_id"):hit["mob"]=int(ray.collider.get_meta("creature_id"))
	# Authority may not have collision meshes near a far-away guest. In
	# those sectors conservatively stop at actual solid terrain, respecting
	# deterministic trees/edits, so no arrow passes an unloaded wall.
	var steps:=maxi(1,ceili(start.distance_to(end)*20.0))
	for i in range(steps+1):
		var point:=start.lerp(end,float(i)/steps)
		var cell:=Vector3i(floori(point.x),floori(point.y),floori(point.z))
		if chunks.has(sector_at(cell)):continue
		ensure_dynamic_tree(sector_at(cell))
		if solid_at(cell)!=AIR:
			var distance:=start.distance_to(point)
			if distance<float(hit.get("distance",INF)):hit={"distance":distance}
			break
	return hit

func lan_bow_visual_spawn(id:int,pos:Vector3,dir:Vector3)->void:
	if lan_bow_visuals.has(id) or lan_bow_visuals.size()>=8:return
	var node:=MeshInstance3D.new()
	node.mesh=shot_mesh
	node.material_override=shot_material
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	node.global_position=pos
	node.look_at(pos+dir,Vector3.FORWARD if absf(dir.dot(Vector3.UP))>.95 else Vector3.UP)
	lan_bow_visuals[id]={"node":node,"dir":dir,"distance":0.0}

func lan_bow_visual_move(id:int,pos:Vector3)->void:
	if lan_bow_visuals.has(id) and is_instance_valid(lan_bow_visuals[id]["node"]):
		lan_bow_visuals[id]["node"].global_position=pos

func lan_bow_visual_remove(id:int)->void:
	if not lan_bow_visuals.has(id):return
	var node:Node3D=lan_bow_visuals[id]["node"]
	if is_instance_valid(node):node.queue_free()
	lan_bow_visuals.erase(id)

func advance_lan_bow_visuals(dt:float)->void:
	if not is_instance_valid(lan) or lan.hosting:return
	for id:int in lan_bow_visuals.keys():
		var shot:Dictionary=lan_bow_visuals[id]
		var length:=minf(16.0-float(shot["distance"]),dt*25.0)
		if length<=.0001 or not is_instance_valid(shot["node"]):lan_bow_visual_remove(id);continue
		shot["node"].global_position+=Vector3(shot["dir"])*length
		shot["distance"]=float(shot["distance"])+length

func resolve_bow_hit(body: Object) -> bool:
	if not is_instance_valid(body): return false
	if body==goblin: return damage_goblin(28)
	if body.has_meta("creature_id") and is_instance_valid(mob_manager):
		return bool(mob_manager.call("hurt_creature",body,28))
	return false

func advance_bow(dt: float) -> void:
	bow_cooldown=maxf(0.0,bow_cooldown-dt)
	for i in range(bow_projectiles.size()-1,-1,-1):
		var shot: Dictionary=bow_projectiles[i]
		var node: MeshInstance3D=shot["node"]
		if not is_instance_valid(node):
			bow_projectiles.remove_at(i)
			continue
		var start: Vector3=node.global_position
		var dir: Vector3=shot["dir"]
		var length:=minf(16.0-float(shot["distance"]),dt*25.0)
		var end:=start+dir*length
		var q:=PhysicsRayQueryParameters3D.create(start,end,3,[player.get_rid()])
		var hit:=get_world_3d().direct_space_state.intersect_ray(q)
		if not hit.is_empty(): resolve_bow_hit(hit.collider)
		if not hit.is_empty() or float(shot["distance"])+length>=16.0:
			node.queue_free()
			bow_projectiles.remove_at(i)
		else:
			node.global_position=end
			shot["distance"]=float(shot["distance"])+length

func make_inventory(root: Control) -> void:
	inventory_panel=PanelContainer.new()
	root.add_child(inventory_panel)
	inventory_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	inventory_panel.custom_minimum_size.x=940
	inventory_panel.grow_horizontal=Control.GROW_DIRECTION_BOTH
	inventory_panel.grow_vertical=Control.GROW_DIRECTION_BOTH
	inventory_panel.minimum_size_changed.connect(_queue_inventory_fit)
	get_viewport().size_changed.connect(_queue_inventory_fit)
	var box:=VBoxContainer.new()
	inventory_panel.add_child(box)
	var title:=Label.new()
	title.text="Inventário · arraste para a hotbar; Shift + direito: espaço livre
Direito na hotbar: esvaziar atalho (sem jogar o item fora)"
	box.add_child(title)
	var layout:=HBoxContainer.new()
	layout.add_theme_constant_override("separation",18)
	box.add_child(layout)
	var equipment:=VBoxContainer.new()
	equipment.name="EquipmentColumn"
	equipment.add_theme_constant_override("separation",4)
	layout.add_child(equipment)
	_make_armor_column(equipment)
	var left:=VBoxContainer.new()
	left.name="BackpackColumn"
	layout.add_child(left)
	inventory_slot=OptionButton.new()
	for i in range(1,7): inventory_slot.add_item("Espaço %d" % i,i)
	left.add_child(inventory_slot)
	var search_row:=HBoxContainer.new()
	left.add_child(search_row)
	inventory_search=LineEdit.new()
	inventory_search.placeholder_text="Buscar item por nome"
	inventory_search.clear_button_enabled=true
	inventory_search.max_length=48
	inventory_search.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	inventory_search.text_changed.connect(_inventory_search_changed)
	inventory_search.text_submitted.connect(func(_text: String): inventory_search.release_focus())
	search_row.add_child(inventory_search)
	inventory_count_label=Label.new()
	inventory_count_label.custom_minimum_size.x=78
	inventory_count_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	inventory_count_label.add_theme_font_size_override("font_size",14)
	search_row.add_child(inventory_count_label)
	var scroll:=ScrollContainer.new()
	# The first four rows must fit without scrolling, at every viewport.
	scroll.custom_minimum_size=Vector2(480,336)
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	left.add_child(scroll)
	inventory_items=GridContainer.new()
	inventory_items.columns=5
	inventory_items.size_flags_horizontal=Control.SIZE_SHRINK_CENTER
	inventory_items.add_theme_constant_override("h_separation",8)
	inventory_items.add_theme_constant_override("v_separation",6)
	scroll.add_child(inventory_items)
	for target:Control in [scroll,inventory_items]: target.set_drag_forwarding(Callable(),_hotbar_return_accept,_hotbar_return_drop)
	var pagination:=HBoxContainer.new()
	pagination.add_theme_constant_override("separation",8)
	left.add_child(pagination)
	inventory_prev_page=Button.new()
	inventory_prev_page.hide()
	inventory_prev_page.text="‹ Anterior"
	inventory_prev_page.tooltip_text="Mostrar os 20 tipos anteriores"
	inventory_prev_page.pressed.connect(_inventory_change_page.bind(-1))
	pagination.add_child(inventory_prev_page)
	inventory_page_label=Label.new()
	inventory_page_label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	inventory_page_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	inventory_page_label.text="0/20 espaços"
	inventory_page_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	pagination.add_child(inventory_page_label)
	inventory_next_page=Button.new()
	inventory_next_page.hide()
	inventory_next_page.text="Próxima ›"
	inventory_next_page.tooltip_text="Mostrar os próximos 20 tipos"
	inventory_next_page.pressed.connect(_inventory_change_page.bind(1))
	pagination.add_child(inventory_next_page)
	var right:=VBoxContainer.new()
	right.name="CraftingColumn"
	right.custom_minimum_size.x=320
	right.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	layout.add_child(right)
	craft_heading=Label.new()
	right.add_child(craft_heading)
	var book_row:=HBoxContainer.new()
	book_row.add_theme_constant_override("separation",8)
	right.add_child(book_row)
	var book_label:=Label.new()
	book_label.text="Receitas rápidas"
	book_label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	book_row.add_child(book_label)
	recipe_book_button=Button.new()
	recipe_book_button.icon=_recipe_book_icon()
	recipe_book_button.custom_minimum_size=Vector2(42,36)
	recipe_book_button.toggle_mode=true
	recipe_book_button.tooltip_text="Abrir/fechar livro de receitas"
	recipe_book_button.accessibility_name="Abrir ou fechar livro de receitas"
	recipe_book_button.toggled.connect(_set_recipe_book)
	book_row.add_child(recipe_book_button)
	recipe_filter_button=Button.new()
	recipe_filter_button.toggle_mode=true
	recipe_filter_button.custom_minimum_size=Vector2(110,36)
	recipe_filter_button.icon=_recipe_filter_icon(false)
	recipe_filter_button.text="Todas"
	recipe_filter_button.toggled.connect(_set_recipe_filter)
	book_row.add_child(recipe_filter_button)
	recipe_filter_button.disabled=true
	_set_recipe_filter(false)
	# Retain the index and its existing validation path for recipe automation and tests.
	recipe_picker=OptionButton.new()
	recipe_picker.item_selected.connect(_pick_recipe)
	right.add_child(recipe_picker)
	recipe_picker.hide()
	var crafting:=HBoxContainer.new()
	recipe_crafting_row=crafting
	crafting.alignment=BoxContainer.ALIGNMENT_CENTER
	crafting.add_theme_constant_override("separation",3)
	right.add_child(crafting)
	craft_grid=GridContainer.new()
	craft_grid.add_theme_constant_override("h_separation",0)
	craft_grid.add_theme_constant_override("v_separation",0)
	crafting.add_child(craft_grid)
	var arrow:=Label.new()
	arrow.text="→"
	arrow.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	arrow.add_theme_font_size_override("font_size",26)
	crafting.add_child(arrow)
	craft_result_button=Button.new()
	craft_result_button.custom_minimum_size=Vector2(78,78)
	craft_result_button.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	craft_result_button.flat=true
	craft_result_button.tooltip_text="Clique para recolher o resultado"
	craft_result_button.pressed.connect(take_craft_result.bind(false))
	crafting.add_child(craft_result_button)
	craft_result_icon=HOTBAR.new()
	craft_result_button.add_child(craft_result_icon)
	craft_result_icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	craft_result_icon.mouse_filter=Control.MOUSE_FILTER_IGNORE
	craft_result_icon.call("set_atlas",material.albedo_texture)
	recipe_book_panel=ScrollContainer.new()
	recipe_book_panel.custom_minimum_size=Vector2(308,336)
	recipe_book_panel.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	recipe_book_panel.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_AUTO
	layout.add_child(recipe_book_panel)
	recipe_book_grid=GridContainer.new()
	recipe_book_grid.columns=4
	recipe_book_grid.add_theme_constant_override("h_separation",2)
	recipe_book_grid.add_theme_constant_override("v_separation",2)
	recipe_book_grid.size_flags_horizontal=Control.SIZE_SHRINK_CENTER
	recipe_book_panel.add_child(recipe_book_grid)
	recipe_book_panel.hide()
	recipe_feedback=Label.new()
	recipe_feedback.custom_minimum_size=Vector2(286,38)
	recipe_feedback.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	recipe_feedback.add_theme_font_size_override("font_size",14)
	right.add_child(recipe_feedback)
	var hint:=Label.new()
	hint.text="Esquerdo: pegue ou coloque até 64. Direito: pegue metade ou coloque 1.\nSegure e arraste com o direito para dividir igualmente.\nShift + ingrediente: preencha casas vazias. Shift + resultado: fabricar o máximo."
	hint.custom_minimum_size.x=286
	hint.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	hint.add_theme_font_size_override("font_size",13)
	right.add_child(hint)
	refresh_armor_buttons()
	var close:=Button.new()
	close.text="Voltar (E)"
	close.pressed.connect(func(): set_inventory(false))
	box.add_child(close)
	craft_cursor_icon=HOTBAR.new()
	root.add_child(craft_cursor_icon)
	craft_cursor_icon.size=Vector2(68,68)
	craft_cursor_icon.mouse_filter=Control.MOUSE_FILTER_IGNORE
	craft_cursor_icon.z_index=10
	craft_cursor_icon.call("set_atlas",material.albedo_texture)
	craft_cursor_icon.hide()
	build_craft_grid(false)
	inventory_panel.hide()
	_fit_inventory_panel.call_deferred()

var inventory_fit_queued:=false

func _queue_inventory_fit()->void:
	if inventory_fit_queued:return
	inventory_fit_queued=true
	_fit_inventory_panel.call_deferred()

func _fit_inventory_panel() -> void:
	inventory_fit_queued=false
	if not is_inside_tree() or not is_instance_valid(inventory_panel) or not inventory_panel.visible: return
	var viewport_size:=get_viewport().get_visible_rect().size
	# The six-slot hotbar is a drag target while inventory is open; never
	# let the larger panel overlap it. Center the panel in the upper region.
	var reserved_bottom:=164.0
	var available:=Vector2(maxf(1.0,viewport_size.x-20.0),maxf(1.0,viewport_size.y-reserved_bottom-20.0))
	# Container minimum changes when the book opens/closes, grid changes,
	# or wrapping labels finish layout. Shrink to actual contents each time.
	var extent:=inventory_panel.get_combined_minimum_size()
	if not inventory_panel.size.is_equal_approx(extent):inventory_panel.size=extent
	inventory_panel.pivot_offset=extent*.5
	var scale_factor:=clampf(minf(available.x/maxf(1.0,extent.x),available.y/maxf(1.0,extent.y)),.05,1.0)
	inventory_panel.scale=Vector2.ONE*scale_factor
	inventory_panel.position=Vector2(viewport_size.x*.5,(viewport_size.y-reserved_bottom)*.5)-extent*.5

func _recipe_book_icon() -> Texture2D:
	# Repo-native, high-contrast open-book silhouette, independent of system emoji fonts.
	var image:=Image.new()
	image.load_svg_from_string('<svg xmlns="http://www.w3.org/2000/svg" width="28" height="26" viewBox="0 0 28 26"><path d="M2 4 Q8 2 14 5 Q20 2 26 4 L26 22 Q20 20 14 23 Q8 20 2 22 Z" fill="#e9d9a8" stroke="#243239" stroke-width="2"/><path d="M14 5 V23 M5 8 L11 9 M5 12 L11 13 M5 16 L11 17 M17 9 L23 8 M17 13 L23 12 M17 17 L23 16" fill="none" stroke="#4e4533" stroke-width="1.6" stroke-linecap="round"/></svg>')
	return ImageTexture.create_from_image(image)

func _recipe_filter_icon(only_available:bool) -> Texture2D:
	# Four recipe tiles; the crossed unavailable one is excluded by the filter.
	var image:=Image.new()
	var cross: String='<path d="M16 16 L24 24 M24 16 L16 24" stroke="#f5ecd7" stroke-width="3" stroke-linecap="round"/>' if only_available else ""
	var last_fill: String="#303b40" if only_available else "#e9d9a8"
	image.load_svg_from_string('<svg xmlns="http://www.w3.org/2000/svg" width="28" height="26" viewBox="0 0 28 26"><rect x="2" y="2" width="10" height="10" rx="2" fill="#e9d9a8" stroke="#243239"/><rect x="15" y="2" width="10" height="10" rx="2" fill="#e9d9a8" stroke="#243239"/><rect x="2" y="15" width="10" height="10" rx="2" fill="#e9d9a8" stroke="#243239"/><rect x="15" y="15" width="10" height="10" rx="2" fill="'+last_fill+'" stroke="#b4bfc4"/>'+cross+'</svg>')
	return ImageTexture.create_from_image(image)

func _set_recipe_filter(only_available:bool) -> void:
	recipe_only_available=only_available
	if not is_instance_valid(recipe_filter_button): return
	recipe_filter_button.set_pressed_no_signal(only_available)
	recipe_filter_button.icon=_recipe_filter_icon(only_available)
	recipe_filter_button.text="Possíveis" if only_available else "Todas"
	recipe_filter_button.tooltip_text="Mostrar todas as receitas" if only_available else "Mostrar só as receitas que posso fabricar"
	recipe_filter_button.accessibility_name=recipe_filter_button.tooltip_text
	_refresh_recipe_book_availability()
	if is_instance_valid(recipe_book_panel): recipe_book_panel.scroll_vertical=0

func _set_recipe_book(open: bool) -> void:
	_reset_craft_gesture()
	if not is_instance_valid(recipe_book_panel) or not is_instance_valid(recipe_book_button): return
	recipe_book_detail_index=0
	recipe_book_button.set_pressed_no_signal(open)
	recipe_book_panel.visible=open
	if is_instance_valid(recipe_filter_button): recipe_filter_button.disabled=not open
	recipe_crafting_row.show()
	_queue_inventory_fit()
	if open:
		recipe_book_panel.scroll_vertical=0
		_refresh_recipe_book_availability()
		if is_instance_valid(inventory_search): inventory_search.release_focus()

# Exact output quantity for both LAN-supported and solo-only catalog entries.
func _recipe_book_output(entry:Array)->int:
	var result:=LAN_SESSION.craft_preview(entry[1])
	return result.y if result.x==int(entry[0]) else 0

func _resolved_recipe_entry(entry:Array)->Array:
	var result:int=entry[0]
	if result in SPECIES.PLANKS or result in SPECIES.DOORS:return entry
	var stocks:Dictionary={}
	for kind:int in SPECIES.PLANKS+SPECIES.LEAVES:stocks[kind]=stock(kind)
	var pattern:=SPECIES.resolve_group(entry[1],SPECIES.PLANKS,stocks)
	pattern=SPECIES.resolve_group(pattern,SPECIES.LEAVES,stocks)
	return [result,pattern]

func _recipe_book_status(entry: Array) -> Dictionary:
	entry=_resolved_recipe_entry(entry)
	var kind:int=entry[0]
	var amount:=_recipe_book_output(entry)
	var needs:=recipe_ingredients(entry[1])
	var missing:=PackedStringArray()
	var ingredients:=PackedStringArray()
	for ingredient:int in needs:
		var required:=int(needs[ingredient])
		var owned:=stock(ingredient)
		var absent:=maxi(0,required-owned)
		ingredients.append("%s: %d necessário(s), %d no estoque%s" % [item_name(ingredient),required,owned," · faltam %d" % absent if absent>0 else " · OK"])
		if absent>0: missing.append("%d %s" % [absent,item_name(ingredient)])
	var capacity_ok:=not missing.is_empty() or inventory_recipe_fits(needs,kind,amount)
	var ready:=missing.is_empty() and capacity_ok
	var pending:bool=lan_mode and (not is_instance_valid(lan) or not lan.ready_for_play or lan.craft_pending)
	var reason: String=""
	if not missing.is_empty(): reason="Faltam: "+", ".join(missing)
	if not capacity_ok: reason+=(" · " if not reason.is_empty() else "")+"Sem espaço para o resultado."
	if pending: reason+=(" · " if not reason.is_empty() else "")+"Aguardando o anfitrião."
	ready=ready and not pending
	var heading: String="%s × %d — %s" % [item_name(kind),amount,"Disponível" if ready else "Indisponível"]
	var tooltip: String=heading+"
Ingredientes:
"+ "
".join(ingredients)
	if not reason.is_empty(): tooltip+="
"+reason
	tooltip+="
Clique: montar receita."
	if ready:
		if craft_at_bench: tooltip+=" Shift + esquerdo: fabricar máximo."
	return {"ready":ready,"tooltip":tooltip,"reason":reason}

func _queue_recipe_book_availability() -> void:
	# A stock sync can change dozens of kinds in one packet. Coalesce updates
	# without rebuilding controls, moving scroll, or altering reservations.
	if recipe_availability_queued or not is_instance_valid(recipe_book_panel) or not recipe_book_panel.visible: return
	recipe_availability_queued=true
	_refresh_recipe_book_availability.call_deferred()

func _refresh_recipe_book_availability(force: bool=false) -> void:
	recipe_availability_queued=false
	if not is_instance_valid(recipe_book_grid) or (not force and not recipe_book_panel.visible): return
	for i in range(mini(recipe_patterns.size(),recipe_book_grid.get_child_count())):
		var button:Button=recipe_book_grid.get_child(i)
		var info:=_recipe_book_status(recipe_patterns[i])
		var ready:=bool(info["ready"])
		var icon:Control=button.get_child(0)
		icon.material=null if ready else recipe_unavailable_material
		icon.modulate=Color.WHITE if ready else Color(.64,.64,.64,.95)
		var frame:Panel=button.get_node("AvailabilityFrame")
		frame.visible=ready
		button.visible=ready or not recipe_only_available
		button.set_meta("recipe_available",ready)
		button.tooltip_text=info["tooltip"]
		button.accessibility_name=button.tooltip_text
	if recipe_book_detail_index>0 and recipe_book_detail_index<=recipe_patterns.size() and is_instance_valid(recipe_feedback):
		recipe_feedback.text=_recipe_book_status(recipe_patterns[recipe_book_detail_index-1])["tooltip"]

func _refresh_recipe_book() -> void:
	if not is_instance_valid(recipe_book_grid): return
	if recipe_unavailable_material==null:
		var shader:=Shader.new()
		shader.code="shader_type canvas_item; void fragment() { float grey = dot(COLOR.rgb, vec3(0.299, 0.587, 0.114)); COLOR = vec4(vec3(grey * 0.78), COLOR.a); }"
		recipe_unavailable_material=ShaderMaterial.new()
		recipe_unavailable_material.shader=shader
	for child in recipe_book_grid.get_children():
		recipe_book_grid.remove_child(child)
		child.queue_free()
	for i in range(recipe_patterns.size()):
		var entry: Array=recipe_patterns[i]
		var kind: int=entry[0]
		var button:=Button.new()
		button.flat=true
		button.custom_minimum_size=Vector2(72,72)
		button.pressed.connect(_select_book_recipe.bind(i+1))
		recipe_book_grid.add_child(button)
		var icon: Control=HOTBAR.new()
		button.add_child(icon)
		icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		icon.mouse_filter=Control.MOUSE_FILTER_IGNORE
		icon.call("set_atlas",material.albedo_texture)
		icon.call("set_inventory_icon",kind,_recipe_book_output(entry))
		# Bright outer frame + icon contrast communicate readiness without
		# tiny check/cross labels obstructing the recipe image.
		var frame:=Panel.new()
		frame.name="AvailabilityFrame"
		frame.mouse_filter=Control.MOUSE_FILTER_IGNORE
		button.add_child(frame)
		frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var border:=StyleBoxFlat.new()
		border.bg_color=Color.TRANSPARENT
		border.border_color=Color("#f0e2b7")
		border.set_border_width_all(2)
		border.set_corner_radius_all(7)
		frame.add_theme_stylebox_override("panel",border)
	_refresh_recipe_book_availability(true)

# Handle the gesture before the ordinary Button press so releasing the
# mouse cannot also select/replace the recipe after a bulk transaction.
func _recipe_book_max_input(event: InputEvent) -> bool:
	if not event is InputEventMouseButton or event.button_index!=MOUSE_BUTTON_LEFT: return false
	if not event.pressed and recipe_book_shift_click:
		recipe_book_shift_click=false
		return true
	if not event.pressed or not event.shift_pressed or not inventory_open or not craft_at_bench or active_storage_kind!=AIR or not is_instance_valid(recipe_book_panel) or not recipe_book_panel.is_visible_in_tree(): return false
	for i in range(recipe_book_grid.get_child_count()):
		var button:Control=recipe_book_grid.get_child(i)
		if button.is_visible_in_tree() and button.get_global_rect().has_point(event.position) and recipe_book_panel.get_global_rect().has_point(event.position):
			recipe_book_shift_click=true
			_craft_book_max(i+1)
			return true
	return false

func _craft_book_max(index: int) -> void:
	if not inventory_open or not craft_at_bench or active_storage_kind!=AIR or index<=0 or index>recipe_patterns.size(): return
	if lan_mode and (not is_instance_valid(lan) or not lan.ready_for_play or lan.craft_pending): return
	var entry:Array=_resolved_recipe_entry(recipe_patterns[index-1])
	var status:=_recipe_book_status(entry)
	if not bool(status["ready"]):
		recipe_book_detail_index=index
		recipe_feedback.text=status["tooltip"]
		return
	recipe_book_detail_index=0
	# The normal selection already validates the exact catalog pattern against
	# the current mode and returns the previous cursor's unspent reservation.
	_pick_recipe(index)
	if craft_cells!=entry[1]: return
	var result:=craft_grid_result()
	if result.x!=int(entry[0]) or result.y<=0: return
	var needs:=recipe_ingredients(entry[1])
	var batches:=inventory_craft_limit(needs,result.x,result.y)
	if batches<=0:
		recipe_feedback.text="Sem espaço ou ingredientes para fabricar."
		return
	# Reservations are virtual, not removed stock. Clear the grid before the
	# direct operation so acknowledgement cannot consume an unrelated grid.
	var pattern:Array=craft_cells.duplicate()
	_craft_release_cursor()
	for i in range(craft_cells.size()): _craft_set_slot(i,AIR,0)
	if lan_mode:
		lan.request_book_craft(pattern,active_bench_cell)
		if lan.craft_pending:
			refresh_craft_grid()
			recipe_feedback.text="Aguardando o anfitrião…"
		return
	# No repeated per-lot HUD updates: debit the exact recipe once, grant the
	# entire result. Individual durable items retain existing wear.
	var debit_plan:=_plan_craft_hotbar(needs,batches)
	if debit_plan.is_empty():return
	_apply_hotbar_layout(debit_plan)
	for kind: int in needs: change_stock(kind,-int(needs[kind])*batches)
	var amount:=result.y*batches
	if durable_item(result.x):
		var instances:=equipment_items(result.x)
		for i in range(amount): instances.append(tool_max(result.x))
	else: change_stock(result.x,amount)
	hit_text="Fabricou %s × %d!" % [item_name(result.x),amount]
	refresh_inventory()
	recipe_feedback.text=hit_text
	hud_update()

func _clear_recipe_preview() -> void:
	recipe_preview_index=0
	recipe_preview_pattern.clear()

func _recipe_preview_active() -> bool:
	return recipe_preview_index>0 and recipe_preview_pattern.size()==craft_cells.size()

func _select_book_recipe(index: int) -> void:
	if index<=0 or index>recipe_patterns.size() or not inventory_open: return
	if lan_mode and (not is_instance_valid(lan) or not lan.ready_for_play or lan.craft_pending): return
	var entry:Array=_resolved_recipe_entry(recipe_patterns[index-1])
	if entry[1].size()!=craft_cells.size(): return
	var status:=_recipe_book_status(entry)
	# The book is a separate column: leave it open while showing the
	# selected recipe in the adjacent real crafting grid.
	_reset_craft_gesture()
	recipe_book_detail_index=0
	if bool(status["ready"]):
		_pick_recipe(index)
		return
	# Only existing ingredients are reserved. Grey ghost ingredients are UI
	# hints and never enter craft_cells, amounts, inventory or network RPC.
	_clear_recipe_preview()
	craft_hotbar_reserved.clear();craft_bag_reserved.clear()
	_craft_release_cursor()
	var remaining: Dictionary={}
	for kind: int in recipe_ingredients(entry[1]): remaining[kind]=stock(kind)
	for i in range(craft_cells.size()):
		var kind:=int(entry[1][i])
		var have:=kind!=AIR and int(remaining.get(kind,0))>0
		_craft_set_slot(i,kind if have else AIR,1 if have else 0)
		if have: remaining[kind]=int(remaining[kind])-1
	recipe_preview_index=index
	recipe_preview_pattern.assign(entry[1])
	refresh_craft_grid()

func build_craft_grid(bench: bool) -> void:
	craft_hotbar_reserved.clear();craft_bag_reserved.clear()
	_clear_recipe_preview()
	_set_recipe_book(false)
	_reset_craft_gesture()
	craft_at_bench=bench
	craft_heading.text="Bancada · fabricação 3×3" if bench else "Fabricação 2×2"
	for child in craft_grid.get_children():
		craft_grid.remove_child(child)
		child.queue_free()
	craft_icons.clear()
	craft_cells.clear()
	craft_cells.resize(9 if bench else 4)
	craft_cells.fill(0)
	craft_amounts.resize(craft_cells.size())
	craft_amounts.fill(0)
	craft_amount_kinds.resize(craft_cells.size())
	craft_amount_kinds.fill(0)
	craft_grid.columns=3 if bench else 2
	for i in range(craft_cells.size()):
		var slot:=Button.new()
		slot.flat=true
		slot.custom_minimum_size=Vector2(70,70)
		slot.tooltip_text="Até 64 por casa · esquerdo: pegar/colocar tudo · direito: metade/colocar 1"
		slot.pressed.connect(_clear_craft_slot.bind(i))
		slot.set_drag_forwarding(Callable(),_craft_accept.bind(i),_craft_drop.bind(i))
		craft_grid.add_child(slot)
		var icon: Control=HOTBAR.new()
		slot.add_child(icon)
		icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		icon.mouse_filter=Control.MOUSE_FILTER_IGNORE
		icon.call("set_atlas",material.albedo_texture)
		craft_icons.append(icon)
		var frame:=Panel.new()
		frame.name="PreviewAvailableFrame"
		frame.mouse_filter=Control.MOUSE_FILTER_IGNORE
		slot.add_child(frame)
		frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var border:=StyleBoxFlat.new()
		border.bg_color=Color.TRANSPARENT
		border.border_color=Color("#f0e2b7")
		border.set_border_width_all(2)
		border.set_corner_radius_all(7)
		frame.add_theme_stylebox_override("panel",border)
		frame.hide()
	refresh_recipe_picker()
	refresh_craft_grid()

# Keep kind IDs separate from counts so the existing recipe matcher, saves
# and direct recipe tests preserve their exact shape representation.
func _craft_normalize_amounts() -> void:
	if craft_amounts.size()!=craft_cells.size(): craft_amounts.resize(craft_cells.size())
	if craft_amount_kinds.size()!=craft_cells.size(): craft_amount_kinds.resize(craft_cells.size())
	for i in range(craft_cells.size()):
		if craft_cells[i]==AIR:
			craft_amounts[i]=0
		elif craft_amount_kinds[i]!=craft_cells[i] or craft_amounts[i]<=0:
			craft_amounts[i]=1
		else: craft_amounts[i]=clampi(craft_amounts[i],1,CRAFT_STACK_LIMIT)
		craft_amount_kinds[i]=craft_cells[i]

func _craft_set_slot(slot: int,kind: int,amount: int) -> void:
	# An intentional incompatible manual edit returns the grid to ordinary
	# crafting. Filling a hinted slot with its expected ingredient retains it.
	if _recipe_preview_active() and amount>0 and kind!=recipe_preview_pattern[slot]:
		_clear_recipe_preview()
	craft_cells[slot]=kind if amount>0 else AIR
	craft_amounts[slot]=clampi(amount,0,CRAFT_STACK_LIMIT)
	craft_amount_kinds[slot]=craft_cells[slot]

func _craft_reserved(kind: int) -> int:
	_craft_normalize_amounts()
	var total:=craft_cursor_count if craft_cursor_kind==kind else 0
	for i in range(craft_cells.size()):
		if craft_cells[i]==kind: total+=craft_amounts[i]
	return total

func _craft_available(kind: int) -> int:
	return maxi(0,stock(kind)-_craft_reserved(kind))

func _prune_craft_hotbar()->void:
	var remaining:Dictionary={}
	for slot:int in craft_hotbar_reserved.keys():
		var row:Array=craft_hotbar_reserved[slot]
		var kind:=int(row[0])
		var number:=int(row[1])
		if slot<1 or slot>6 or slot_items[slot-1]!=kind:
			craft_hotbar_reserved.erase(slot)
			continue
		var left:=int(remaining.get(kind,_craft_reserved(kind)))
		number=mini(number,mini(left,slot_amounts[slot-1]))
		if number<=0:craft_hotbar_reserved.erase(slot)
		else:
			craft_hotbar_reserved[slot]=[kind,number]
			remaining[kind]=left-number

func _craft_hotbar_sum(kind:int)->int:
	var count:=0
	for row:Array in craft_hotbar_reserved.values():
		if int(row[0])==kind:count+=int(row[1])
	return count

func _craft_backpack_available(kind:int)->int:
	return maxi(0,backpack_stock(kind)-maxi(0,_craft_reserved(kind)-_craft_hotbar_sum(kind)))

func _craft_hotbar_free(slot:int)->int:
	if slot<1 or slot>6:return 0
	return maxi(0,slot_amounts[slot-1]-int(craft_hotbar_reserved.get(slot,[0,0])[1]))

func _craft_explicit_debits(needs:Dictionary,batches:int)->Array:
	_prune_craft_hotbar()
	var rows:Array=[]
	var used:Dictionary={}
	for slot:int in craft_hotbar_reserved:
		var row:Array=craft_hotbar_reserved[slot]
		var kind:=int(row[0])
		var count:=mini(int(row[1]),maxi(0,int(needs.get(kind,0))*batches-int(used.get(kind,0))))
		if count>0:
			rows.append([slot,kind,count])
			used[kind]=int(used.get(kind,0))+count
	return rows

func _craft_bag_explicit(needs:Dictionary,batches:int,hotbar_debits:Array)->Array:
	var used:Dictionary={}
	for row:Array in hotbar_debits:used[int(row[1])]=int(used.get(int(row[1]),0))+int(row[2])
	var out:Array=[]
	for index:int in craft_bag_reserved.keys():
		var old:Array=craft_bag_reserved[index]
		var kind:=int(old[0])
		if index>=backpack_slots.size() or int(backpack_slots[index][0])!=kind:continue
		var take:=mini(mini(int(old[1]),int(backpack_slots[index][1])),maxi(0,int(needs.get(kind,0))*batches-int(used.get(kind,0))))
		if take>0:
			out.append([index,kind,take]);used[kind]=int(used.get(kind,0))+take
	return out

func _plan_craft_hotbar(needs:Dictionary,batches:int,explicit:Array=[])->Dictionary:
	var totals:Dictionary={}
	for kind:int in needs:totals[kind]=int(needs[kind])*batches
	return LAN_SESSION.STORE.hotbar_debit_plan(inventory_snapshot(),slot_items,slot_amounts,totals,explicit)

func _craft_accept(_pos: Vector2,data: Variant,slot: int) -> bool:
	if not inventory_open or active_storage_kind!=AIR or not data is Dictionary or not data.has("inventory_item") or slot<0 or slot>=craft_cells.size(): return false
	if lan_mode and (not is_instance_valid(lan) or bool(lan.get("craft_pending"))): return false
	_craft_normalize_amounts()
	var kind:=int(data["inventory_item"])
	if kind not in CRAFT_INGREDIENTS: return false
	var origin:=int(data.get("hotbar_slot",0))
	var available:=_craft_backpack_available(kind)
	if origin>0:
		if origin>6 or slot_items[origin-1]!=kind:return false
		available=mini(_craft_available(kind),_craft_hotbar_free(origin))
	elif int(data.get("bag_source",-1))>=0:
		var src:=int(data["bag_source"])
		if src>=backpack_slots.size() or int(backpack_slots[src][0])!=kind:return false
		available=mini(available,maxi(0,int(backpack_slots[src][1])-int(craft_bag_reserved.get(src,[kind,0])[1])))
	return available>0 and (craft_cells[slot]!=kind or craft_amounts[slot]<CRAFT_STACK_LIMIT)

func _craft_drop(pos: Vector2,data: Variant,slot: int) -> void:
	if not _craft_accept(pos,data,slot): return
	var kind:=int(data["inventory_item"])
	var previous:=craft_amounts[slot] if craft_cells[slot]==kind else 0
	var origin:=int(data.get("hotbar_slot",0))
	var available:=mini(_craft_available(kind),_craft_hotbar_free(origin)) if origin>0 else _craft_backpack_available(kind)
	var bag_src:=int(data.get("bag_source",-1))
	if origin==0 and bag_src>=0:available=mini(available,maxi(0,int(backpack_slots[bag_src][1])-int(craft_bag_reserved.get(bag_src,[kind,0])[1])))
	var amount:=mini(mini(clampi(int(data.get("inventory_amount",1)),1,CRAFT_STACK_LIMIT),available),CRAFT_STACK_LIMIT-previous)
	if amount>0:
		_craft_set_slot(slot,kind,previous+amount)
		if origin>0:craft_hotbar_reserved[origin]=[kind,int(craft_hotbar_reserved.get(origin,[kind,0])[1])+amount]
		elif bag_src>=0:craft_bag_reserved[bag_src]=[kind,int(craft_bag_reserved.get(bag_src,[kind,0])[1])+amount]
	refresh_craft_grid()

func _craft_update_cursor(pos: Vector2=Vector2.INF) -> void:
	if not is_instance_valid(craft_cursor_icon): return
	craft_cursor_icon.visible=craft_cursor_kind!=AIR and craft_cursor_count>0 and inventory_open
	if not craft_cursor_icon.visible: return
	craft_cursor_icon.call("set_inventory_icon",craft_cursor_kind,craft_cursor_count)
	var at: Vector2=(pos if pos.is_finite() else get_viewport().get_mouse_position())+Vector2(12,12)
	var limit: Vector2=get_viewport().get_visible_rect().size-craft_cursor_icon.size
	craft_cursor_icon.global_position=Vector2(clampf(at.x,0,maxf(0,limit.x)),clampf(at.y,0,maxf(0,limit.y)))

func _craft_release_cursor() -> void:
	craft_cursor_kind=AIR
	craft_cursor_count=0
	_craft_update_cursor()

func _craft_restore_brush() -> void:
	if not craft_brush_dragged: return
	for slot: int in craft_brush_order:
		if slot>=0 and slot<craft_cells.size(): _craft_set_slot(slot,craft_brush_kind,int(craft_brush_seen.get(slot,0)))
	craft_cursor_kind=craft_brush_kind if craft_brush_original>0 else AIR
	craft_cursor_count=craft_brush_original

func _craft_finish_brush() -> void:
	craft_brush_kind=AIR
	craft_brush_seen.clear()
	craft_brush_order.clear()
	craft_brush_original=0
	craft_brush_dragged=false
	craft_brush_return_source=false
	craft_right_handled=false

func _reset_craft_gesture() -> void:
	var changed:=craft_brush_dragged or craft_cursor_kind!=AIR
	_craft_restore_brush()
	_craft_finish_brush()
	craft_shift_click=false
	craft_left_handled=false
	craft_left_origin=-1
	craft_hotbar_shortcut=false
	_craft_release_cursor()
	if changed and is_instance_valid(craft_result_icon) and craft_icons.size()==craft_cells.size(): refresh_craft_grid()

func _craft_gesture_available() -> bool:
	return inventory_open and is_instance_valid(inventory_panel) and inventory_panel.is_visible_in_tree() and active_storage_kind==AIR and (not lan_mode or (is_instance_valid(lan) and not bool(lan.get("craft_pending"))))

func _craft_slot_at_screen(pos: Vector2) -> int:
	if not is_instance_valid(craft_grid): return -1
	for i in range(craft_cells.size()):
		var slot: Control=craft_grid.get_child(i)
		if slot.is_visible_in_tree() and slot.get_global_rect().has_point(pos): return i
	return -1

func _craft_inventory_at_screen(pos: Vector2) -> int:
	if not is_instance_valid(inventory_items): return AIR
	var scroll: Control=inventory_items.get_parent()
	if not scroll.is_visible_in_tree() or not scroll.get_global_rect().has_point(pos): return AIR
	for button: Control in inventory_items.get_children():
		if button.is_visible_in_tree() and button.get_global_rect().has_point(pos):
			return int(button.get_child(0).get("inventory_id"))
	return AIR

func _craft_inventory_amount_at_screen(pos:Vector2)->int:
	for child:Control in inventory_items.get_children():
		if child.is_visible_in_tree() and child.get_global_rect().has_point(pos):
			return int(child.get_child(0).get("inventory_amount"))
	return 0

func _craft_pick_inventory(kind: int,half: bool,limit:int=CRAFT_STACK_LIMIT) -> bool:
	_craft_release_cursor()
	var available:=mini(mini(limit,LAN_SESSION.STORE.inventory_stack_size(kind)),_craft_backpack_available(kind))
	if available<=0:
		refresh_craft_grid()
		return false
	craft_cursor_kind=kind
	craft_cursor_count=ceili(float(available)*.5) if half else available
	refresh_craft_grid()
	return true

func _craft_pick_slot(slot: int,half: bool) -> bool:
	_craft_normalize_amounts()
	if slot<0 or slot>=craft_cells.size() or craft_cursor_kind!=AIR or craft_cells[slot]==AIR: return false
	var kind:=craft_cells[slot]
	var amount:=craft_amounts[slot]
	var take:=ceili(float(amount)*.5) if half else amount
	craft_cursor_kind=kind
	craft_cursor_count=take
	_craft_set_slot(slot,kind,amount-take)
	refresh_craft_grid()
	return true

func _craft_deposit_cursor(slot: int,one: bool) -> bool:
	_craft_normalize_amounts()
	if slot<0 or slot>=craft_cells.size() or craft_cursor_kind not in CRAFT_INGREDIENTS or craft_cursor_count<=0: return false
	var previous:=craft_cells[slot]
	if previous!=AIR and previous!=craft_cursor_kind:
		# Left-click swaps the held stack with the slot. Right-click never
		# merges incompatible ingredients.
		if one: return false
		var saved_count:=craft_amounts[slot]
		_craft_set_slot(slot,craft_cursor_kind,craft_cursor_count)
		craft_cursor_kind=previous
		craft_cursor_count=saved_count
		refresh_craft_grid()
		return true
	var room:=CRAFT_STACK_LIMIT-craft_amounts[slot]
	var moved:=mini(mini(1 if one else craft_cursor_count,craft_cursor_count),room)
	if moved<=0: return false
	_craft_set_slot(slot,craft_cursor_kind,craft_amounts[slot]+moved)
	craft_cursor_count-=moved
	if craft_cursor_count<=0: _craft_release_cursor()
	refresh_craft_grid()
	return true

func _craft_brush_slot(kind: int,slot: int) -> bool:
	# Shift-fill remains one reservation per empty cell, bounded by stock.
	if slot<0 or slot>=craft_cells.size() or craft_cells[slot]!=AIR or _craft_available(kind)<=0: return false
	_craft_set_slot(slot,kind,1)
	return true

func _craft_brush_visit(slot: int) -> bool:
	if craft_brush_kind not in CRAFT_INGREDIENTS or slot<0 or slot>=craft_cells.size() or craft_brush_seen.has(slot): return false
	_craft_normalize_amounts()
	if craft_cells[slot]!=AIR and craft_cells[slot]!=craft_brush_kind: return false
	if craft_amounts[slot]>=CRAFT_STACK_LIMIT: return false
	craft_brush_seen[slot]=craft_amounts[slot]
	craft_brush_order.append(slot)
	return true

# Equal split is a reversible preview of the originally held stack, not a
# new inventory transfer each time the mouse passes a cell. Remainder is
# assigned in visit order; a saturated stack's share is redistributed.
func _craft_brush_preview() -> void:
	for slot: int in craft_brush_order: _craft_set_slot(slot,craft_brush_kind,int(craft_brush_seen[slot]))
	var left:=craft_brush_original
	while left>0:
		var eligible: Array[int]=[]
		for slot: int in craft_brush_order:
			if craft_amounts[slot]<CRAFT_STACK_LIMIT: eligible.append(slot)
		if eligible.is_empty(): break
		var equal:=floori(float(left)/float(eligible.size()))
		var remainder:=left%eligible.size()
		var moved:=0
		for i in range(eligible.size()):
			var slot:=eligible[i]
			var add:=mini(CRAFT_STACK_LIMIT-craft_amounts[slot],equal+(1 if i<remainder else 0))
			if add>0:
				_craft_set_slot(slot,craft_brush_kind,craft_amounts[slot]+add)
				moved+=add
		if moved<=0: break
		left-=moved
	craft_cursor_count=left
	craft_cursor_kind=craft_brush_kind if left>0 else AIR
	refresh_craft_grid()

func _craft_brush_at(pos: Vector2) -> void:
	if craft_brush_kind==AIR: return
	var visited:=_craft_brush_visit(_craft_slot_at_screen(pos))
	var started:=not craft_brush_dragged and pos.distance_to(craft_brush_start)>3.0
	if started: craft_brush_dragged=true
	if craft_brush_dragged and (visited or started): _craft_brush_preview()

func _craft_gesture_input(event: InputEvent) -> bool:
	if not _craft_gesture_available():
		# Do not release a held cursor merely because a pending LAN recipe
		# is waiting for acknowledgement; its reservation remains unchanged.
		if not inventory_open or active_storage_kind!=AIR: _reset_craft_gesture()
		elif event is InputEventMouseButton and not event.pressed:
			if event.button_index==MOUSE_BUTTON_LEFT and (craft_shift_click or craft_left_handled):
				craft_shift_click=false
				craft_left_handled=false
				craft_left_origin=-1
				return true
			if event.button_index==MOUSE_BUTTON_RIGHT and craft_right_handled:
				_craft_restore_brush()
				_craft_finish_brush()
				return true
		return false
	if event is InputEventMouseMotion:
		_craft_update_cursor(event.position)
		if craft_right_handled:
			if event.button_mask&MOUSE_BUTTON_MASK_RIGHT:
				_craft_brush_at(event.position)
				return true
			_craft_restore_brush()
			_craft_finish_brush()
			refresh_craft_grid()
		if craft_shift_click or craft_left_handled: return (event.button_mask&MOUSE_BUTTON_MASK_LEFT)!=0
		return false
	if not event is InputEventMouseButton: return false
	var slot:=_craft_slot_at_screen(event.position)
	var source:=_craft_inventory_at_screen(event.position)
	if event.button_index==MOUSE_BUTTON_RIGHT:
		if not event.pressed:
			if not craft_right_handled: return false
			if craft_brush_dragged or event.position.distance_to(craft_brush_start)>3.0: _craft_brush_at(event.position)
			# A plain click deposits one, a drag commits the equal preview.
			if not craft_brush_dragged:
				if not craft_brush_order.is_empty(): _craft_deposit_cursor(craft_brush_order[0],true)
				elif craft_brush_return_source:
					craft_cursor_count-=1
					if craft_cursor_count<=0: _craft_release_cursor()
			_craft_finish_brush()
			refresh_craft_grid()
			return true
		if slot<0 and source<=0: return false
		_craft_finish_brush()
		craft_right_handled=true
		craft_brush_start=event.position
		if is_instance_valid(inventory_search): inventory_search.release_focus()
		var deposit_click:=slot>=0 and craft_cursor_kind!=AIR
		if slot>=0:
			if not deposit_click: _craft_pick_slot(slot,true)
		elif craft_cursor_kind==source:
			# A click returns one on release; dragging from here preserves
			# the entire originally held amount for the equal brush.
			craft_brush_return_source=true
		else: _craft_pick_inventory(source,true,_craft_inventory_amount_at_screen(event.position))
		craft_brush_kind=craft_cursor_kind
		craft_brush_original=craft_cursor_count
		if deposit_click: _craft_brush_visit(slot)
		# Do not seed the brush with the cell from which the half was picked.
		return true
	if event.button_index!=MOUSE_BUTTON_LEFT: return false
	if not event.pressed:
		if craft_shift_click:
			craft_shift_click=false
			return true
		if craft_left_handled:
			if craft_left_origin>=0 and slot>=0 and slot!=craft_left_origin: _craft_deposit_cursor(slot,false)
			craft_left_handled=false
			craft_left_origin=-1
			return true
		return false
	if craft_right_handled: return true
	if event.shift_pressed and is_instance_valid(craft_result_button) and craft_result_button.get_global_rect().has_point(event.position):
		craft_shift_click=true
		take_craft_result(true)
		return true
	if event.shift_pressed and (source in CRAFT_INGREDIENTS or slot>=0):
		var kind:=source if source in CRAFT_INGREDIENTS else craft_cells[slot]
		if kind not in CRAFT_INGREDIENTS: return false
		craft_shift_click=true
		_craft_release_cursor()
		for i in range(craft_cells.size()): _craft_brush_slot(kind,i)
		refresh_craft_grid()
		return true
	if slot>=0:
		craft_left_handled=true
		if craft_cursor_kind==AIR:
			if _craft_pick_slot(slot,false): craft_left_origin=slot
		else: _craft_deposit_cursor(slot,false)
		return true
	if source>0 and craft_cursor_kind!=AIR:
		craft_left_handled=true
		if source==craft_cursor_kind: _craft_release_cursor()
		else: _craft_pick_inventory(source,false,_craft_inventory_amount_at_screen(event.position))
		refresh_craft_grid()
		return true
	if craft_cursor_kind!=AIR and is_instance_valid(hotbar) and hotbar.get_global_rect().has_point(event.position):
		var target:=hotbar_slot_at(event.position-hotbar.get_global_rect().position)
		if target>0:
			craft_left_handled=true
			if _move_hotbar(0,target,craft_cursor_kind,mini(craft_cursor_count,LAN_SESSION.STORE.inventory_stack_size(craft_cursor_kind))):
				inventory_slot.select(target-1)
				_craft_release_cursor()
				refresh_inventory()
			return true
	return false

func _clear_craft_slot(slot: int) -> void:
	if slot<0 or slot>=craft_cells.size() or not _craft_gesture_available(): return
	_craft_normalize_amounts()
	_craft_set_slot(slot,AIR,0)
	refresh_craft_grid()

func gear_pattern(kind:int)->Array:
	if kind in WOLF_ARMOR_ITEMS:return WOLF.PATTERNS[kind].duplicate()
	if kind in EQUIP.IRON:return EQUIP.IRON_PATTERNS[kind].duplicate()
	return LAN_SESSION.STORE.RANGED_PATTERNS.get(kind,[]).duplicate()

func gear_grid_result() -> Vector2i:
	if not craft_at_bench or craft_cells.size()!=9: return Vector2i.ZERO
	for kind: int in GEAR_ITEMS+[ITEM_ARROW]:
		var pattern:=gear_pattern(kind)
		var same:=true
		for i in range(9):
			if craft_cells[i]!=pattern[i]: same=false
		if same: return Vector2i(kind,4 if kind==ITEM_ARROW else 1)
	return Vector2i.ZERO

func craft_grid_result() -> Vector2i:
	_craft_normalize_amounts()
	# A partial preview can coincidentally match a different valid recipe
	# (e.g. two sticks among a missing pickaxe). Never grant that output.
	if _recipe_preview_active() and craft_cells!=recipe_preview_pattern: return Vector2i.ZERO
	var reserved: Dictionary={}
	for i in range(craft_cells.size()):
		if craft_cells[i]!=AIR: reserved[craft_cells[i]]=int(reserved.get(craft_cells[i],0))+craft_amounts[i]
	if craft_cursor_kind!=AIR: reserved[craft_cursor_kind]=int(reserved.get(craft_cursor_kind,0))+craft_cursor_count
	for kind: int in reserved:
		if int(reserved[kind])>stock(kind): return Vector2i.ZERO
	if craft_cells.size()!=(9 if craft_at_bench else 4):return Vector2i.ZERO
	if lan_mode and (not is_instance_valid(lan) or bool(lan.get("craft_pending"))):return Vector2i.ZERO
	# One canonical validator, identical in solo, quick-book and LAN authority.
	return LAN_SESSION.craft_preview(craft_cells)

# This is a UI cookbook, not a second crafting engine. The existing
# craft_grid_result / LAN authoritative preview validate every suggestion.
func quick_recipe_catalog(bench: bool) -> Array:
	if not bench:
		var basic: Array=[
			[PLANKS,[WOOD,0,0,0]],
			[ITEM_STICK,[PLANKS,0,PLANKS,0]],
			[WORKBENCH,[PLANKS,PLANKS,PLANKS,PLANKS]],
			[SAND,[STONE,0,0,0]],
			[TORCH,[ITEM_CHARCOAL,0,ITEM_STICK,0]],
			[TORCH,[COAL_ORE,0,ITEM_STICK,0]],
			[ITEM_VEGETABLE_STEW,[ITEM_CARROT,ITEM_POTATO,ITEM_WOOD_BOWL,0]]
		]
		basic.append([ITEM_BUCKET,[PLANKS,PLANKS,PLANKS,0]])
		for raw:int in SPECIES.EXTRA_WOODS:basic.append([SPECIES.PLANKS[SPECIES.species_of(raw)],[raw,0,0,0]])
		return basic
	var options: Array=[
		[ITEM_WOOD_HOE,[PLANKS,PLANKS,0,0,ITEM_STICK,0,0,ITEM_STICK,0]],
		[PLANKS,[WOOD,0,0,0,0,0,0,0,0]],
		[ITEM_STICK,[PLANKS,0,0,PLANKS,0,0,0,0,0]],
		[WORKBENCH,[PLANKS,PLANKS,0,PLANKS,PLANKS,0,0,0,0]],
		[SAND,[STONE,0,0,0,0,0,0,0,0]],
		[TORCH,[ITEM_CHARCOAL,0,0,ITEM_STICK,0,0,0,0,0]],
		[TORCH,[COAL_ORE,0,0,ITEM_STICK,0,0,0,0,0]],
		[DOOR,[PLANKS,PLANKS,0,PLANKS,PLANKS,0,PLANKS,PLANKS,0]],
		[WINDOW_DOOR,TORCH_RULES.WINDOW_DOOR_PATTERNS[0]],
		[RABBIT_RUG,TORCH_RULES.RUG_PATTERN],
		[WOOD_FENCE,[PLANKS,ITEM_STICK,PLANKS,PLANKS,ITEM_STICK,PLANKS,0,0,0]],
		[WOOD_GATE,[ITEM_STICK,PLANKS,ITEM_STICK,ITEM_STICK,PLANKS,ITEM_STICK,0,0,0]],
		[CHEST,[PLANKS,PLANKS,PLANKS,PLANKS,0,PLANKS,PLANKS,PLANKS,PLANKS]],
		[FURNACE,[STONE,STONE,STONE,STONE,0,STONE,STONE,STONE,STONE]],
		[WOOD_SLAB,[PLANKS,PLANKS,PLANKS,0,0,0,0,0,0]],
		[WOOD_ROOF,[PLANKS,0,0,0,PLANKS,0,0,0,PLANKS]],
		[WOOD_SIGN,[PLANKS,PLANKS,PLANKS,PLANKS,PLANKS,PLANKS,0,ITEM_STICK,0]],
		[ITEM_BREAD,[ITEM_WHEAT,ITEM_WHEAT,ITEM_WHEAT,0,0,0,0,0,0]],
		[ITEM_WOOD_BOWL,[0,PLANKS,0,0,PLANKS,0,0,PLANKS,0]],
		[ITEM_VEGETABLE_STEW,[ITEM_CARROT,ITEM_POTATO,0,ITEM_WOOD_BOWL,0,0,0,0,0]]
	]
	options.append_array([
		[ITEM_BUCKET,[PLANKS,0,PLANKS,0,PLANKS,0,0,0,0]],
		[ITEM_IRON_BUCKET,[ITEM_IRON_INGOT,0,ITEM_IRON_INGOT,0,ITEM_IRON_INGOT,0,0,0,0]],
		[HAY_BLOCK,[ITEM_WHEAT,ITEM_WHEAT,ITEM_WHEAT,ITEM_WHEAT,ITEM_WHEAT,ITEM_WHEAT,ITEM_WHEAT,ITEM_WHEAT,ITEM_WHEAT]],
		[BED,[HAY_BLOCK,HAY_BLOCK,HAY_BLOCK,PLANKS,PLANKS,PLANKS,0,0,0]],
		[BED_LEATHER,[ITEM_RABBIT_HIDE,ITEM_RABBIT_HIDE,ITEM_RABBIT_HIDE,PLANKS,PLANKS,PLANKS,0,0,0]],
		[WOOD_LADDER,[ITEM_STICK,0,ITEM_STICK,ITEM_STICK,ITEM_STICK,ITEM_STICK,ITEM_STICK,0,ITEM_STICK]],
		[WOOD_STAIRS,[PLANKS,0,0,PLANKS,PLANKS,0,PLANKS,PLANKS,PLANKS]]
	])
	for raw:int in SPECIES.EXTRA_WOODS:
		var plank:int=SPECIES.PLANKS[SPECIES.species_of(raw)]
		options.append([plank,[raw,0,0,0,0,0,0,0,0]])
		options.append([SPECIES.door_for_species(SPECIES.species_of(raw)),[plank,plank,0,plank,plank,0,plank,plank,0]])
	options.append([ITEM_IRON_PICK,[ITEM_IRON_INGOT,ITEM_IRON_INGOT,ITEM_IRON_INGOT,0,ITEM_STICK,0,0,ITEM_STICK,0]])
	for material_kind: int in [PLANKS,STONE]:
		var stone:=material_kind==STONE
		options.append_array([
			[ITEM_STONE_PICK if stone else ITEM_WOOD_PICK,[material_kind,material_kind,material_kind,0,ITEM_STICK,0,0,ITEM_STICK,0]],
			[ITEM_STONE_AXE if stone else ITEM_WOOD_AXE,[material_kind,material_kind,0,material_kind,ITEM_STICK,0,0,ITEM_STICK,0]],
			[ITEM_STONE_SHOVEL if stone else ITEM_WOOD_SHOVEL,[0,material_kind,0,0,ITEM_STICK,0,0,ITEM_STICK,0]],
			[ITEM_STONE_SWORD if stone else ITEM_WOOD_SWORD,[0,material_kind,0,0,material_kind,0,0,ITEM_STICK,0]]
		])
	for kind: int in GEAR_ITEMS+[ITEM_ARROW]:
		options.append([kind,gear_pattern(kind)])
	return options

func recipe_ingredients(pattern: Array) -> Dictionary:
	var needs: Dictionary={}
	for kind: int in pattern:
		if kind!=0: needs[kind]=int(needs.get(kind,0))+1
	return needs

func refresh_recipe_picker() -> void:
	if not is_instance_valid(recipe_picker): return
	recipe_picker.clear()
	recipe_patterns.clear()
	recipe_picker.add_item("Receitas rápidas…")
	for entry: Array in quick_recipe_catalog(craft_at_bench):
		var kind: int=entry[0]
		var pattern: Array=entry[1]
		if LAN_SESSION.craft_preview(pattern).x!=kind: continue
		recipe_patterns.append(entry)
		var terms:=PackedStringArray()
		var needs:=recipe_ingredients(pattern)
		for ingredient: int in needs.keys():
			terms.append("%d %s" % [int(needs[ingredient]),item_name(ingredient)])
		var description: String=", ".join(terms)
		recipe_picker.add_item(item_name(kind)+" · "+description)
		recipe_picker.set_item_tooltip(recipe_picker.item_count-1,description)
	recipe_picker.select(0)
	_refresh_recipe_book()

func _pick_recipe(index: int) -> void:
	if index<=0 or index>recipe_patterns.size(): return
	var entry: Array=_resolved_recipe_entry(recipe_patterns[index-1])
	recipe_picker.select(0)
	if not inventory_open or entry[1].size()!=craft_cells.size(): return
	if lan_mode and (not is_instance_valid(lan) or bool(lan.get("craft_pending"))): return
	var missing:=PackedStringArray()
	var needs:=recipe_ingredients(entry[1])
	for kind: int in needs.keys():
		var count:=int(needs[kind])-stock(kind)
		if count>0: missing.append("%d %s" % [count,item_name(kind)])
	if not missing.is_empty():
		recipe_feedback.text="Faltam: "+", ".join(missing)
		return
	_craft_normalize_amounts()
	var old:=craft_cells.duplicate()
	var old_amounts:=craft_amounts.duplicate()
	_clear_recipe_preview()
	craft_hotbar_reserved.clear();craft_bag_reserved.clear()
	_craft_release_cursor()
	for i in range(craft_cells.size()): _craft_set_slot(i,int(entry[1][i]),1 if int(entry[1][i])!=AIR else 0)
	if craft_grid_result().x!=int(entry[0]):
		craft_cells.assign(old)
		craft_amounts.assign(old_amounts)
		craft_amount_kinds.assign(old)
		refresh_craft_grid()
		recipe_feedback.text="Receita indisponível neste modo."
		return
	refresh_craft_grid()

func _craft_batches(result: Vector2i) -> int:
	if result.x==AIR or result.y<=0: return 0
	_craft_normalize_amounts()
	var batches:=CRAFT_STACK_LIMIT
	for i in range(craft_cells.size()):
		if craft_cells[i]!=AIR: batches=mini(batches,craft_amounts[i])
	return inventory_craft_limit(recipe_ingredients(craft_cells),result.x,result.y,batches)

func _craft_consume_reservations(batches: int) -> void:
	_craft_normalize_amounts()
	for i in range(craft_cells.size()):
		if craft_cells[i]!=AIR: _craft_set_slot(i,craft_cells[i],maxi(0,craft_amounts[i]-batches))

func refresh_craft_grid() -> void:
	_craft_normalize_amounts()
	_prune_craft_hotbar()
	_refresh_recipe_book_availability()
	var preview:=_recipe_preview_active()
	for i in range(craft_icons.size()):
		var icon:Control=craft_icons[i]
		var hint_kind:=recipe_preview_pattern[i] if preview else AIR
		var ghost:=hint_kind!=AIR and craft_cells[i]==AIR
		var slot:Button=craft_grid.get_child(i)
		icon.call("set_inventory_icon",hint_kind if ghost else craft_cells[i],1 if ghost else craft_amounts[i])
		icon.material=recipe_unavailable_material if ghost else null
		icon.modulate=Color(.66,.66,.66,.66) if ghost else Color.WHITE
		icon.set_meta("recipe_ghost",ghost)
		slot.get_node("PreviewAvailableFrame").visible=preview and hint_kind!=AIR and not ghost
		slot.tooltip_text="Falta: "+item_name(hint_kind)+" · espaço sugerido (sem item reservado)" if ghost else "Até 64 por casa · esquerdo: pegar/colocar tudo · direito: metade/colocar 1"

	if is_instance_valid(inventory_items):
		var remaining:Dictionary={}
		for child: Control in inventory_items.get_children():
			var icon: Control=child.get_child(0)
			var kind:=int(icon.get("inventory_id"))
			if kind>0:
				var available:=mini(int(child.get_meta("inventory_stack_count",LAN_SESSION.STORE.inventory_stack_size(kind))),int(remaining.get(kind,_craft_backpack_available(kind))))
				remaining[kind]=int(remaining.get(kind,_craft_backpack_available(kind)))-available
				icon.call("set_inventory_icon",kind,available)
				var tip: String="%s × %d livres (%d total) · esquerdo tudo, direito metade" % [item_name(kind),available,stock(kind)]
				if durable_item(kind) and not equipment_items(kind).is_empty():
					var uses:=equipment_items(kind)
					var offset:=clampi(int(child.get_meta("inventory_stack_offset",0))+slot_items.count(kind),0,uses.size()-1)
					tip+=" | Durabilidade %d/%d" % [uses[offset],CLUB_MAX_DURABILITY if kind==ITEM_CLUB else tool_max(kind)]
				child.tooltip_text=tip
	var result:=craft_grid_result()
	var batches:=_craft_batches(result)
	var ghost_result:=preview and batches<=0
	var preview_entry:Array=recipe_patterns[recipe_preview_index-1] if preview else []
	craft_result_icon.call("set_inventory_icon",int(preview_entry[0]) if ghost_result else result.x,_recipe_book_output(preview_entry) if ghost_result else (result.y if batches>0 else 0))
	craft_result_icon.material=recipe_unavailable_material if ghost_result else null
	craft_result_icon.modulate=Color(.66,.66,.66,.66) if ghost_result else Color.WHITE
	craft_result_button.disabled=result.x==0 or batches==0
	craft_result_button.tooltip_text="Prévia: "+item_name(int(preview_entry[0]))+" · complete a receita" if ghost_result else (("%s × %d · Shift: até %d" % [item_name(result.x),result.y,result.y*batches] if inventory_recipe_fits(recipe_ingredients(craft_cells),result.x,result.y) else "Use Shift para fabricar %d de uma vez e liberar espaço." % (result.y*batches)) if batches>0 else "Sem receita ou espaço suficiente")
	if is_instance_valid(recipe_feedback) and not (is_instance_valid(recipe_book_panel) and recipe_book_panel.visible and recipe_book_detail_index>0):
		recipe_feedback.text="Resultado: %s × %d · Shift: %d" % [item_name(result.x),result.y,result.y*batches] if batches>0 else "Escolha os ingredientes ou uma receita rápida."
		if ghost_result:
			var reason:=str(_recipe_book_status(preview_entry)["reason"])
			recipe_feedback.text="Prévia: "+item_name(int(preview_entry[0]))+"
"+(reason if not reason.is_empty() else "Complete as casas cinzas com os ingredientes.")

	_craft_update_cursor()
	hud_update()

func take_craft_result(maximum: bool=false) -> void:
	var result:=craft_grid_result()
	var available:=_craft_batches(result)
	if available<=0: return
	var batches:=available if maximum else 1
	var needs:=recipe_ingredients(craft_cells)
	if not inventory_recipe_fits(needs,result.x,result.y,batches):return
	var debits:=_craft_explicit_debits(needs,batches)
	var bag_debits:=_craft_bag_explicit(needs,batches,debits)
	var total_needs:Dictionary={}
	for kind:int in needs:total_needs[kind]=int(needs[kind])*batches
	var bag_plan:=LAN_SESSION.STORE.physical_craft_bag_debits(backpack_slots,total_needs,debits,bag_debits)
	if bag_plan.is_empty():return
	var plan:=_plan_craft_hotbar(needs,batches,debits)
	if plan.is_empty():return
	var trial:=inventory_snapshot()
	for kind:int in needs:trial[kind]=int(trial.get(kind,0))-int(needs[kind])*batches
	trial[result.x]=int(trial.get(result.x,0))+result.y*batches
	if not LAN_SESSION.STORE.inventory_layout_fits(trial,plan["slots"],plan["amounts"],bag_plan["rows"]):return
	_clear_recipe_preview()
	if lan_mode:
		if is_instance_valid(lan):lan.call("request_craft",craft_cells.duplicate(),batches,active_bench_cell,debits,bag_debits)
		refresh_craft_grid()
		return
	_apply_hotbar_layout(plan)
	backpack_slots=bag_plan["rows"]
	for row:Array in bag_debits:
		if craft_bag_reserved.has(int(row[0])):craft_bag_reserved[int(row[0])][1]=maxi(0,int(craft_bag_reserved[int(row[0])][1])-int(row[2]))
	for row:Array in debits:
		var slot:=int(row[0])
		if craft_hotbar_reserved.has(slot):craft_hotbar_reserved[slot][1]=maxi(0,int(craft_hotbar_reserved[slot][1])-int(row[2]))
	for kind:int in needs:change_stock(kind,-int(needs[kind])*batches)
	if durable_item(result.x):
		var instances:=equipment_items(result.x)
		for i in range(result.y*batches):instances.append(tool_max(result.x))
	else:change_stock(result.x,result.y*batches)
	_craft_consume_reservations(batches)
	hit_text="Fabricou %s × %d!" % [item_name(result.x),result.y*batches]
	refresh_inventory()
	hud_update()

# Accent-insensitive lookup, useful for typing "pa", "tabuas" and "carvao".
func inventory_search_key(value: String) -> String:
	var key:=value.strip_edges().to_lower()
	for pair: Array in [["á","a"],["à","a"],["â","a"],["ã","a"],["é","e"],["ê","e"],["í","i"],["ó","o"],["ô","o"],["õ","o"],["ú","u"],["ü","u"],["ç","c"]]:
		key=key.replace(pair[0],pair[1])
	return key

func _inventory_search_changed(_query: String) -> void:
	inventory_page=0
	refresh_inventory()

func _inventory_change_page(direction: int) -> void:
	inventory_page+=direction
	if is_instance_valid(inventory_search): inventory_search.release_focus()
	# A page changes only the displayed kinds; the held cursor and grid
	# reservations still refer to inventory stock, not UI button instances.
	refresh_inventory()

func refresh_inventory() -> void:
	if not performance_logger.enabled:
		_perf_refresh_inventory()
		return
	var started:=Time.get_ticks_usec()
	_perf_refresh_inventory()
	performance_logger.record_work("inventory",Time.get_ticks_usec()-started)

func _perf_refresh_inventory() -> void:
	for child in inventory_items.get_children():
		inventory_items.remove_child(child)
		child.queue_free()
	var key:=inventory_search_key(inventory_search.text) if is_instance_valid(inventory_search) else ""
	var rows:=inventory_cell_rows(key)
	inventory_page=0
	for row:Array in rows:
		var index:=int(row[0]);var kind:=int(row[1]);var amount:=int(row[2])
		var offset:=BAG_LAYOUT.offset(backpack_slots,index,kind) if index>=0 else 0
		add_inventory_circle(kind,amount,offset,index)
	if is_instance_valid(inventory_count_label):
		inventory_count_label.text=inventory_capacity_count_text()
	if is_instance_valid(inventory_page_label):
		inventory_page_label.text=inventory_capacity_text()
		inventory_prev_page.disabled=true
		inventory_next_page.disabled=true
	refresh_craft_grid()
	refresh_armor_buttons()

func _direct_craft_plan(item:int)->Dictionary:
	match item:
		ITEM_WOOD_HOE:return {"needs":{PLANKS:2,ITEM_STICK:2},"amount":1}
		HAY_BLOCK:return {"needs":{ITEM_WHEAT:9},"amount":1}
		ITEM_BREAD:return {"needs":{ITEM_WHEAT:3},"amount":1}
		ITEM_WOOD_BOWL:return {"needs":{PLANKS:3},"amount":1}
		ITEM_VEGETABLE_STEW:return {"needs":{ITEM_WOOD_BOWL:1,ITEM_CARROT:1,ITEM_POTATO:1},"amount":1}
		SAND:return {"needs":{STONE:1},"amount":2}
		PLANKS:return {"needs":{WOOD:1},"amount":4}
		ITEM_STICK:return {"needs":{PLANKS:2},"amount":4}
		ITEM_BUCKET:return {"needs":{PLANKS:3},"amount":1}
		ITEM_IRON_BUCKET:return {"needs":{ITEM_IRON_INGOT:3},"amount":1}
		WORKBENCH:return {"needs":{PLANKS:4},"amount":1}
		TORCH:
			var fuel:=COAL_ORE if craft_cells.count(COAL_ORE)>0 and coal_ore_count>=1 else ITEM_CHARCOAL
			return {"needs":{ITEM_STICK:1,fuel:1},"amount":4}
		BED:
			var padding:=HAY_BLOCK if craft_cells.count(HAY_BLOCK)==3 or stock(LEAVES)<3 else LEAVES
			return {"needs":{PLANKS:3,padding:3},"amount":1}
		BED_LEATHER:return {"needs":{PLANKS:3,ITEM_RABBIT_HIDE:3},"amount":1}
		DOOR:return {"needs":{PLANKS:6},"amount":1}
		WINDOW_DOOR:return {"needs":{PLANKS:4,GLASS:2},"amount":1}
		RABBIT_RUG:return {"needs":{ITEM_RABBIT_HIDE:2},"amount":1}
		WOOD_FENCE:return {"needs":{PLANKS:4,ITEM_STICK:2},"amount":3}
		WOOD_GATE:return {"needs":{PLANKS:2,ITEM_STICK:4},"amount":1}
		WOOD_LADDER:return {"needs":{ITEM_STICK:7},"amount":3}
		WOOD_STAIRS:return {"needs":{PLANKS:6},"amount":4}
		WOOD_SLAB:return {"needs":{PLANKS:3},"amount":6}
		WOOD_ROOF:return {"needs":{PLANKS:3},"amount":3}
		WOOD_SIGN:return {"needs":{PLANKS:6,ITEM_STICK:1},"amount":3}
		CHEST:return {"needs":{PLANKS:8},"amount":1}
		FURNACE:return {"needs":{STONE:8},"amount":1}
		ITEM_WOOD_SWORD:return {"needs":{PLANKS:2,ITEM_STICK:1},"amount":1}
	if item in GEAR_ITEMS or item==ITEM_ARROW:
		return {"needs":recipe_ingredients(gear_pattern(item)),"amount":4 if item==ITEM_ARROW else 1}
	if item in NEW_TOOLS:
		var material_count:=3 if item in [ITEM_WOOD_PICK,ITEM_STONE_PICK,ITEM_IRON_PICK,ITEM_WOOD_AXE,ITEM_STONE_AXE] else (2 if item==ITEM_STONE_SWORD else 1)
		var handle_count:=1 if item==ITEM_STONE_SWORD else 2
		var material_kind:=ITEM_IRON_INGOT if item==ITEM_IRON_PICK else (STONE if item in [ITEM_STONE_PICK,ITEM_STONE_AXE,ITEM_STONE_SHOVEL,ITEM_STONE_SWORD] else PLANKS)
		return {"needs":{material_kind:material_count,ITEM_STICK:handle_count},"amount":1}
	return {}

func craft_recipe(item: int) -> bool:
	if lan_mode:return false # LAN always uses the authority request, never local direct debit.
	var plan:=_direct_craft_plan(item)
	if plan.is_empty() or not inventory_recipe_fits(plan["needs"],item,int(plan["amount"])):return false
	var amount:=4
	if item==HAY_BLOCK and craft_at_bench and stock(ITEM_WHEAT)>=9:
		change_stock(ITEM_WHEAT,-9)
		change_stock(HAY_BLOCK,1)
		amount=1
	elif item==ITEM_WOOD_BOWL and craft_at_bench:
		change_stock(PLANKS,-3)
		change_stock(ITEM_WOOD_BOWL,1)
		amount=1
	elif item==ITEM_VEGETABLE_STEW:
		for kind:int in [ITEM_WOOD_BOWL,ITEM_CARROT,ITEM_POTATO]:change_stock(kind,-1)
		change_stock(ITEM_VEGETABLE_STEW,1)
		amount=1
	elif item==ITEM_BREAD and craft_at_bench and stock(ITEM_WHEAT)>=3:
		change_stock(ITEM_WHEAT,-3)
		change_stock(ITEM_BREAD,1)
		amount=1
	elif item==SAND and stone_count>=1:
		stone_count-=1
		change_stock(SAND,2)
		amount=2
	elif item==PLANKS and wood_count>=1:
		wood_count-=1
		plank_count+=4
	elif item==ITEM_STICK and plank_count>=2:
		plank_count-=2
		stick_count+=4
	elif item==ITEM_BUCKET and plank_count>=3:
		plank_count-=3
		grant_tool(ITEM_BUCKET,tool_max(ITEM_BUCKET))
		amount=1
	elif item==ITEM_IRON_BUCKET and craft_at_bench and iron_ingot_count>=3:
		iron_ingot_count-=3
		grant_tool(ITEM_IRON_BUCKET,tool_max(ITEM_IRON_BUCKET))
		amount=1
	elif item==WORKBENCH and plank_count>=4:
		plank_count-=4
		workbench_count+=1
		amount=1
	elif item==TORCH and stick_count>=1:
		# Consume precisely the selected coal variant; planks are not fuel
		# for crafting torches, and invalid patterns must not substitute fuel.
		if craft_cells.count(COAL_ORE)>0 and coal_ore_count>=1: coal_ore_count-=1
		elif craft_cells.count(ITEM_CHARCOAL)>0 and charcoal_count>=1: charcoal_count-=1
		else: return false
		stick_count-=1
		change_stock(TORCH,4)
		amount=4
	elif item in BED_ITEMS and craft_at_bench:
		var padding:=ITEM_RABBIT_HIDE if item==BED_LEATHER else (HAY_BLOCK if craft_cells.count(HAY_BLOCK)==3 or stock(LEAVES)<3 else LEAVES)
		if plank_count<3 or stock(padding)<3: return false
		plank_count-=3
		change_stock(padding,-3)
		change_stock(item,1)
		amount=1
	elif item==RABBIT_RUG and craft_at_bench:
		if stock(ITEM_RABBIT_HIDE)<2:return false
		change_stock(ITEM_RABBIT_HIDE,-2)
		change_stock(RABBIT_RUG,1)
		amount=1
	elif item==WINDOW_DOOR and craft_at_bench:
		if plank_count<4 or stock(GLASS)<2:return false
		plank_count-=4
		change_stock(GLASS,-2)
		change_stock(WINDOW_DOOR,1)
		amount=1
	elif item in STRUCTURE_ITEMS and craft_at_bench and item not in [TORCH,SAND,GLASS,HAY_BLOCK]:
		var planks:=0
		var sticks:=0
		var stones:=0
		match item:
			DOOR: planks=6; amount=1
			WOOD_FENCE: planks=4; sticks=2; amount=3
			WOOD_GATE: planks=2; sticks=4; amount=1
			WOOD_LADDER: sticks=7; amount=3
			WOOD_STAIRS: planks=6; amount=4
			WOOD_SLAB: planks=3; amount=6
			WOOD_ROOF: planks=3; amount=3
			WOOD_SIGN: planks=6; sticks=1; amount=3
			CHEST: planks=8; amount=1
			FURNACE: stones=8; amount=1
		if plank_count<planks or stick_count<sticks or stone_count<stones: return false
		plank_count-=planks
		stick_count-=sticks
		stone_count-=stones
		change_stock(item,amount)
	elif (item in GEAR_ITEMS or item==ITEM_ARROW) and craft_at_bench and not lan_mode:
		var ingredients: Dictionary={}
		for kind: int in gear_pattern(item):
			if kind>0: ingredients[kind]=int(ingredients.get(kind,0))+1
		for kind: int in ingredients:
			if stock(kind)<int(ingredients[kind]): return false
		for kind: int in ingredients: change_stock(kind,-int(ingredients[kind]))
		if item==ITEM_ARROW:
			arrow_count+=4
			amount=4
		else:
			grant_tool(item,tool_max(item))
			amount=1
	elif item==ITEM_WOOD_HOE and craft_at_bench:
		change_stock(PLANKS,-2)
		change_stock(ITEM_STICK,-2)
		grant_tool(item,tool_max(item))
		amount=1
	elif item in NEW_TOOLS and craft_at_bench and item not in GEAR_ITEMS:
		var material_count:=3 if item in [ITEM_WOOD_PICK,ITEM_STONE_PICK,ITEM_IRON_PICK,ITEM_WOOD_AXE,ITEM_STONE_AXE] else (2 if item==ITEM_STONE_SWORD else 1)
		var handle_count:=1 if item==ITEM_STONE_SWORD else 2
		var stone:=item in [ITEM_STONE_PICK,ITEM_STONE_AXE,ITEM_STONE_SHOVEL,ITEM_STONE_SWORD]
		var material_kind:=ITEM_IRON_INGOT if item==ITEM_IRON_PICK else (STONE if stone else PLANKS)
		if stock(material_kind)<material_count or stick_count<handle_count: return false
		change_stock(material_kind,-material_count)
		stick_count-=handle_count
		grant_tool(item,tool_max(item))
		amount=1
	elif item==ITEM_WOOD_SWORD and craft_at_bench and plank_count>=2 and stick_count>=1:
		plank_count-=2
		stick_count-=1
		sword_durability.append(30)
		amount=1
	else:
		return false
	hit_text="Fabricou %s × %d!" % [item_name(item),amount]
	hud_update()
	return true

func add_inventory_circle(item:int,amount:int,offset:int=0,bag_index:int=-1)->void:
	var button:=Button.new()
	button.custom_minimum_size=Vector2(86,78)
	button.flat=true
	button.focus_mode=Control.FOCUS_NONE
	button.set_meta("bag_index",bag_index)
	if item>0:
		button.set_meta("inventory_stack_count",amount)
		button.set_meta("inventory_stack_offset",offset)
		button.tooltip_text="%s × %d" % [item_name(item),amount]
		if item==ITEM_CLUB and not club_durability.is_empty(): button.tooltip_text+=" | Durabilidade %d/40" % club_durability[0]
		if item==ITEM_WOOD_SWORD and not sword_durability.is_empty(): button.tooltip_text+=" | Durabilidade %d/30" % sword_durability[0]
		if item in NEW_TOOLS or item in BUCKET_ITEMS: button.tooltip_text+=" | Durabilidade %d/%d" % [tool_remaining(item),tool_max(item)]
		button.pressed.connect(_assign_inventory_item.bind(item))
		button.set_drag_forwarding(_inventory_drag.bind(item,button),_bag_can_drop.bind(button),_bag_drop.bind(button))
	else:
		button.set_drag_forwarding(Callable(),_bag_can_drop.bind(button),_bag_drop.bind(button))
	inventory_items.add_child(button)
	var icon: Control=HOTBAR.new()
	button.add_child(icon)
	icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	icon.mouse_filter=Control.MOUSE_FILTER_IGNORE
	icon.call("set_atlas",material.albedo_texture)
	icon.call("set_inventory_icon",item,amount)

func _inventory_drag(_at: Vector2,item: int,source: Control) -> Variant:
	if backpack_stock(item)<=0: return null
	if is_instance_valid(inventory_search): inventory_search.release_focus()
	var preview: Control=HOTBAR.new()
	preview.size=Vector2(76,76)
	preview.call("set_atlas",material.albedo_texture)
	var amount:=mini(int(source.get_child(0).get("inventory_amount")),_craft_backpack_available(item))
	preview.call("set_inventory_icon",item,amount)
	preview.mouse_filter=Control.MOUSE_FILTER_IGNORE
	source.set_drag_preview(preview)
	var data:Dictionary={"inventory_item":item,"inventory_amount":amount,"inventory_offset":int(source.get_meta("inventory_stack_offset",0)),"bag_source":int(source.get_meta("bag_index",-1))}
	if item in ALL_ARMOR_ITEMS and int(data["bag_source"])>=0:
		var index:=LAN_SESSION.STORE.armor_token_index(item,slot_items,backpack_slots,-1,int(data["bag_source"]))
		var uses:=equipment_items(item)
		if index>=0 and index<uses.size():data["armor_drag_uses"]=int(uses[index])
	return data

func _bag_can_drop(_pos:Vector2,data:Variant,button:Button)->bool:
	if not _hotbar_editable() or not data is Dictionary:return false
	var target:=int(button.get_meta("bag_index",-1))
	if target<0 or target>=INVENTORY_PAGE_SIZE:return false
	if data.has("furnace_source_slot"):
		if active_storage_kind!=FURNACE or _furnace_pending():return false
		var kind:=int(data.get("furnace_item",0));var row:Array=backpack_slots[target]
		return kind>0 and int(row[0]) in [0,kind] and int(row[1])<BAG_LAYOUT.limit(kind) and inventory_room(kind)>0
	if data.has("hotbar_slot"):
		return _hotbar_return_accept(_pos,data) and not LAN_SESSION.STORE.physical_bag_move(inventory_snapshot(),slot_items,slot_amounts,backpack_slots,int(data["hotbar_slot"]),0,int(data["hotbar_kind"]),int(data["hotbar_amount"]),-1,target).is_empty()
	if not data.has("inventory_item") or not data.has("bag_source"):return false
	var source:=int(data["bag_source"])
	var kind:=int(data["inventory_item"])
	var amount:=int(data.get("inventory_amount",0))
	if _craft_reserved(kind)>0:return false
	return not BAG_LAYOUT.reposition(backpack_slots,source,target,kind,amount).is_empty()

func _bag_drop(pos:Vector2,data:Variant,button:Button)->void:
	if not _bag_can_drop(pos,data,button):return
	var target:=int(button.get_meta("bag_index",-1))
	if data.has("furnace_source_slot"):_furnace_ui_transfer(int(data["furnace_source_slot"]),false,int(data["furnace_item"]),int(data["amount"]),0,-1,target)
	elif data.has("hotbar_slot"):_move_hotbar(int(data["hotbar_slot"]),0,int(data["hotbar_kind"]),int(data["hotbar_amount"]),0,-1,target)
	else:_move_hotbar(0,0,int(data["inventory_item"]),int(data["inventory_amount"]),int(data.get("inventory_offset",0)),int(data["bag_source"]),target)

func hotbar_slot_at(pos: Vector2) -> int:
	var start: float=(hotbar.size.x-78.0*6.0)/2.0
	var slot:=floori((pos.x-start)/78.0)
	if slot<0 or slot>=6: return 0
	var center:=Vector2(start+39.0+78.0*slot,96.0)
	if center.distance_to(pos)>38.0: return 0
	return slot+1

# The hotbar contains six physical stacks, counted once in total stock.
func _hotbar_editable() -> bool:
	return inventory_open and ((active_storage_kind==AIR and is_instance_valid(inventory_panel) and inventory_panel.is_visible_in_tree()) or (active_storage_kind in [CHEST,FURNACE] and is_instance_valid(storage_panel) and storage_panel.is_visible_in_tree())) and (not lan_mode or (is_instance_valid(lan) and not lan.hotbar_pending))

func _equipment_snapshot()->Dictionary:
	var tools:Dictionary={}
	for kind:int in inventory_kinds():
		if durable_item(kind) and stock(kind)>0:tools[kind]=equipment_items(kind).duplicate()
	return tools

func _apply_equipment_order(tools:Dictionary)->void:
	for kind:int in tools:equipment_items(kind).assign(tools[kind])

func _move_hotbar(source:int,target:int,kind:int,amount:int,bag_offset:int=0,bag_source:int=-1,bag_target:int=-1)->bool:
	_reconcile_hotbar()
	_prune_craft_hotbar()
	if craft_hotbar_reserved.has(source) or craft_hotbar_reserved.has(target):return false
	var layout:=LAN_SESSION.STORE.physical_bag_move(inventory_snapshot(),slot_items,slot_amounts,backpack_slots,source,target,kind,amount,bag_source,bag_target)
	if layout.is_empty():
		hit_text="Não há espaço para mover essa pilha."
		return false
	if lan_mode:
		if not is_instance_valid(lan) or not lan.ready_for_play or lan.hotbar_pending:return false
		return bool(lan.request_hotbar_move(source,target,kind,amount,bag_offset,bag_source,bag_target))
	var tools:=_equipment_snapshot()
	var ordered:=LAN_SESSION.STORE.physical_tool_order(tools,slot_items,backpack_slots,layout,source,target,kind,bag_offset,bag_source,bag_target)
	if not tools.is_empty() and ordered.is_empty():return false
	_apply_equipment_order(ordered)
	_apply_hotbar_layout(layout)
	hud_update()
	if inventory_open:
		if active_storage_kind in [CHEST,FURNACE]:refresh_storage_panel()
		else:refresh_inventory()
	return true

func _selected_hotbar_debit(kind:int,amount:int=1)->void:
	if kind!=slot_items[selected-1] or slot_amounts[selected-1]<=0:return
	slot_amounts[selected-1]=maxi(0,slot_amounts[selected-1]-amount)
	if slot_amounts[selected-1]==0:slot_items[selected-1]=AIR

func _hotbar_pickup(kind:int,amount:int)->void:
	var layout:=LAN_SESSION.STORE.hotbar_pickup(inventory_snapshot(),slot_items,slot_amounts,kind,amount)
	if durable_item(kind):
		var tools:=_equipment_snapshot()
		var order:=LAN_SESSION.STORE.hotbar_reorder_tools(tools,slot_items,layout["slots"],0,0,kind,0,amount)
		if not order.is_empty():_apply_equipment_order(order)
	_apply_hotbar_layout(layout)

func clear_hotbar_slot(slot: int) -> bool:
	if not _hotbar_editable() or slot<1 or slot>6 or slot_items[slot-1]==AIR:return false
	if not _move_hotbar(slot,0,slot_items[slot-1],slot_amounts[slot-1]):return false
	hit_text="Pilha guardada na mochila."
	return true

func _hotbar_drag(pos: Vector2) -> Variant:
	if creative_mode and is_instance_valid(creative_palette) and creative_palette.visible:
		var source:=hotbar_slot_at(pos)
		if source<=0 or creative_slots[source-1]==AIR:return null
		var kind:=creative_slots[source-1]
		var preview:=_creative_icon(kind)
		preview.size=Vector2(76,76)
		hotbar.set_drag_preview(preview)
		return {"creative_item":kind,"creative_source":source}
	if not _hotbar_editable(): return null
	var slot:=hotbar_slot_at(pos)
	if slot<=0 or slot_items[slot-1]==AIR or slot_amounts[slot-1]<=0:return null
	var kind:=slot_items[slot-1]
	var free:=_craft_hotbar_free(slot)
	if free<=0:return null
	var preview:Control=HOTBAR.new()
	preview.size=Vector2(76,76)
	preview.mouse_filter=Control.MOUSE_FILTER_IGNORE
	preview.call("set_atlas",material.albedo_texture)
	preview.call("set_inventory_icon",kind,slot_amounts[slot-1])
	hotbar.set_drag_preview(preview)
	var data:Dictionary={"hotbar_slot":slot,"hotbar_kind":kind,"hotbar_amount":free,"inventory_item":kind,"inventory_amount":free,"furnace_item":kind,"chest_item":kind,"from_inventory":true,"cell":active_storage_cell,"amount":free,"offset":maxi(0,LAN_SESSION.STORE.hotbar_tool_index(slot_items,slot,kind)),"source":Vector3i(0,-999,0)}
	data["hotbar_expected"]=_chest_hotbar_row(slot)
	if kind in ALL_ARMOR_ITEMS:
		var index:=LAN_SESSION.STORE.armor_token_index(kind,slot_items,backpack_slots,slot-1,-1)
		var uses:=equipment_items(kind)
		if index>=0 and index<uses.size():data["armor_drag_uses"]=int(uses[index])
	return data

func _hotbar_return_accept(_pos: Vector2,data: Variant) -> bool:
	if not _hotbar_editable() or not data is Dictionary or not data.get("hotbar_slot") is int or not data.get("hotbar_kind") is int:return false
	var slot:=int(data["hotbar_slot"])
	return slot>=1 and slot<=6 and slot_items[slot-1]!=AIR and slot_items[slot-1]==int(data["hotbar_kind"])

func _hotbar_return_drop(pos:Vector2,data:Variant)->void:
	if _hotbar_return_accept(pos,data):clear_hotbar_slot(int(data["hotbar_slot"]))

func _hotbar_clear_input(event: InputEvent) -> bool:
	if not event is InputEventMouseButton or event.button_index!=MOUSE_BUTTON_RIGHT: return false
	if not event.pressed and hotbar_clear_click:
		hotbar_clear_click=false
		return true
	if not event.pressed or not _hotbar_editable() or not is_instance_valid(hotbar): return false
	var slot:=hotbar_slot_at(event.position-hotbar.get_global_rect().position)
	if not hotbar.get_global_rect().has_point(event.position) or slot<=0: return false
	hotbar_clear_click=true
	clear_hotbar_slot(slot)
	return true

func _hotbar_accept_drop(pos: Vector2,data: Variant) -> bool:
	if creative_mode and is_instance_valid(creative_palette) and creative_palette.visible:
		if not data is Dictionary or not data.get("creative_item") is int:return false
		var kind:int=data["creative_item"]
		var source:int=int(data.get("creative_source",-1))
		var target:=hotbar_slot_at(pos)
		return target>0 and kind in creative_catalog_items() and (source==0 or (source in range(1,7) and source!=target and creative_slots[source-1]==kind))
	if not _hotbar_editable() or not data is Dictionary or hotbar_slot_at(pos)<=0:return false
	if active_storage_kind==CHEST and data.has("chest_expected"):return not _hotbar_chest_target(data,hotbar_slot_at(pos)).is_empty()
	if _hotbar_return_accept(pos,data):return hotbar_slot_at(pos)!=int(data["hotbar_slot"])
	return data.has("inventory_item") and backpack_stock(int(data["inventory_item"]))>0

func _hotbar_receive_drop(pos: Vector2,data: Variant) -> void:
	if not _hotbar_accept_drop(pos,data):return
	var slot:=hotbar_slot_at(pos)
	if creative_mode and is_instance_valid(creative_palette) and creative_palette.visible:
		var source:int=int(data.get("creative_source",0))
		if source>0:creative_slots[source-1]=creative_slots[slot-1]
		creative_assign_item(int(data["creative_item"]),slot)
		return
	if active_storage_kind==CHEST and data.has("chest_expected"):
		var move:=_hotbar_chest_target(data,slot)
		if not move.is_empty():_chest_hotbar_commit(move["cell"],move["index"],slot,false,move["chest"],move["hot"])
		return
	if data.has("hotbar_slot"):
		_move_hotbar(int(data["hotbar_slot"]),slot,int(data["hotbar_kind"]),int(data["hotbar_amount"]))
	else:
		var kind:=int(data["inventory_item"])
		if _move_hotbar(0,slot,kind,mini(int(data.get("inventory_amount",1)),LAN_SESSION.STORE.inventory_stack_size(kind)),int(data.get("inventory_offset",0)),int(data.get("bag_source",-1))):
			selected=slot
			if is_instance_valid(inventory_slot):inventory_slot.select(slot-1)
			hud_update()

func _assign_inventory_item(item: int) -> void:
	if is_instance_valid(inventory_search): inventory_search.release_focus()
	if _craft_gesture_available():
		_craft_pick_inventory(item,false)
		return
	assign_slot(inventory_slot.get_selected_id(),item)
	refresh_inventory()

func assign_slot(slot:int,item:int)->bool:
	if slot<1 or slot>6 or item not in inventory_kinds() or stock(item)<=0:return false
	_reconcile_hotbar()
	var existing:=slot_items.find(item)
	if existing==slot-1:
		selected=slot
		hud_update()
		return true
	var ok:=false
	if existing>=0:ok=_move_hotbar(existing+1,slot,item,slot_amounts[existing])
	else:
		# For identical durable items, the exact physical source cell and its
		# wear must be moved together; aggregate reconciliation may remove a
		# different one of the copies.
		var bag_source:=-1
		if durable_item(item):
			for i in range(backpack_slots.size()):
				if int(backpack_slots[i][0])==item:
					bag_source=i
					break
		ok=_move_hotbar(0,slot,item,mini(backpack_stock(item),LAN_SESSION.STORE.inventory_stack_size(item)),0,bag_source)
	if ok:
		selected=slot
		hud_update()
	return ok

func set_inventory(open: bool,bench: bool=false,bench_cell: Vector3i=Vector3i(0,-999,0)) -> void:
	active_bench_cell=bench_cell if open and bench else Vector3i(0,-999,0)
	leave_chest_storage()
	_set_recipe_book(false)
	_reset_craft_gesture()
	if open: cancel_mining()
	inventory_open=open
	active_storage_kind=AIR
	if is_instance_valid(storage_panel): storage_panel.hide()
	inventory_panel.visible=open
	hotbar.mouse_filter=Control.MOUSE_FILTER_STOP if open else Control.MOUSE_FILTER_IGNORE
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if open else Input.MOUSE_MODE_CAPTURED
	if open:
		inventory_page=0
		inventory_search.text=""
		build_craft_grid(bench)
		inventory_slot.select(selected-1)
		refresh_inventory()
		_fit_inventory_panel.call_deferred()
	else:
		inventory_search.release_focus()
		_clear_recipe_preview()
		craft_hotbar_reserved.clear();craft_bag_reserved.clear()
		craft_cells.fill(0)
		craft_amounts.fill(0)
		craft_amount_kinds.fill(0)

func command_help_text()->String:
	if lan_mode:
		if is_instance_valid(lan) and lan.hosting:return "/tp X Y Z | /tp nome X Y Z | /jogadores | /spawn | /dia | /noite | /gamemode creative ou survival [nome]"
		return "/tp X Y Z | /spawn | /jogadores"
	return "/tp X Y Z | /spawn | /dia | /noite | /gamemode creative ou survival"

# Strict host-admin landing: two empty blocks, full safe floor, and no
# intersecting mob. The host separately rejects overlap with other players.
func lan_admin_teleport_point(cell:Vector3i)->Vector3:
	if cell.x<MIN_X or cell.x>=MAX_X or cell.z<MIN_Z or cell.z>=MAX_Z or cell.y<=MIN_Y or cell.y>MAX_Y:return Vector3.INF
	ensure_dynamic_tree(sector_at(cell))
	if block_at(cell)!=AIR or block_at(cell+Vector3i.UP)!=AIR or not bed_floor_ok(cell+Vector3i.DOWN):return Vector3.INF
	var point:=Vector3(cell)+Vector3(.5,.05,.5)
	if not position_is_clear(point) or lan_mob_occupies(cell) or lan_mob_occupies(cell+Vector3i.UP):return Vector3.INF
	return point

func lan_admin_apply_teleport(point:Vector3)->void:
	cancel_mining()
	if active_storage_kind in [CHEST,FURNACE] or inventory_open:set_inventory(false)
	lan_sleeping=false
	clear_sleep_presentation()
	lan_crouching=false
	lan_clear_player_contact()
	player_knockback_timer=0.0
	player_knockback=Vector3.ZERO
	player.position=point
	ensure_near(point)
	player.velocity=Vector3.ZERO
	fall_tracking=false
	edge_anchor=false
	lan_last_clear_position=point
	lan_last_clear_ms=Time.get_ticks_msec()
	lan_blocked_placement=Vector3i(0,-999,0)
	lan_blocked_candidates.clear()
	hit_text="Teletransportado pelo anfitrião."
	hud_update()

func make_command_panel(root: Control) -> void:
	command_panel=PanelContainer.new()
	root.add_child(command_panel)
	command_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	command_panel.offset_left=-420
	command_panel.offset_right=420
	command_panel.offset_top=-200
	command_panel.offset_bottom=-110
	var box := VBoxContainer.new()
	command_panel.add_child(box)
	command_hint=Label.new()
	command_hint.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	command_hint.text=command_help_text()
	box.add_child(command_hint)
	command_entry=LineEdit.new()
	command_entry.placeholder_text="/tp 5 3 10"
	command_entry.text_submitted.connect(submit_command)
	box.add_child(command_entry)
	command_panel.hide()

func set_command(open: bool) -> void:
	if open: cancel_mining()
	command_open=open
	command_panel.visible=open
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if open else Input.MOUSE_MODE_CAPTURED
	if open:
		command_entry.clear()
		history_index=command_history.size()
		history_draft=""
		command_hint.text=command_help_text()
		command_entry.call_deferred("grab_focus")
	else:
		command_entry.release_focus()

func goblin_teleport(p: Vector3i) -> String:
	if p.x<MIN_X or p.x>=MAX_X or p.z<MIN_Z or p.z>=MAX_Z or p.y<=MIN_Y or p.y>MAX_Y+1:
		return "Destino fora do mapa."
	ensure_dynamic_tree(sector_at(p))
	if block_at(p)!=AIR or block_at(p+Vector3i.UP)!=AIR:
		return "Destino ocupado. Escolha um espaço livre."
	var target:=Vector3(p)+Vector3(.5,.05,.5)
	if target.distance_to(player.position)<.8:
		return "Escolha um lugar ao lado do jogador."
	if goblin_health<=0 or goblin_waiting_spawn:goblin_reset(target) # explicit solo admin command only
	goblin.position=target
	goblin_prey_id=-1
	goblin_swimming=false
	goblin_entry_timer=0.0
	goblin_exit_target=Vector3.INF
	goblin_target=target
	goblin.velocity=Vector3.ZERO
	goblin_rethink=0.0
	reset_goblin_route_memory()
	goblin_attack_pending=false
	goblin_attack_flash=0.0
	goblin_attack_timer=1.5
	goblin.visible=target.distance_to(player.position)<GOBLIN_ACTIVITY_RADIUS
	return ""

func goblin_teleport_to_player() -> String:
	var base:=Vector3i(floori(player.position.x),floori(player.position.y),floori(player.position.z))
	for radius in range(1,4):
		for d: Vector3i in [Vector3i.RIGHT,Vector3i.LEFT,Vector3i.FORWARD,Vector3i.BACK]:
			for dy in [0,-1,1]:
				var p:=base+d*radius+Vector3i.UP*int(dy)
				if goblin_ground(p+Vector3i.DOWN):
					var result:=goblin_teleport(p)
					if result.is_empty(): return ""
	return "Não há espaço seguro ao lado do jogador."

func nearest_camp(pos: Vector3) -> Vector3i:
	var closest:=Vector3i(0,-999,0)
	var best:=INF
	for cell: Vector3i in camp_centers.values():
		if block_at(cell)!=WORKBENCH: continue
		var dist:=Vector3(cell).distance_squared_to(pos)
		if dist<best:
			best=dist
			closest=cell
	return closest

func mission_status() -> String:
	if terrain_generation in [11,12]:return "Missões do mundo normal não se aplicam ao Inferno."
	if not world_biomes or lan_mode or terrain_generation in [5,6,7,8,9,10]: return "Missões disponíveis no mundo separado com biomas (/mundo biomas)."
	if mission_index>=BIOME_MISSIONS.size(): return "Você concluiu as três missões de acampamento!"
	var quest: Dictionary=BIOME_MISSIONS[mission_index]
	var text: String="%d/%d — %s. Entregue %d %s (%d/%d no inventário), recompensa %d %s." % [mission_index+1,BIOME_MISSIONS.size(),quest["title"],quest["amount"],item_name(int(quest["need"])),mini(stock(int(quest["need"])),int(quest["amount"])),quest["amount"],quest["reward_amount"],item_name(int(quest["reward"]))]
	if is_instance_valid(player):
		var camp:=nearest_camp(player.position)
		if camp.y>-999: text+=" Acampamento X:%d Z:%d." % [camp.x,camp.z]
		else: text+=" Explore até encontrar um acampamento."
	return text+" Use /missao entregar perto da bancada do local."

func mission_command(parts: PackedStringArray) -> String:
	if terrain_generation in [11,12]:return mission_status()
	if not world_biomes or lan_mode or terrain_generation in [5,6,7,8,9,10] or parts.size()==1: return mission_status()
	if parts.size()!=2 or parts[1].to_lower()!="entregar": return "Use /missao ou /missao entregar."
	if mission_index>=BIOME_MISSIONS.size(): return mission_status()
	var camp:=nearest_camp(player.position)
	if camp.y<=-999 or player.position.distance_to(Vector3(camp)+Vector3(.5,.5,.5))>7.0:
		return "Chegue perto da bancada de um acampamento."
	var quest: Dictionary=BIOME_MISSIONS[mission_index]
	if stock(int(quest["need"]))<int(quest["amount"]): return mission_status()
	if not inventory_recipe_fits({int(quest["need"]):int(quest["amount"])},int(quest["reward"]),int(quest["reward_amount"])):return "Inventário cheio. Libere espaço para a recompensa."
	change_stock(int(quest["need"]),-int(quest["amount"]))
	change_stock(int(quest["reward"]),int(quest["reward_amount"]))
	mission_index+=1
	hud_update()
	return "Missão concluída! Recompensa: %d %s." % [quest["reward_amount"],item_name(int(quest["reward"]))]

func world_command(parts:PackedStringArray)->String:
	if lan_mode:return "Saia da LAN antes de trocar o mundo solo."
	if parts.size()>=2 and parts[1].to_lower() in ["novo","continuar"]:
		if parts.size()>3 or (parts[1].to_lower()=="continuar" and parts.size()!=3):return "Use /mundo novo [semente] ou /mundo continuar semente."
		var inferno:=SEEDS.is_inferno(terrain_generation)
		var seed:=SEEDS.parse(parts[2]) if parts.size()==3 else SEEDS.random_unused(false,SEEDS.INFERNO_NEW_PROFILE if inferno else SEEDS.NEW_PROFILE)
		var continuing:=parts[1].to_lower()=="continuar"
		var profile:=(SEEDS.INFERNO_PROFILE if continuing and SEEDS.exists(SEEDS.path_for(seed,false,SEEDS.INFERNO_PROFILE)) and not SEEDS.exists(SEEDS.path_for(seed,false,SEEDS.INFERNO_NEW_PROFILE)) else SEEDS.INFERNO_NEW_PROFILE) if inferno else (SEEDS.existing_profile(seed,false) if continuing else SEEDS.NEW_PROFILE)
		return open_seeded_world(seed,continuing,profile)
	if parts.size()!=2 or parts[1].to_lower() not in ["biomas","classico","cavernas"]:return "Use Meus mundos para criar/continuar; /mundo novo [semente]."
	var choice:=parts[1].to_lower()
	var want_biomes:=choice=="biomas"
	var want_cavernas:=choice=="cavernas"
	if not front_menu_only and terrain_generation not in [5,6,7,8,9,10,SEEDS.INFERNO_PROFILE,SEEDS.INFERNO_NEW_PROFILE] and want_biomes==world_biomes and want_cavernas==(terrain_generation==2):return "Você já está neste mundo."
	# Legacy commands remain for existing save compatibility; no new separate worlds.
	var target:=BIOMES_SAVE_PATH if want_biomes else (CAVERN_V2_SAVE_PATH if want_cavernas else SAVE_PATH)
	if not SEEDS.exists(target):return "Não há um mundo antigo salvo nessa modalidade."
	if not bool(SOLO_STORE.recover(target,want_biomes,2 if want_cavernas else 1).get("ok",false)):return "Save antigo inválido; os arquivos foram preservados."
	if not front_menu_only and not save_lab():return "Não foi possível salvar o mundo atual. Troca cancelada."
	return switch_scene_args(PackedStringArray(["--biomas" if want_biomes else ("--cavernas-v2" if want_cavernas else "--classico")]))

func time_command(night: bool) -> String:
	if lan_mode:
		if not is_instance_valid(lan) or not bool(lan.get("ready_for_play")):
			return "Aguarde a sincronização do mundo."
		if not lan.hosting: return "Apenas o anfitrião pode mudar a hora do mundo LAN."
		if not lan.set_world_time(night): return "Não foi possível salvar a mudança de horário; a hora anterior foi mantida."
	else:
		var previous:=day_clock
		day_clock=DAY_SECONDS if night else 0.0
		if not save_lab():
			day_clock=previous
			return "Não foi possível salvar a mudança de horário; a hora anterior foi mantida."
		apply_daylight()
	hit_text="Anoiteceu! 18:00" if night else "Amanheceu! 06:00"
	return ""

func execute_command(raw: String) -> String:
	var parts := raw.strip_edges().split(" ",false)
	if lan_mode and (not is_instance_valid(lan) or not bool(lan.get("ready_for_play"))):
		if parts.size()==2 and parts[0].to_lower()=="/lan" and parts[1].to_lower()=="sair": return lan_command(parts)
		return "Aguarde a sincronização do terreno do anfitrião. /lan sair para voltar."
	if not parts.is_empty() and parts[0].to_lower() in ["/gamemode","/modo"]:
		if parts.size()<2:return "Use /gamemode creative ou /gamemode survival [nome ou #número]."
		var mode:=parts[1].to_lower()
		if mode not in ["creative","criativo","survival","sobrevivencia","sobrevivência"]:return "Modo inválido."
		var enabled:=mode in ["creative","criativo"]
		if lan_mode:return lan.admin_creative_mode(enabled," ".join(parts.slice(2)))
		if parts.size()!=2:return "Modo solo: não indique jogador."
		set_creative_mode(enabled)
		return ""
	if not parts.is_empty() and parts[0].to_lower()=="/mundo": return world_command(parts)
	if not parts.is_empty() and parts[0].to_lower() in ["/missao","/missão"]: return mission_command(parts)
	if not parts.is_empty() and parts[0].to_lower()=="/lan":
		return lan_command(parts)
	if lan_mode and parts.size()==1 and parts[0].to_lower()=="/jogadores":
		return lan.player_list_text()
	if lan_mode and parts.size()>=5 and parts[0].to_lower()=="/tp":
		if not lan.hosting:return "Apenas o anfitrião pode teleportar outro jogador."
		var coord_start:=parts.size()-3
		for i:int in range(coord_start,parts.size()):
			if not parts[i].is_valid_int():return "Use /tp nome X Y Z com coordenadas inteiras."
		var tx:=int(parts[coord_start])
		var ty:=int(parts[coord_start+1])
		var tz:=int(parts[coord_start+2])
		if tx<MIN_X or tx>=MAX_X or tz<MIN_Z or tz>=MAX_Z or ty<=MIN_Y or ty>MAX_Y:return "Destino fora do mapa."
		var selector:=" ".join(parts.slice(1,coord_start))
		return lan.admin_teleport_player(selector,Vector3i(tx,ty,tz))
	if lan_mode and parts.size()>=2 and parts[1].to_lower()=="goblin":
		return "Goblin desativado na LAN experimental."
	if parts.is_empty(): return "Digite /tp X Y Z, /spawn, /dia ou /noite."
	if parts[0].to_lower() in ["/dia","/noite"]:
		if parts.size()!=1: return "Use /dia ou /noite, sem argumentos."
		return time_command(parts[0].to_lower()=="/noite")
	if parts[0].to_lower()=="/spawn" and parts.size()==1:
		player.position=safe_spawn()
		ensure_near(player.position)
		player.velocity=Vector3.ZERO
		fall_tracking=false
		edge_anchor=false
		return ""
	if parts[0].to_lower()=="/tp" and parts.size()>=2 and parts[1].to_lower()=="goblin":
		if parts.size()==3 and parts[2].to_lower()=="player": return goblin_teleport_to_player()
		if parts.size()!=5: return "Use /tp goblin X Y Z ou /tp goblin player"
		for i in range(2,5):
			if not parts[i].is_valid_int(): return "As coordenadas precisam ser inteiras."
		return goblin_teleport(Vector3i(int(parts[2]),int(parts[3]),int(parts[4])))
	if parts[0].to_lower()!="/tp" or parts.size()!=4:
		return "Use /tp X Y Z (números inteiros), /spawn, /dia ou /noite."
	for i in range(1,4):
		if not parts[i].is_valid_int(): return "As coordenadas precisam ser inteiras."
	var x:=int(parts[1])
	var y:=int(parts[2])
	var z:=int(parts[3])
	if x<MIN_X or x>=MAX_X or z<MIN_Z or z>=MAX_Z or y<=MIN_Y or y>MAX_Y+1:
		return "Destino fora do mapa."
	var p := Vector3i(x,y,z)
	ensure_dynamic_tree(sector_at(p))
	if block_at(p)!=AIR or block_at(p+Vector3i.UP)!=AIR:
		return "Destino ocupado por blocos. Escolha outro Y ou use /spawn."
	player.position=Vector3(x+.5,y+.05,z+.5)
	ensure_near(player.position)
	player.velocity=Vector3.ZERO
	fall_tracking=false
	edge_anchor=false
	return ""

func lan_command(parts:PackedStringArray,new_world_title:Variant=null,expected_family:int=0)->String:
	var help: String="LAN: mundo salvo no anfitrião. Use Criar LAN ou Entrar LAN. /lan host-seed IP semente [pvp], /lan join IP [nome], /lan sair. IPs: "+", ".join(LAN_SESSION.local_addresses())
	if parts.size()<2:return help
	var action:=parts[1].to_lower()
	if action=="sair":
		if not lan_mode:return "Você já está no modo solo."
		if parts.size()!=2:return help
		call_deferred("leave_lan_session",true,true)
		return ""
	if lan_mode and (not lan_disconnected or action!="join"):return "Use /lan sair antes de abrir outra sessão."
	if action not in ["host","host-cavernas","host-biomas","host-vilas","host-seed","host-seed-v2","host-seed-v3","host-seed-v4","host-seed-v5","host-seed-v6","host-inferno","host-inferno-v2","host-seed-legacy","join"] or parts.size()<3 or parts.size()>(5 if action in ["host-seed","host-seed-v2","host-seed-v3","host-seed-v4","host-seed-v5","host-seed-v6","host-inferno","host-inferno-v2","host-seed-legacy"] else 4):return help
	if not LAN_SESSION.private_address(parts[2]):return "Digite um IPv4 privado válido."
	var hosting:=action!="join"
	if hosting and parts[2] not in LAN_SESSION.local_addresses() and parts[2]!="127.0.0.1":return help
	var args:=PackedStringArray(["--lan-"+action,parts[2]])
	if action in ["host-seed","host-seed-v2","host-seed-v3","host-seed-v4","host-seed-v5","host-seed-v6","host-inferno","host-inferno-v2","host-seed-legacy"]:
		var seed:=SEEDS.parse(parts[3]) if parts.size()>=4 else 0
		if not SEEDS.valid(seed):return "Semente inválida."
		var profile:=SEEDS.INFERNO_NEW_PROFILE if action=="host-inferno-v2" else SEEDS.INFERNO_PROFILE if action=="host-inferno" else (5 if action=="host-seed-legacy" else (6 if action=="host-seed-v2" else (7 if action=="host-seed-v3" else (8 if action=="host-seed-v4" else (9 if action=="host-seed-v5" else (10 if action=="host-seed-v6" else SEEDS.existing_profile(seed,true)))))))
		args[0]=SEEDS.host_arg(profile)
		if not bool(LAN_SESSION.STORE.load_recovery(SEEDS.path_for(seed,true,profile),false,profile,seed).get("ok",false)):return "Save LAN inválido; os arquivos foram preservados."
		args.append(str(seed))
		if parts.size()==5:
			if parts[4].to_lower()!="pvp":return help
			args.append("pvp")
	elif parts.size()==4:
		if hosting:
			if parts[3].to_lower()!="pvp":return help
			args.append("pvp")
		else:args.append("nome="+parts[3])
	if not hosting and expected_family!=0:args.append("--inferno-only" if SEEDS.is_inferno(expected_family) else "--normal-only")
	if not lan_mode and not front_menu_only:
		if not save_lab():return "Não foi possível salvar o mundo solo."
		get_tree().root.set_meta(RETURN_SOLO_META,current_solo_boot_args())
	if hosting and new_world_title is String and args[0] in ["--lan-host-seed","--lan-host-seed-v2","--lan-host-seed-v3","--lan-host-seed-v4","--lan-host-seed-v5","--lan-host-seed-v6","--lan-host-inferno","--lan-host-inferno-v2"]:
		var name_profile:=SEEDS.INFERNO_NEW_PROFILE if args[0]=="--lan-host-inferno-v2" else SEEDS.INFERNO_PROFILE if args[0]=="--lan-host-inferno" else (10 if args[0]=="--lan-host-seed-v6" else (9 if args[0]=="--lan-host-seed-v5" else (8 if args[0]=="--lan-host-seed-v4" else (7 if args[0]=="--lan-host-seed-v3" else (6 if args[0]=="--lan-host-seed-v2" else 5)))))
		var name_path:=SEEDS.path_for(SEEDS.parse(args[2]),true,name_profile)
		if not SEEDS.exists(name_path) and not WORLD_NAMES.write_name(name_path,new_world_title):return "Não foi possível guardar o nome; nenhum mapa foi renomeado."
	return switch_scene_args(args)

func remember_command(raw: String) -> void:
	var line:=raw.strip_edges()
	if line.is_empty(): return
	if command_history.is_empty() or command_history.back()!=line:
		command_history.append(line)
		while command_history.size()>50: command_history.pop_front()
	history_index=command_history.size()
	history_draft=""

func command_history_step(direction: int) -> void:
	if command_history.is_empty(): return
	if direction<0 and history_index==command_history.size():
		history_draft=command_entry.text
	history_index=clampi(history_index+direction,0,command_history.size())
	command_entry.text=history_draft if history_index==command_history.size() else command_history[history_index]
	command_entry.caret_column=command_entry.text.length()

func submit_command(raw: String) -> void:
	remember_command(raw)
	var error := execute_command(raw)
	if error.is_empty():
		if raw.strip_edges().to_lower() not in ["/dia","/noite"]: hit_text="Comando executado!"
		set_command(false)
	else:
		command_hint.text=error

func _hotbar_quick_assign(kind: int) -> bool:
	if kind==AIR or stock(kind)<=0: return false
	var existing:=slot_items.find(kind)
	if existing>=0:
		selected=existing+1
		inventory_slot.select(existing)
		hud_update()
		return true
	for i in range(slot_items.size()):
		if slot_items[i]==AIR or slot_amounts[i]<=0:
			if assign_slot(i+1,kind):
				inventory_slot.select(i)
				refresh_inventory()
				return true
	hit_text="Hotbar cheia: direito em um espaço para esvaziar, ou arraste para trocar."
	hud_update()
	return false

func _hotbar_shortcut_input(event: InputEvent) -> bool:
	if not event is InputEventMouseButton or event.button_index!=MOUSE_BUTTON_RIGHT: return false
	if not event.pressed and craft_hotbar_shortcut:
		craft_hotbar_shortcut=false
		return true
	if not event.pressed or not event.shift_pressed or not inventory_open or craft_at_bench or active_storage_kind!=AIR or not inventory_panel.is_visible_in_tree(): return false
	var kind:=_craft_inventory_at_screen(event.position)
	if kind<=0: return false
	craft_hotbar_shortcut=true
	_hotbar_quick_assign(kind)
	return true

func _input(event: InputEvent) -> void:
	if front_menu_only:return
	if is_instance_valid(creative_palette) and creative_palette.visible:
		if event is InputEventKey and event.pressed and event.keycode in [KEY_E,KEY_ESCAPE]:
			creative_palette_show(false)
			get_viewport().set_input_as_handled()
			return
		if event is InputEventKey and event.pressed and event.keycode>=KEY_1 and event.keycode<=KEY_6:
			creative_select_slot(event.keycode-KEY_1+1)
			get_viewport().set_input_as_handled()
			return
		if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT] and is_instance_valid(hotbar):
			var slot:=hotbar_slot_at(event.position-hotbar.get_global_rect().position)
			if slot>0 and hotbar.get_global_rect().has_point(event.position):
				if event.button_index==MOUSE_BUTTON_RIGHT:
					creative_assign_item(AIR,slot)
					get_viewport().set_input_as_handled()
					return
				creative_select_slot(slot)
				# Keep the left press unhandled for normal Control drag initiation.
	if lan_disconnected:
		if event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE: get_viewport().set_input_as_handled()
		return
	if sleep_input(event):
		get_viewport().set_input_as_handled()
		return
	if _hotbar_clear_input(event) or _recipe_book_max_input(event) or _hotbar_shortcut_input(event) or _craft_gesture_input(event):
		get_viewport().set_input_as_handled()
		return
	if inventory_open and event is InputEventKey and event.pressed and event.keycode in [KEY_ESCAPE,KEY_E]:
		# Let the search field receive the letter e; Escape still closes inventory.
		if event.keycode==KEY_E and is_instance_valid(inventory_search) and inventory_search.has_focus(): return
		set_inventory(false)
		get_viewport().set_input_as_handled()
		return
	if command_open and event is InputEventKey and event.pressed and event.keycode in [KEY_UP,KEY_DOWN]:
		command_history_step(-1 if event.keycode==KEY_UP else 1)
		get_viewport().set_input_as_handled()
		return
	if command_open and event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:
		set_command(false)
		get_viewport().set_input_as_handled()

func set_menu(open: bool) -> void:
	if front_menu_only:return
	if lan_disconnected: return
	if open:
		if sleep_phase in [1,2,3,4]: cancel_sleep_presentation()
		_reset_craft_gesture()
		cancel_mining()
	if is_instance_valid(lan_menu) and lan_menu.visible: close_lan_menu()
	if is_instance_valid(world_menu) and world_menu.visible:close_world_menu()
	menu_open=open
	# Pause menus are modal and may cover the bottom region on small screens.
	# Hide only the new armor meter while paused; restore it on resume.
	if is_instance_valid(hotbar):hotbar.call("set_protection_visible",not open)
	if is_instance_valid(lan_rules_panel):lan_rules_panel.hide()
	pause_panel.visible=open
	refresh_lan_rules_menu()
	if open:
		fit_game_menus.call_deferred()
		if is_instance_valid(resume_menu_button):resume_menu_button.grab_focus()
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if open else Input.MOUSE_MODE_CAPTURED

func lan_connection_lost(reason:String) -> void:
	if not lan_mode or lan_disconnected or lan_exit_pending: return
	# Do not resume the guest map as an independent world. Close every local
	# overlay and leave only the LAN join lobby with explicit status visible.
	lan_disconnected=true
	creative_mode=false
	creative_flying=false
	creative_palette_show(false)
	lan_set_sleep_count(0,0)
	set_physics_process(false)
	cancel_mining()
	mining_finish_pending.clear()
	lan_sleeping=false
	clear_sleep_presentation()
	if is_instance_valid(sign_dialog): sign_dialog.hide()
	set_inventory(false)
	set_command(false)
	if is_instance_valid(mining_view): mining_view.hide()
	if is_instance_valid(hotbar): hotbar.hide()
	menu_open=true
	pause_panel.hide()
	if is_instance_valid(lan_rules_panel):lan_rules_panel.hide()
	player.velocity=Vector3.ZERO
	var root:Control=pause_panel.get_parent()
	var backdrop:=ColorRect.new()
	backdrop.color=Color("#171d23")
	root.add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	make_lan_menu(root)
	show_lan_menu(false,SEEDS.is_inferno(terrain_generation) or "--inferno-only" in session_boot_args)
	lan_disconnect_banner.text=reason+"\nEntre novamente para continuar com o perfil salvo no anfitrião."
	lan_disconnect_banner.show()
	var args:=session_boot_args
	if args.size()>=2 and args[0]=="--lan-join": lan_manual_ip.text=args[1]
	if is_instance_valid(lan): lan_nickname.text=str(lan.get("device_nickname"))
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	hud_update()

func on_update_state(state: Dictionary) -> void:
	update_label.text=UPDATER.status_label(state)
	install_button.text=UPDATER.install_button_label(state)
	install_button.disabled=str(state.get("phase",""))!="ready"
	fit_game_menus.call_deferred()

func _save_to_main_menu()->void:
	if scene_switch_pending or lan_exit_pending:return
	if update_in_progress():
		update_label.text="Aguarde a atualização antes de sair do mapa."
		return
	if lan_mode:
		call_deferred("leave_lan_session",true,true)
		return
	if not save_lab():
		update_label.text="Não foi possível salvar. Os arquivos anteriores foram preservados. Tente novamente."
		return
	var error:=switch_scene_args(PackedStringArray(["--main-menu"]))
	if not error.is_empty():update_label.text=error

func _save_and_quit() -> void:
	if front_menu_only:
		get_tree().quit()
		return
	if lan_mode:
		call_deferred("leave_lan_session",false)
		return
	if save_lab(): get_tree().quit()
	else:
		if inventory_open: set_inventory(false)
		if command_open: set_command(false)
		set_menu(true)
		update_label.text="Não foi possível salvar. Os arquivos anteriores foram preservados. Tente novamente ou confirme sair sem salvar."
		if is_instance_valid(unsaved_exit_button): unsaved_exit_button.show()

func leave_lan_session(return_solo: bool,return_menu:bool=false) -> void:
	if lan_exit_pending: return
	if return_solo and update_in_progress():
		hit_text="Aguarde a atualização antes de trocar de mundo."
		if is_instance_valid(update_label):update_label.text=hit_text
		return
	cancel_mining()
	lan_exit_pending=true
	if is_instance_valid(sleep_count_label):sleep_count_label.hide()
	clear_sleep_presentation()
	if is_instance_valid(lan):
		lan.call("begin_leave")
		for i in range(30):
			if bool(lan.get("leave_finished")) or (not bool(lan.get("hosting")) and not bool(lan.get("ready_for_play"))): break
			await get_tree().create_timer(.1).timeout
		if (bool(lan.get("hosting")) or bool(lan.get("ready_for_play"))) and (not bool(lan.get("leave_finished")) or not bool(lan.get("leave_ok"))):
			lan_exit_pending=false
			if is_instance_valid(sleep_count_label):sleep_count_label.visible=sleep_count_state.x>0 and sleep_count_state.y>0
			hit_text="LAN: salvamento não confirmado; tente sair novamente."
			if is_instance_valid(update_label): update_label.text=hit_text
			return
		if bool(lan.get("leave_finished")) and not bool(lan.get("leave_ok")):
			lan_exit_pending=false
			if is_instance_valid(sleep_count_label):sleep_count_label.visible=sleep_count_state.x>0 and sleep_count_state.y>0
			hit_text="LAN: não foi possível salvar; tente sair novamente."
			if is_instance_valid(update_label): update_label.text=hit_text
			return
	if return_solo:
		if multiplayer.multiplayer_peer!=null:
			multiplayer.multiplayer_peer.close()
			multiplayer.multiplayer_peer=OfflineMultiplayerPeer.new()
		var args:PackedStringArray=PackedStringArray(["--main-menu"]) if return_menu else get_tree().root.get_meta(RETURN_SOLO_META,PackedStringArray())
		if return_menu and get_tree().root.has_meta(RETURN_SOLO_META):get_tree().root.remove_meta(RETURN_SOLO_META)
		var error:=switch_scene_args(args)
		if not error.is_empty():
			lan_exit_pending=false
			if is_instance_valid(sleep_count_label):sleep_count_label.visible=sleep_count_state.x>0 and sleep_count_state.y>0
			hit_text=error
		return
	get_tree().quit()

# Host-side plausibility check for a transient cosmetic pose. The player's
# existing capsule and movement rules are deliberately unchanged.
func lan_crouch_pose_valid(pos: Vector3) -> bool:
	if not pos.is_finite() or terrain_generation==0: return false
	ensure_dynamic_tree(sector_at(Vector3i(floori(pos.x),0,floori(pos.z))))
	return has_edge_support(pos) and not in_water(pos+Vector3(0,.15,0)) and not ladder_near_position(pos)

func lan_capture_profile() -> Dictionary:
	_reconcile_hotbar()
	var pos: Vector3=player.position
	if not pos.is_finite() or pos.y<=-40.0 or pos.y>=80.0: pos=safe_spawn()
	var slots: Array=[]
	for i in range(6):
		var kind:=slot_items[i]
		slots.append(kind if kind==AIR or kind in LAN_SESSION.ITEMS else LAN_SESSION.DEFAULT_SLOTS[i])
	var inventory: Array=[]
	for kind: int in LAN_SESSION.ITEMS:
		if stock(kind)>0: inventory.append([kind,stock(kind)])
	var report:Dictionary={"pose":[pos.x,pos.y,pos.z,player.rotation.y,look_pitch],"health":clampi(health,1,100),"oxygen":oxygen,"drown_timer":drown_timer,"hunger":hunger,"starving_timer":starving_timer,"slots":slots,"hotbar_amounts":slot_amounts.duplicate(),"selected":clampi(selected,1,6),"inventory":inventory,"crouching":lan_crouching,"bed_spawn":saved_bed_spawn(),"shield_block":shield_is_held()}
	for cell:Vector3i in lan_blocked_candidates.duplicate():
		if block_at(cell) in [AIR,WATER,TORCH] or not LAN_SESSION.player_body_box(pos).intersects(AABB(Vector3(cell),Vector3.ONE)):
			lan_blocked_candidates.erase(cell)
	lan_blocked_placement=lan_blocked_candidates[0] if not lan_blocked_candidates.is_empty() else Vector3i(0,-999,0)
	if lan_blocked_placement.y!=-999: report["blocked_placement"]=lan_blocked_placement
	return report

func lan_apply_tools(rows: Array) -> void:
	club_durability.clear()
	sword_durability.clear()
	for kind: int in LAN_SESSION.STORE.TOOL_IDS: tool_durability.erase(kind)
	for row in rows:
		if row is Array and row.size()==2 and int(row[0]) in LAN_SESSION.STORE.TOOL_IDS and row[1] is Array:
			var uses: Array=LAN_SESSION.STORE.tools_from_rows([row])[int(row[0])]
			if int(row[0])==ITEM_CLUB:
				for use in uses: club_durability.append(int(use))
			elif int(row[0])==ITEM_WOOD_SWORD:
				for use in uses:sword_durability.append(int(use))
			else: tool_durability[int(row[0])]=uses
	hud_update()
	if inventory_open:
		if active_storage_kind in [CHEST,FURNACE]: refresh_storage_panel()
		else: refresh_inventory()

func lan_apply_inventory(rows:Array,layout_slots:Array=[],layout_amounts:Array=[],layout_bag:Array=[])->void:
	hotbar_syncing=true
	var inv: Dictionary={}
	for row in rows:
		if row is Array and row.size()==2: inv[int(row[0])]=int(row[1])
	for kind: int in LAN_SESSION.ITEMS:
		if kind in LAN_SESSION.STORE.TOOL_IDS:
			# The host sends exact wear rows immediately after an inventory
			# change. Match its authoritative count *before* reconciling cells,
			# otherwise an obsolete local count can move a surviving tool to a
			# phantom bag cell. No quantity or wear is granted by the guest.
			var uses:=equipment_items(kind)
			var count:=clampi(int(inv.get(kind,0)),0,LAN_SESSION.STORE.MAX_TOOL_STACK)
			if uses.size()!=count:_queue_recipe_book_availability()
			while uses.size()>count:uses.pop_back()
			while uses.size()<count:uses.append(LAN_SESSION.STORE.tool_max(kind))
		else:change_stock(kind,int(inv.get(kind,0))-stock(kind))
	if layout_slots.size()==6 and layout_amounts.size()==6:
		slot_items.assign(layout_slots)
		slot_amounts.assign(layout_amounts)
	backpack_slots=BAG_LAYOUT.reconcile(LAN_SESSION.STORE.hotbar_backpack(inv,slot_items,slot_amounts),layout_bag)
	hotbar_syncing=false
	_reconcile_hotbar()
	hud_update()
	if inventory_open:
		if active_storage_kind in [CHEST,FURNACE]: refresh_storage_panel()
		else: refresh_inventory()

func lan_apply_wolf_armor(rows:Array)->void:
	if not EQUIP.valid(rows):return
	worn_armor=EQUIP.as_dict(rows)
	hud_update()
	if inventory_open:refresh_inventory()

func lan_clear_player_contact()->void:
	lan_contact_target=Vector3.ZERO
	lan_contact_velocity=Vector3.ZERO
	lan_contact_ttl=0.0

func lan_set_player_contact(push:Vector3)->void:
	if not lan_mode or not push.is_finite() or absf(push.y)>.001 or push.length()>LAN_CONTACT_PUSH_MAX+.01 or lan_sleeping:return
	lan_contact_target=push
	lan_contact_ttl=.28

# Never reposition or teleport the body: the same swept CharacterBody
# movement applies this small horizontal authority impulse against terrain.
func lan_player_contact_velocity(base:Vector3,dt:float,cautious:bool,combat:bool=false)->Vector3:
	if not lan_mode:return base
	lan_contact_ttl=maxf(0.0,lan_contact_ttl-dt)
	if lan_contact_ttl<=0.0:lan_contact_target=Vector3.ZERO
	lan_contact_velocity=lan_contact_velocity.move_toward(lan_contact_target,maxf(dt,0.0)*10.0)
	if combat or sleep_phase!=0:return base
	var force:=lan_contact_velocity
	if force.length_squared()<.0025:return base
	# Cancel only inward input into the contacted player; lateral and outward
	# movement remain available, so there is no permanent hard lock.
	var outward:=force.normalized()
	var horizontal:=Vector3(base.x,0,base.z)
	var inward:=horizontal.dot(outward)
	if inward<0.0:horizontal-=outward*inward
	horizontal+=force
	var next:=Vector3(horizontal.x,base.y,horizontal.z)
	return safe_edge_velocity(player.position,next,dt) if cautious else next

func lan_restore_profile(record: Dictionary) -> void:
	lan_clear_player_contact()
	player.collision_mask=1|LAN_PLAYER_BODY_LAYER
	lan_sleeping=false
	clear_sleep_presentation()
	restore_bed_spawn(record.get("bed_spawn",[]))
	lan_crouching=false
	lan_last_clear_position=Vector3.INF
	lan_blocked_placement=Vector3i(0,-999,0)
	lan_blocked_candidates.clear()
	var pose: Array=record["pose"]
	var pos:=Vector3(float(pose[0]),float(pose[1]),float(pose[2]))
	ensure_dynamic_tree(sector_at(Vector3i(floori(pos.x),0,floori(pos.z))))
	if not position_is_clear(pos): pos=safe_spawn()
	player.position=pos
	ensure_near(player.position)
	player.velocity=Vector3.ZERO
	player.rotation.y=float(pose[3])
	look_pitch=clampf(float(pose[4]),-1.52,1.52)
	camera.rotation.x=look_pitch
	fall_tracking=false
	edge_anchor=false
	health=clampi(int(record["health"]),1,100)
	regeneration_timer=-HUNGER_RULES.DAMAGE_DELAY
	oxygen=clampf(float(record.get("oxygen",100.0)),0.0,100.0)
	drown_timer=clampf(float(record.get("drown_timer",0.0)),0.0,.999999)
	hunger=clampf(float(record.get("hunger",100.0)),0.0,100.0)
	starving_timer=clampf(float(record.get("starving_timer",0.0)),0.0,4.999999)
	selected=clampi(int(record["selected"]),1,6)
	var layout:=LAN_SESSION.STORE.physical_layout(LAN_SESSION.STORE.inventory_from_rows(record["inventory"]),record["slots"],record.get("hotbar_amounts",[]),record.get("backpack_slots",[]))
	hotbar_syncing=true
	lan_apply_tools(record.get("tools",[]))
	lan_apply_inventory(record["inventory"],layout["slots"],layout["amounts"],layout["bag_rows"])
	lan_apply_wolf_armor(record.get("wolf_armor",[]))
	update_health()

func lan_craft_result(ok: bool,kind: int,amount: int) -> void:
	# Compatibility for direct one-craft callers.
	if ok: _craft_consume_reservations(1)
	hit_text="LAN: fabricou %s × %d" % [item_name(kind),amount] if ok else "LAN: receita recusada pelo anfitrião."
	if inventory_open: refresh_inventory()
	hud_update()

func lan_craft_batch_result(ok:bool,kind:int,amount:int,batches:int,rows:Array,slots:Array=[],amounts:Array=[],debits:Array=[],bag_rows:Array=[],bag_debits:Array=[])->void:
	if ok:
		for row:Array in bag_debits:
			if craft_bag_reserved.has(int(row[0])):craft_bag_reserved[int(row[0])][1]=maxi(0,int(craft_bag_reserved[int(row[0])][1])-int(row[2]))
		for row:Array in debits:
			var slot:=int(row[0])
			if craft_hotbar_reserved.has(slot):craft_hotbar_reserved[slot][1]=maxi(0,int(craft_hotbar_reserved[slot][1])-int(row[2]))
		_craft_consume_reservations(batches)
	lan_apply_inventory(rows,slots,amounts,bag_rows)
	hit_text="LAN: fabricou %s × %d" % [item_name(kind),amount] if ok else "LAN: receita recusada pelo anfitrião."
	if is_instance_valid(recipe_book_panel) and recipe_book_panel.visible: recipe_feedback.text=hit_text
	hud_update()

func lan_set_oxygen(air: float) -> void:
	oxygen=clampf(air,0.0,100.0)
	if is_instance_valid(hotbar): hotbar.call("set_survival",ceili(hunger),ceili(oxygen))

func lan_set_hunger(food: float) -> void:
	hunger=clampf(food,0.0,100.0)
	if is_instance_valid(hotbar): hotbar.call("set_survival",ceili(hunger),ceili(oxygen))

# Host already computed the health, survival values and respawn. Never apply damage a second time.
func lan_survival_event(hp: int,amount: int,dead: bool,spawn: Vector3,reason: String,air: float,food: float) -> void:
	health=clampi(hp,1,100)
	if amount>0:
		play_game_sfx("pain")
		hit_flash=.55
		if is_instance_valid(hotbar): hotbar.call("flash_damage",amount)
		hit_text="%s: %d" % [reason,amount]
	elif reason=="Alimento": hit_text="LAN: alimento recuperou fome."
	elif reason=="Ensopado":hit_text="Comeu o ensopado; gamela devolvida."
	elif reason=="Gamela sem espaço":hit_text="Sem espaço para guardar a gamela. Libere um espaço."
	elif reason=="Regeneração": hit_text="Vida se recuperando."
	if dead:
		lan_crouching=false
		reset_survival()
		player_knockback_timer=0.0
		player_knockback=Vector3.ZERO
		lan_clear_player_contact()
		player.position=spawn
		ensure_near(player.position)
		player.velocity=Vector3.ZERO
		fall_tracking=false
		edge_anchor=false
		var personal_spawn:=bed_safe_position(bed_respawn)
		if personal_spawn.is_finite() and spawn.distance_to(personal_spawn)<.5: hit_text="Você renasceu na cama."
		else: hit_text="Você morreu de fome e voltou ao nascimento." if reason=="Fome" else ("Você morreu afogado e voltou ao nascimento." if reason=="Afogamento" else ("Você sufocou e voltou ao nascimento." if reason=="Sufocamento" else "Você foi derrotado e voltou ao nascimento."))
	update_health()
	lan_set_hunger(food)
	lan_set_oxygen(air)

func lan_set_health(hp: int) -> void:
	health=clampi(hp,1,100)
	update_health()
	hit_text="Vida se recuperando."

func lan_render_crops() -> void:
	for p: Vector3i in crop_nodes.keys():
		if not crop_growth.has(p) or not chunks.has(sector_at(p)) or int(crop_nodes[p].get_meta("crop_seed_visual",-1))!=int(crop_kinds.get(p,ITEM_SEED)): remove_crop_node(p)
	for p: Vector3i in crop_growth:
		if not chunks.has(sector_at(p)): continue
		if not crop_nodes.has(p):
			var node:=MeshInstance3D.new()
			var visual_seed:=int(crop_kinds.get(p,ITEM_SEED))
			node.mesh=crop_visual_mesh(visual_seed,float(crop_growth[p]))
			node.set_meta("crop_seed_visual",visual_seed)
			node.material_override=crop_material
			node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(node)
			node.position=Vector3(p)+Vector3(.5,.02-(1.0-FARMLAND_HEIGHT if solid_at(p+Vector3i.DOWN)==FARMLAND else 0.0),.5)
			var selection:=StaticBody3D.new()
			selection.collision_layer=4
			selection.collision_mask=0
			selection.set_meta("crop_cell",p)
			var hitbox:=CollisionShape3D.new()
			var shape:=BoxShape3D.new()
			shape.size=Vector3(.56,.68 if int(crop_kinds.get(p,ITEM_SEED))==ITEM_WHEAT_SEED else .38,.56)
			hitbox.shape=shape
			hitbox.position.y=shape.size.y*.5
			selection.add_child(hitbox)
			node.add_child(selection)
			crop_nodes[p]=node
		var visual:=crop_visual_mesh(int(crop_kinds.get(p,ITEM_SEED)),float(crop_growth[p]))
		if crop_nodes[p].mesh!=visual: crop_nodes[p].mesh=visual
		crop_nodes[p].scale=Vector3.ONE*(.40+.60*float(crop_growth[p])/40.0)

func install_update() -> void:
	if lan_mode:
		updater.call("abort_install","Saia da sessão LAN antes de atualizar.")
		return
	if not front_menu_only and not save_lab():
		updater.call("abort_install","Não foi possível salvar o laboratório. Atualização cancelada.")
		return
	if updater.call("launch_installer"):
		get_tree().quit()

func player_pose_for_save() -> Array:
	if not is_instance_valid(player): return []
	var pos:=creative_landing(player.position) if creative_mode else player.position
	if not pos.is_finite() or pos.y<=MIN_Y or pos.y>MAX_Y+8: return []
	return [pos.x,pos.y,pos.z,player.rotation.y,look_pitch]

# Used only after a newly committed LAN block intersects the local body.
# A short, horizontal correction may cross the new block, never old walls.
func lan_escape_path_clear(from:Vector3,to:Vector3,allowed:Array) -> bool:
	var steps:=maxi(1,ceili(from.distance_to(to)*8.0))
	for i in range(steps+1):
		var pos:=from.lerp(to,float(i)/float(steps))
		var a:=LAN_SESSION.player_body_box(pos)
		for x in range(floori(a.position.x+.001),floori(a.end.x-.001)+1):
			for z in range(floori(a.position.z+.001),floori(a.end.z-.001)+1):
				for y in range(floori(a.position.y+.001),floori(a.end.y-.001)+1):
					var cell:=Vector3i(x,y,z)
					if cell not in allowed and solid_at(cell) not in [AIR,TORCH]: return false
	return true

func lan_find_overlap_escape(pos:Vector3,cells:Array,prior:Vector3=Vector3.INF) -> Vector3:
	if not pos.is_finite(): return Vector3.INF
	var overlaps:Array[Vector3i]=[]
	for cell:Vector3i in cells:
		if LAN_SESSION.player_body_box(pos).intersects(AABB(Vector3(cell),Vector3.ONE)): overlaps.append(cell)
	if overlaps.is_empty(): return pos
	# Exact edges, not a grid teleport. A recent genuine prior clear pose is preferred.
	var candidates:Array[Vector3]=[]
	if prior.is_finite() and absf(prior.y-pos.y)<=.10: candidates.append(Vector3(prior.x,pos.y,prior.z))
	var xs:Array[float]=[pos.x]
	var zs:Array[float]=[pos.z]
	for cell:Vector3i in overlaps:
		xs.append(float(cell.x)-.33); xs.append(float(cell.x)+1.33)
		zs.append(float(cell.z)-.33); zs.append(float(cell.z)+1.33)
	var choices:Array[Vector3]=[]
	for x:float in xs:
		for z:float in zs:
			var candidate:=Vector3(x,pos.y,z)
			if candidate.distance_to(pos)>.001 and candidate.distance_to(pos)<=1.25: choices.append(candidate)
	choices.sort_custom(func(a:Vector3,b:Vector3): return a.distance_squared_to(pos)<b.distance_squared_to(pos))
	candidates.append_array(choices)
	for candidate:Vector3 in candidates:
		if candidate.distance_to(pos)>1.25: continue
		ensure_dynamic_tree(sector_at(Vector3i(floori(candidate.x),0,floori(candidate.z))))
		if position_is_clear(candidate) and lan_escape_path_clear(pos,candidate,overlaps): return candidate
	return Vector3.INF

func lan_resolve_new_blocks(cells:Array,can_rollback:bool=false) -> void:
	if not lan_mode or not is_instance_valid(player): return
	var original:=player.position
	var overlaps:Array[Vector3i]=[]
	for cell:Vector3i in cells:
		if LAN_SESSION.player_body_box(original).intersects(AABB(Vector3(cell),Vector3.ONE)): overlaps.append(cell)
	if overlaps.is_empty(): return
	var prior:=lan_last_clear_position if Time.get_ticks_msec()-lan_last_clear_ms<=350 else Vector3.INF
	var candidate:=lan_find_overlap_escape(original,overlaps,prior)
	if candidate.is_finite():
		player.position=candidate
		# No vertical boost, no fall-damage reset, no item or world edits.
		player.velocity.x=0.0
		player.velocity.z=0.0
		edge_anchor=false
		edge_safe_valid=false
		lan_last_clear_position=candidate
		lan_last_clear_ms=Time.get_ticks_msec()
		lan_blocked_placement=Vector3i(0,-999,0)
		lan_blocked_candidates.clear()
		hit_text="LAN: espaço protegido; jogador afastado do bloco."
	elif can_rollback:
		for cell:Vector3i in overlaps:
			if cell not in lan_blocked_candidates and lan_blocked_candidates.size()<8: lan_blocked_candidates.append(cell)
		lan_blocked_placement=lan_blocked_candidates[0] if not lan_blocked_candidates.is_empty() else Vector3i(0,-999,0)
		hit_text="LAN: bloco prendeu jogador; conferindo com anfitrião. /spawn se necessário."
	else:
		hit_text="LAN: jogador preso; use T e /spawn para sair."

func lan_clear_blocked_placement(cell:Vector3i) -> void:
	if cell not in lan_blocked_candidates: return
	lan_blocked_candidates.erase(cell)
	lan_blocked_placement=lan_blocked_candidates[0] if not lan_blocked_candidates.is_empty() else Vector3i(0,-999,0)
	if lan_blocked_candidates.is_empty():
		hit_text="LAN: bloco devolvido; passagem liberada."
	else:
		lan_resolve_new_blocks(lan_blocked_candidates.duplicate(),true)

func position_is_clear(pos: Vector3) -> bool:
	if not pos.is_finite() or pos.x<MIN_X+.3 or pos.x>MAX_X-.3 or pos.z<MIN_Z+.3 or pos.z>MAX_Z-.3 or pos.y<=MIN_Y or pos.y>MAX_Y+8: return false
	if terrain_generation in [11,12] and pos.y+1.6>=MAX_Y:return false
	for x in range(floori(pos.x-.29),floori(pos.x+.29)+1):
		for z in range(floori(pos.z-.29),floori(pos.z+.29)+1):
			for y in range(floori(pos.y+.06),floori(pos.y+1.60)+1):
				var kind:=solid_at(Vector3i(x,y,z))
				if kind==FARMLAND and pos.y>=float(y)+FARMLAND_HEIGHT-.04:continue
				if kind==WOOD_SLAB and pos.y>=float(y)+.46:continue
				if kind==WOOD_STAIRS and pos.y>=float(y)+.46:
					var cell:=Vector3i(x,y,z)
					var turn:=float(int(structure_orientation.get(cell,0)))*PI*.5
					var point:Vector3=(pos-Vector3(cell)-Vector3(.5,0,.5)).rotated(Vector3.UP,-turn)+Vector3(.5,0,.5)
					if point.z+.29<=.52:continue
				if kind not in [AIR,TORCH]: return false
	return true

func restored_player_position() -> Vector3:
	if not saved_player_position.is_finite(): return safe_spawn()
	if position_is_clear(saved_player_position): return saved_player_position
	for radius in range(3):
		for dy in range(4):
			for x in range(-radius,radius+1):
				for z in range(-radius,radius+1):
					var candidate:=saved_player_position+Vector3(x,dy,z)
					if position_is_clear(candidate): return candidate
	return safe_spawn()

func save_lab() -> bool:
	if front_menu_only:return true
	if not performance_logger.enabled or lan_mode:return _perf_save_lab()
	var started:=Time.get_ticks_usec()
	var ok:=_perf_save_lab()
	performance_logger.record_work("solo_save",Time.get_ticks_usec()-started)
	return ok

func _perf_save_lab() -> bool:
	_reconcile_hotbar()
	if lan_mode: return not is_instance_valid(lan) or bool(lan.call("save_now"))
	if not solo_save_compatible or (world_biomes and not biome_save_compatible): return false
	var entries: Array = []
	for p: Vector3i in changes:
		entries.append([p.x,p.y,p.z,changes[p]])
	var suppressed: Array = []
	for pos: Vector2i in suppressed_trees:
		suppressed.append([pos.x,pos.y])
	var fruits: Array=[]
	for id: int in apple_drops:
		var pos: Vector3=apple_drops[id]
		fruits.append([id,pos.x,pos.y,pos.z,drop_kinds.get(id,ITEM_APPLE),drop_lifetime.get(id,300.0),drop_amount(id),drop_batches.get(id,[]),drop_club_durability.get(id,0),drop_pickup_delay.get(id,0.0)])
	var plants:Array=[]
	for p:Vector3i in plantings:
		var row:Array=[p.x,p.y,p.z,plantings[p]]
		if sapling_species.has(p):row.append(sapling_species[p])
		plants.append(row)
	var planted:Array=[]
	for pos:Vector2i in planted_origins:
		var row:Array=[pos.x,planted_origins[pos],pos.y]
		if planted_canopies.has(pos):row.append(TREE_LOOT.encode_canopy(planted_canopies[pos]))
		if planted_species.has(pos):
			if row.size()==3:row.append([])
			row.append(planted_species[pos])
		planted.append(row)
	var water_sources: Array=[]
	for p: Vector3i in custom_water_sources: water_sources.append([p.x,p.y,p.z])
	var removed_sources: Array=[]
	for p: Vector3i in removed_water_sources: removed_sources.append([p.x,p.y,p.z])
	var chests: Array=[]
	var chest_layout_rows:Array=[]
	for p:Vector3i in chest_contents:
		chests.append([p.x,p.y,p.z,chest_contents[p]])
		chest_layout_rows.append([p.x,p.y,p.z,chest_slots_at(p)])
	var furnaces: Array=[]
	for p: Vector3i in furnace_states:
		furnaces.append([p.x,p.y,p.z,furnace_states[p]])
	var orientations: Array=[]
	for p: Vector3i in structure_orientation:
		orientations.append([p.x,p.y,p.z,structure_orientation[p]])
	var crops: Array=[]
	for p: Vector3i in crop_growth: crops.append([p.x,p.y,p.z,crop_growth[p],int(crop_kinds.get(p,ITEM_SEED))])
	var signs:Array=[]
	for p:Vector3i in sign_texts: signs.append([p.x,p.y,p.z,str(sign_texts[p])])
	var payload: Dictionary={"sapling_sites":lan_tree_sapling_rows(),"signs":signs,"edits":entries,"suppressed_trees":suppressed,"counts":[grass_count,dirt_count,stone_count,wood_count,leaf_count,apple_count,sapling_count,plank_count,stick_count,bucket_count,water_bucket_count,workbench_count],"coal_ore_count":coal_ore_count,"iron_ore_count":iron_ore_count,"iron_ingot_count":iron_ingot_count,"seed_count":seed_count,"carrot_count":carrot_count,"farm_stock":farm_stock,"rabbit_hide_count":rabbit_hide_count,"wolf_hide_count":wolf_hide_count,"crops":crops,"health":health,"hunger":hunger,"oxygen":oxygen,"drown_timer":drown_timer,"starving_timer":starving_timer,"apples":fruits,"slots":slot_items,"hotbar_amounts":slot_amounts,"backpack_slots":backpack_slots,"selected":selected,"plantings":plants,"planted":planted,"day_clock":day_clock,"command_history":command_history,"player_pose":player_pose_for_save(),"water_sources":water_sources,"removed_water_sources":removed_sources,"club_durability":club_durability,"sword_durability":sword_durability,"tool_durability":tool_durability,"structure_counts":structure_counts,"structure_orientation":orientations,"chest_contents":chests,"chest_slot_layouts":chest_layout_rows,"furnace_states":furnaces,"charcoal_count":charcoal_count,"arrow_count":arrow_count,"worn_armor":worn_armor,"bed_spawn":saved_bed_spawn()}
	payload["removed_grass_tufts"]=grass_tuft_rows()
	payload["rabbit_families"]=mob_manager.family_rows() if is_instance_valid(mob_manager) else pending_rabbit_rows
	if world_biomes:
		payload["world_profile"]="biomes-v1"
		payload["mission_index"]=mission_index
	if terrain_generation in [2,5,6,7,8,9,10,11,12]: payload["terrain_generation"]=terrain_generation
	if terrain_generation in [5,6,7,8,9,10,11,12]:
		payload["terrain_seed"]=terrain_seed
		payload["world_profile"]=SEEDS.world_tag(terrain_generation)
	var saved:=SOLO_STORE.write_atomic(active_save_path(),payload,world_biomes,terrain_generation,variant_seed())
	if saved: solo_save_notice=""
	return saved

func load_lab(force_headless: bool=false) -> void:
	if lan_mode: return
	if DisplayServer.get_name()=="headless" and not force_headless: return
	var recovery:=SOLO_STORE.recover(active_save_path(),world_biomes,terrain_generation,variant_seed())
	if not bool(recovery.get("ok",false)):
		solo_save_compatible=false
		if world_biomes: biome_save_compatible=false
		solo_save_notice="Save ilegível: gravação bloqueada para preservar os arquivos."
		return
	if not bool(recovery.get("exists",false)): return
	var data: Dictionary=recovery["data"]
	lan_load_tree_sapling_rows(data.get("sapling_sites",[]))
	load_grass_tuft_rows(data.get("removed_grass_tufts",[]))
	pending_rabbit_rows=data.get("rabbit_families",[])
	if is_instance_valid(mob_manager):mob_manager.load_family(pending_rabbit_rows)
	if recovery.get("source","")!=active_save_path(): solo_save_notice="Mundo recuperado de uma cópia de segurança."
	if world_biomes:
		if data.get("world_profile","")!=(SEEDS.world_tag(terrain_generation) if terrain_generation in [5,6,7,8,9,10,11,12] else "biomes-v1"):
			biome_save_compatible=false
			return
		mission_index=clampi(int(data.get("mission_index",0)),0,BIOME_MISSIONS.size())
	day_clock=fposmod(float(data.get("day_clock",0.0)),DAY_SECONDS+NIGHT_SECONDS)
	var pose: Variant=data.get("player_pose",[])
	if pose is Array and pose.size()==5:
		var pos:=Vector3(float(pose[0]),float(pose[1]),float(pose[2]))
		if pos.is_finite() and absf(pos.x)<MAX_X and absf(pos.z)<MAX_Z and pos.y>MIN_Y and pos.y<=MAX_Y+8:
			saved_player_position=pos
			saved_player_yaw=float(pose[3]) if is_finite(float(pose[3])) else 0.0
			saved_player_pitch=clampf(float(pose[4]),-1.52,1.52) if is_finite(float(pose[4])) else 0.0
	arrow_count=maxi(0,int(data.get("arrow_count",0)))
	worn_armor.clear()
	var saved_armor: Variant=data.get("worn_armor",{})
	if saved_armor is Dictionary:
		for key in saved_armor:
			var kind:=int(key)
			if kind in ALL_ARMOR_ITEMS and int(saved_armor[key])>0: worn_armor[kind]=clampi(int(saved_armor[key]),1,tool_max(kind))
	tool_durability.clear()
	sword_durability.clear()
	club_durability.clear()
	var saved_tools: Variant=data.get("tool_durability",{})
	if saved_tools is Dictionary:
		for key in saved_tools:
			var kind:=int(key)
			if (kind not in NEW_TOOLS and kind not in BUCKET_ITEMS) or not saved_tools[key] is Array: continue
			for durability in saved_tools[key]:
				if int(durability)>0: grant_tool(kind,int(durability))
	for durability in data.get("sword_durability",[]):
		if int(durability)>0: sword_durability.append(clampi(int(durability),1,30))
	for durability in data.get("club_durability",[]):
		if int(durability)>0: club_durability.append(clampi(int(durability),1,CLUB_MAX_DURABILITY))
	var stored_commands: Variant=data.get("command_history",[])
	if stored_commands is Array:
		for line in stored_commands:
			if line is String: remember_command(line)
	var entries: Variant = data.get("edits",[])
	if entries is Array:
		for row in entries:
			if not row is Array or row.size()!=4: continue
			var p := Vector3i(int(row[0]),int(row[1]),int(row[2]))
			var kind := int(row[3])
			if p.x>=MIN_X and p.x<MAX_X and p.z>=MIN_Z and p.z<MAX_Z and p.y>MIN_Y and p.y<=MAX_Y and kind in [AIR,GRASS,DIRT,FARMLAND,STONE,WOOD,LEAVES,PLANKS,WORKBENCH,DOOR,DOOR_OPEN,RABBIT_RUG,WINDOW_DOOR,WINDOW_DOOR_OPEN,WINDOW_DOOR_TOP,WINDOW_DOOR_TOP_OPEN,WOOD_FENCE,WOOD_GATE,WOOD_GATE_OPEN,WOOD_LADDER,CHEST,FURNACE,TORCH,DOOR_TOP,DOOR_TOP_OPEN,WOOD_STAIRS,COAL_ORE,IRON_ORE,BED,BED_HEAD,BED_LEATHER,BED_LEATHER_HEAD,SAND,GLASS,HAY_BLOCK,WOOD_SLAB,WOOD_ROOF,WOOD_SIGN]+SPECIES.EXTRA_BLOCKS:
				changes[p]=kind
				if kind==TORCH: torch_cells[p]=true
	charcoal_count=maxi(0,int(data.get("charcoal_count",0)))
	for row in data.get("chest_contents",[]):
		if not row is Array or row.size()!=4 or not row[3] is Dictionary: continue
		var cell:=Vector3i(int(row[0]),int(row[1]),int(row[2]))
		if int(changes.get(cell,AIR))!=CHEST: continue
		var items: Dictionary={}
		for key in row[3]:
			var kind:=int(key)
			var entry: Variant=row[3][key]
			if kind not in inventory_kinds() or not entry is Array or entry.size()!=2: continue
			var count:=clampi(int(entry[0]),0,LAN_SESSION.STORE.CHEST_SAVE_MAX_SLOTS*64)
			var uses: Array=[]
			if durable_item(kind) and entry[1] is Array:
				var maximum:=CLUB_MAX_DURABILITY if kind==ITEM_CLUB else (30 if kind==ITEM_WOOD_SWORD else tool_max(kind))
				for value in entry[1]:
					if int(value)>0 and uses.size()<count: uses.append(clampi(int(value),1,maximum))
				if kind in [ITEM_BUCKET,ITEM_WATER_BUCKET] and entry[1].is_empty():
					for _i in range(count): uses.append(tool_max(kind)) # legacy chest buckets
				count=uses.size()
			elif durable_item(kind): count=0
			if count>0: items[kind]=[count,uses]
		if not items.is_empty(): chest_contents[cell]=items
	chest_slot_layouts.clear()
	for row in data.get("chest_slot_layouts",[]):
		if row is Array and row.size()==4 and row[3] is Array:
			var cell:=Vector3i(int(row[0]),int(row[1]),int(row[2]))
			if chest_contents.has(cell):chest_slot_layouts[cell]=CHEST_LAYOUT.reconcile(chest_contents[cell],row[3])
	for row in data.get("furnace_states",[]):
		if not row is Array or row.size()!=4 or not row[3] is Dictionary: continue
		var cell:=Vector3i(int(row[0]),int(row[1]),int(row[2]))
		if int(changes.get(cell,AIR))!=FURNACE: continue
		var state:=FURNACE_QUEUE.from_save(row[3])
		if not state.is_empty(): furnace_states[cell]=state
	var orientations: Variant=data.get("structure_orientation",[])
	if orientations is Array:
		for row in orientations:
			if row is Array and row.size()==4:
				var cell:=Vector3i(int(row[0]),int(row[1]),int(row[2]))
				if int(changes.get(cell,AIR)) in STRUCTURE_BLOCKS: structure_orientation[cell]=int(row[3]) if int(changes.get(cell,AIR))==CHEST and TORCH_RULES.chest_orientation_valid(int(row[3])) else clampi(int(row[3]),0,8 if int(changes.get(cell,AIR)) in [TORCH,WOOD_SIGN] else (7 if int(changes.get(cell,AIR))==WOOD_ROOF else 3))
	for row in data.get("signs",[]):
		if row is Array and row.size()==4:
			var cell:=Vector3i(int(row[0]),int(row[1]),int(row[2]))
			if int(changes.get(cell,AIR))==WOOD_SIGN: _apply_sign_text(cell,LAN_SESSION.STORE.clean_sign(str(row[3])))
	restore_bed_spawn(data.get("bed_spawn",[]))
	var saved_structures: Variant=data.get("structure_counts",{})
	if saved_structures is Dictionary:
		for key in saved_structures:
			var kind:=int(key)
			if kind in STRUCTURE_ITEMS+SPECIES.EXTRA_ITEMS: structure_counts[kind]=maxi(0,int(saved_structures[key]))
	for row in data.get("water_sources",[]):
		if row is Array and row.size()==3:
			var p:=Vector3i(int(row[0]),int(row[1]),int(row[2]))
			if p.y>MIN_Y and p.y<=MAX_Y and p.x>=MIN_X and p.x<MAX_X and p.z>=MIN_Z and p.z<MAX_Z and custom_water_sources.size()<32: custom_water_sources[p]=true
	for row in data.get("removed_water_sources",[]):
		if row is Array and row.size()==3:
			var p:=Vector3i(int(row[0]),int(row[1]),int(row[2]))
			if (natural_water_source_cell(p) if terrain_generation in [6,7,8,9,10,11,12] else (p.y==0 and Vector2(p.x-POND.x,p.z-POND.y).length()<4.8)):removed_water_sources[p]=true
	var excluded: Variant = data.get("suppressed_trees",[])
	if excluded is Array:
		for row in excluded:
			if row is Array and row.size()==2:
				suppressed_trees[Vector2i(int(row[0]),int(row[1]))]=true
	health=clampi(int(data.get("health",100)),1,100)
	seed_count=maxi(0,int(data.get("seed_count",0)))
	carrot_count=maxi(0,int(data.get("carrot_count",0)))
	rabbit_hide_count=clampi(int(data.get("rabbit_hide_count",0)),0,LAN_SESSION.STORE.MAX_STOCK)
	wolf_hide_count=clampi(int(data.get("wolf_hide_count",0)),0,LAN_SESSION.STORE.MAX_STOCK)
	var saved_farm: Variant=data.get("farm_stock",{})
	if saved_farm is Dictionary:
		for kind: int in NEW_FARM_ITEMS: farm_stock[kind]=maxi(0,int(saved_farm.get(str(kind),saved_farm.get(kind,0))))
	for row in data.get("crops",[]):
		if row is Array and row.size() in [4,5] and crop_growth.size()<256:
			var crop_cell:=Vector3i(int(row[0]),int(row[1]),int(row[2]))
			var seed:=int(row[4]) if row.size()==5 else ITEM_SEED
			if seed in CROP_SEEDS and absi(crop_cell.x)<MAX_X and absi(crop_cell.z)<MAX_Z and crop_cell.y>MIN_Y and crop_cell.y<MAX_Y:
				crop_growth[crop_cell]=clampf(float(row[3]),0.0,40.0)
				crop_kinds[crop_cell]=seed
	coal_ore_count=maxi(0,int(data.get("coal_ore_count",0)))
	iron_ore_count=maxi(0,int(data.get("iron_ore_count",0)))
	iron_ingot_count=maxi(0,int(data.get("iron_ingot_count",0)))
	hunger=clampf(float(data.get("hunger",100.0)),0.0,100.0)
	oxygen=clampf(float(data.get("oxygen",100.0)),0.0,100.0)
	drown_timer=clampf(float(data.get("drown_timer",0.0)),0.0,.999999)
	starving_timer=clampf(float(data.get("starving_timer",0.0)),0.0,4.999999)
	selected=clampi(int(data.get("selected",1)),1,6)
	var counts: Variant = data.get("counts",[])
	if counts is Array and counts.size()>=3:
		grass_count=maxi(0,int(counts[0]))
		dirt_count=maxi(0,int(counts[1]))
		stone_count=maxi(0,int(counts[2]))
		if counts.size()>=5:
			wood_count=maxi(0,int(counts[3]))
			leaf_count=maxi(0,int(counts[4]))
		if counts.size()>=6: apple_count=maxi(0,int(counts[5]))
		if counts.size()>=7: sapling_count=maxi(0,int(counts[6]))
		if counts.size()>=8: plank_count=maxi(0,int(counts[7]))
		if counts.size()>=9: stick_count=maxi(0,int(counts[8]))
		if counts.size()>=10 and not saved_tools.has(str(ITEM_BUCKET)) and not saved_tools.has(ITEM_BUCKET): bucket_count=maxi(0,int(counts[9]))
		if counts.size()>=11 and not saved_tools.has(str(ITEM_WATER_BUCKET)) and not saved_tools.has(ITEM_WATER_BUCKET): water_bucket_count=maxi(0,int(counts[10]))
		if counts.size()>=12: workbench_count=maxi(0,int(counts[11]))
	var saved_slots: Variant=data.get("slots",[])
	if saved_slots is Array and saved_slots.size()==6:
		for i in range(6):
			if not TORCH_RULES.whole(saved_slots[i],0,TORCH_RULES.MAX_ITEM_KIND): continue
			var kind:=int(saved_slots[i])
			if kind in [AIR,GRASS,DIRT,STONE,WOOD,LEAVES,ITEM_APPLE,ITEM_SAPLING,PLANKS,ITEM_STICK,ITEM_BUCKET,ITEM_WATER_BUCKET,ITEM_IRON_BUCKET,ITEM_IRON_WATER_BUCKET,ITEM_CLUB,WORKBENCH,ITEM_WOOD_SWORD,ITEM_WOOD_PICK,ITEM_STONE_PICK,ITEM_IRON_PICK,ITEM_WOOD_AXE,ITEM_STONE_AXE,ITEM_WOOD_SHOVEL,ITEM_STONE_SHOVEL,ITEM_STONE_SWORD,DOOR,WINDOW_DOOR,RABBIT_RUG,WOOD_FENCE,WOOD_GATE,WOOD_LADDER,CHEST,FURNACE,TORCH,WOOD_STAIRS,ITEM_CHARCOAL,COAL_ORE,IRON_ORE,ITEM_SEED,ITEM_CARROT,ITEM_IRON_INGOT,BED,BED_LEATHER,ITEM_HELMET,ITEM_CHESTPLATE,ITEM_LEGGINGS,ITEM_BOOTS,ITEM_SHIELD,ITEM_BOW,ITEM_ARROW,SAND,GLASS,WOOD_SLAB,WOOD_ROOF,WOOD_SIGN,ITEM_WHEAT_SEED,ITEM_WHEAT,ITEM_POTATO_SEED,ITEM_POTATO,ITEM_BREAD,HAY_BLOCK,ITEM_RABBIT_HIDE,ITEM_WOLF_HIDE,ITEM_WOOD_BOWL,ITEM_VEGETABLE_STEW]+WOLF_ARMOR_ITEMS+[ITEM_WOOD_HOE]+SPECIES.EXTRA_ITEMS: slot_items[i]=kind
	backpack_slots=data.get("backpack_slots",[]).duplicate(true) if data.get("backpack_slots",[]) is Array else []
	if data.get("hotbar_amounts",[]) is Array and data.get("hotbar_amounts",[]).size()==6:
		slot_amounts.assign(data["hotbar_amounts"])
		_reconcile_hotbar()
	else:_reconcile_hotbar(true)
	var plants: Variant=data.get("plantings",[])
	if plants is Array:
		for row in plants:
			if row is Array and row.size() in [4,5]:
				var cell:=Vector3i(int(row[0]),int(row[1]),int(row[2]))
				plantings[cell]=maxf(0,float(row[3]))
				if row.size()==5:sapling_species[cell]=int(row[4])
	var planted: Variant=data.get("planted",[])
	if planted is Array:
		for row in planted:
			if row is Array and row.size() in [3,4,5]:
				var origin:=Vector2i(int(row[0]),int(row[2]))
				planted_origins[origin]=int(row[1])
				if row.size()>=4:planted_canopies[origin]=TREE_LOOT.decode_canopy(row[3])
				if row.size()==5:planted_species[origin]=int(row[4])
	var fruits: Variant=data.get("apples",[])
	if fruits is Array:
		for row in fruits:
			if row is Array and row.size()>=4:
				var id:=int(row[0])
				var pos:=Vector3(float(row[1]),float(row[2]),float(row[3]))
				if id>0 and pos.is_finite():
					apple_drops[id]=pos
					drop_kinds[id]=int(row[4]) if row.size()>=5 and int(row[4]) in [GRASS,DIRT,STONE,WOOD,LEAVES,ITEM_APPLE,ITEM_SAPLING,PLANKS,ITEM_STICK,ITEM_BUCKET,ITEM_WATER_BUCKET,ITEM_IRON_BUCKET,ITEM_IRON_WATER_BUCKET,ITEM_CLUB,WORKBENCH,ITEM_WOOD_SWORD,ITEM_WOOD_PICK,ITEM_STONE_PICK,ITEM_IRON_PICK,ITEM_WOOD_AXE,ITEM_STONE_AXE,ITEM_WOOD_SHOVEL,ITEM_STONE_SHOVEL,ITEM_STONE_SWORD,DOOR,WINDOW_DOOR,RABBIT_RUG,WOOD_FENCE,WOOD_GATE,WOOD_LADDER,CHEST,FURNACE,TORCH,WOOD_STAIRS,ITEM_CHARCOAL,COAL_ORE,IRON_ORE,ITEM_SEED,ITEM_CARROT,ITEM_IRON_INGOT,BED,BED_LEATHER,ITEM_HELMET,ITEM_CHESTPLATE,ITEM_LEGGINGS,ITEM_BOOTS,ITEM_SHIELD,ITEM_BOW,ITEM_ARROW,SAND,GLASS,WOOD_SLAB,WOOD_ROOF,WOOD_SIGN,ITEM_WHEAT_SEED,ITEM_WHEAT,ITEM_POTATO_SEED,ITEM_POTATO,ITEM_BREAD,HAY_BLOCK,ITEM_RABBIT_HIDE,ITEM_WOLF_HIDE,ITEM_WOOD_BOWL,ITEM_VEGETABLE_STEW]+WOLF_ARMOR_ITEMS+[ITEM_WOOD_HOE]+SPECIES.EXTRA_ITEMS else ITEM_APPLE
					drop_lifetime[id]=clampf(float(row[5]),0.0,300.0) if row.size()>=6 else 300.0
					if row.size()>=10 and float(row[9])>0.0: drop_pickup_delay[id]=clampf(float(row[9]),0.0,2.0)
					drop_amounts[id]=maxi(1,int(row[6])) if row.size()>=7 else 1
					if row.size()>=8 and row[7] is Array and not row[7].is_empty(): drop_batches[id]=row[7]
					if int(drop_kinds[id]) in NEW_TOOLS or int(drop_kinds[id]) in BUCKET_ITEMS:
						drop_club_durability[id]=clampi(int(row[8]),1,tool_max(int(drop_kinds[id]))) if row.size()>=9 and int(row[8])>0 else tool_max(int(drop_kinds[id]))
					if int(drop_kinds[id]) in [ITEM_CLUB,ITEM_WOOD_SWORD]: drop_club_durability[id]=clampi(int(row[8]),1,30 if int(drop_kinds[id])==ITEM_WOOD_SWORD else CLUB_MAX_DURABILITY) if row.size()>=9 else 20
					next_apple_id=maxi(next_apple_id,id+1)

func _notification(what: int) -> void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and is_instance_valid(player):
		_reset_craft_gesture()
		cancel_mining()
		Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	if what==NOTIFICATION_WM_CLOSE_REQUEST and (is_instance_valid(player) or front_menu_only):
		if lan_mode: call_deferred("leave_lan_session",false)
		else: call_deferred("_save_and_quit")

func _ready() -> void:
	game_sfx=GAME_SFX.new()
	game_sfx.name="GameSFX"
	add_child(game_sfx)
	view_distance_radius=GRAPHICS_PREFS.load_radius()
	var lan_args:=OS.get_cmdline_user_args()
	var switched_world:=get_tree().root.has_meta(BOOT_ARGS_META)
	if switched_world:
		lan_args=get_tree().root.get_meta(BOOT_ARGS_META)
		get_tree().root.remove_meta(BOOT_ARGS_META)
	session_boot_args=lan_args.duplicate()
	if "--perf-log" in lan_args or get_tree().root.has_meta("reino_perf_enabled"):
		if performance_logger.start():get_tree().root.set_meta("reino_perf_enabled",true)
	var explicit_world:=false
	for arg:String in lan_args:
		if arg in ["--world-inferno","--world-inferno-v2"] or arg.begins_with("--world-seed") or arg.begins_with("--lan-") or arg in ["--classico","--biomas","--biomes","--cavernas-v2"]:explicit_world=true
	if "--main-menu" in lan_args or (startup_front_menu and not explicit_world):
		start_front_menu()
		return
	lan_mode=lan_args.size()>=2 and lan_args[0] in ["--lan-host","--lan-host-cavernas","--lan-host-biomas","--lan-host-vilas","--lan-host-seed","--lan-host-seed-v2","--lan-host-seed-v3","--lan-host-seed-v4","--lan-host-seed-v5","--lan-host-seed-v6","--lan-host-inferno","--lan-host-inferno-v2","--lan-join"]
	var pending_guest: bool=lan_mode and lan_args[0]=="--lan-join"
	var seeded_host:=lan_mode and lan_args[0] in ["--lan-host-seed","--lan-host-seed-v2","--lan-host-seed-v3","--lan-host-seed-v4","--lan-host-seed-v5","--lan-host-seed-v6","--lan-host-inferno","--lan-host-inferno-v2"]
	var seeded_solo:=not lan_mode and ("--world-seed" in lan_args or "--world-seed-v2" in lan_args or "--world-seed-v3" in lan_args or "--world-seed-v4" in lan_args or "--world-seed-v5" in lan_args or "--world-seed-v6" in lan_args or "--world-inferno" in lan_args or "--world-inferno-v2" in lan_args)
	var seed_profile:=SEEDS.INFERNO_NEW_PROFILE if "--world-inferno-v2" in lan_args or "--lan-host-inferno-v2" in lan_args else SEEDS.INFERNO_PROFILE if "--world-inferno" in lan_args or "--lan-host-inferno" in lan_args else (10 if "--world-seed-v6" in lan_args or "--lan-host-seed-v6" in lan_args else (9 if "--world-seed-v5" in lan_args or "--lan-host-seed-v5" in lan_args else (8 if "--world-seed-v4" in lan_args or "--lan-host-seed-v4" in lan_args else (7 if "--world-seed-v3" in lan_args or "--lan-host-seed-v3" in lan_args else (6 if "--world-seed-v2" in lan_args or "--lan-host-seed-v2" in lan_args else 5)))))
	terrain_generation=0 if pending_guest else (seed_profile if seeded_host or seeded_solo else (4 if lan_mode and lan_args[0]=="--lan-host-vilas" else (3 if lan_mode and lan_args[0]=="--lan-host-biomas" else (2 if (lan_mode and lan_args[0]=="--lan-host-cavernas") or (not lan_mode and "--cavernas-v2" in lan_args) else 1))))
	terrain_seed=0
	if seeded_host or seeded_solo:
		var seed_index:=2 if seeded_host else lan_args.find(SEEDS.solo_arg(seed_profile))+1
		terrain_seed=SEEDS.parse(lan_args[seed_index]) if lan_args.size()>seed_index else 0
		if not SEEDS.valid(terrain_seed):
			printerr("Semente inválida, nenhum mundo aberto ou salvo.")
			get_tree().quit(2)
			return
	get_tree().auto_accept_quit=false
	world_biomes=terrain_generation in [3,4,5,6,7,8,9,10,SEEDS.INFERNO_PROFILE,SEEDS.INFERNO_NEW_PROFILE] or (not lan_mode and terrain_generation==1 and ("--biomas" in lan_args or "--biomes" in lan_args))
	prepare_biome_water()
	get_window().title = "Reino Goblin 0.1.116"
	material.vertex_color_use_as_albedo=true
	material.albedo_texture=make_texture()
	glass_material.albedo_texture=make_glass_texture()
	glass_material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	glass_material.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
	glass_material.cull_mode=BaseMaterial3D.CULL_DISABLED
	glass_material.roughness=.7
	material.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
	prepare_dropped_blocks()
	load_lab(switched_world)
	if not lan_mode: sand_resume_edits()
	apple_material.roughness=.70
	sprout_mesh=make_sprout_mesh()
	for stage in range(4):
		carrot_stage_meshes.append(make_carrot_crop_mesh(stage))
		potato_stage_meshes.append(make_potato_crop_mesh(stage))
		wheat_stage_meshes.append(make_wheat_crop_mesh(stage))
	crop_mesh=carrot_stage_meshes[3]
	crop_variant_meshes[ITEM_SEED]=crop_mesh
	crop_variant_meshes[ITEM_WHEAT_SEED]=wheat_stage_meshes[3]
	crop_variant_meshes[ITEM_POTATO_SEED]=potato_stage_meshes[3]
	grass_tuft_material.vertex_color_use_as_albedo=true
	grass_tuft_material.shading_mode=BaseMaterial3D.SHADING_MODE_PER_PIXEL
	grass_tuft_material.roughness=1.0
	grass_tuft_material.metallic_specular=0.0
	grass_tuft_material.cull_mode=BaseMaterial3D.CULL_DISABLED
	crop_material.vertex_color_use_as_albedo=true
	crop_material.shading_mode=BaseMaterial3D.SHADING_MODE_PER_PIXEL
	crop_material.roughness=1.0
	crop_material.metallic_specular=0.0
	crop_material.cull_mode=BaseMaterial3D.CULL_DISABLED
	sprout_material.vertex_color_use_as_albedo=true
	sprout_material.shading_mode=BaseMaterial3D.SHADING_MODE_PER_PIXEL
	sprout_material.roughness=1.0
	sprout_material.metallic_specular=0.0
	sprout_material.cull_mode=BaseMaterial3D.CULL_DISABLED
	if not pending_guest:
		make_trees()
		recompute_water({},true)
		for p: Vector3i in changes.keys(): grass_after_edit(p)
	var water_shader := Shader.new()
	water_shader.code = """
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never;
varying vec3 water_pos;
void vertex() { water_pos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment() {
    float w=sin(water_pos.x*2.8+water_pos.z*1.7+TIME*1.1)+sin(water_pos.z*3.1-water_pos.x*1.4-TIME*.8);
    float ripple=smoothstep(.4,1.8,w);
    ALBEDO=mix(vec3(.13,.40,.65),vec3(.32,.67,.80),ripple*.55);
    ALPHA=.66+ripple*.08;
    ROUGHNESS=.35;
}
"""
	water_material.shader=water_shader
	prepare_lava_material()
	material.roughness=1.0
	var environment := Environment.new()
	day_environment=environment
	environment.background_mode=Environment.BG_COLOR
	environment.background_color=Color("#9bbcc5")
	environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color=Color("#d6e5d9")
	environment.ambient_light_energy=.75
	environment.fog_enabled=true
	environment.fog_light_color=environment.background_color
	environment.fog_mode=Environment.FOG_MODE_DEPTH
	environment.fog_density=1.0
	environment.fog_depth_begin=36.0
	environment.fog_depth_end=48.0
	environment.fog_depth_curve=1.0
	var world := WorldEnvironment.new()
	world.environment=environment
	add_child(world)
	var sun := DirectionalLight3D.new()
	day_sun=sun
	sun.rotation_degrees=Vector3(-50,-35,0)
	sun.shadow_enabled=false
	add_child(sun)
	apply_daylight()
	if not pending_guest:
		var initial_sector:=sector_at(Vector3i(floori(saved_player_position.x),0,floori(saved_player_position.z))) if saved_player_position.is_finite() else Vector2i.ZERO
		refresh_stream(initial_sector)
		if view_distance_radius==STREAM_RADIUS or lan_mode:
			# A LAN host must keep the original authority-ready startup path.
			while not stream_queue.is_empty():
				var key: Vector2i=stream_queue.pop_front()
				build_sector(key)
		else:
			# Lower presets finish the collision neighborhood before control, then
			# stream all the same outer simulation sectors with the local budget.
			for key:Vector2i in stream_queue.duplicate():
				if sector_distance_from(key,initial_sector)<=1:build_sector(key)
	player=CharacterBody3D.new()
	player.name="Player"
	var collision := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius=.30
	shape.height=1.65
	collision.shape=shape
	collision.position.y=.825
	player.add_child(collision)
	camera=Camera3D.new()
	camera.position.y=1.52
	camera.current=true
	camera.far=96.0
	player.add_child(camera)
	add_child(player)
	apply_local_view_distance()
	prepare_mining_feedback()
	if pending_guest:
		# No provisional geometry, physics or spawn from the wrong cave map.
		player.position=Vector3(0,2,0)
	else:
		player.position=restored_player_position()
		ensure_near(player.position)
		player.rotation.y=saved_player_yaw
		look_pitch=saved_player_pitch
		camera.rotation.x=look_pitch
		setup_goblin()
		if lan_mode:
			goblin.visible=false
			goblin.collision_layer=0
			goblin.collision_mask=0
	mob_manager=CREATURES.new()
	add_child(mob_manager)
	mob_manager.call("bind_world",self)
	mob_manager.load_family(pending_rabbit_rows)
	pending_rabbit_rows.clear()
	var canvas := CanvasLayer.new()
	add_child(canvas)
	water_overlay=ColorRect.new()
	canvas.add_child(water_overlay)
	water_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	water_overlay.mouse_filter=Control.MOUSE_FILTER_IGNORE
	water_overlay.color=Color(.04,.24,.45,0)
	void_overlay=ColorRect.new()
	canvas.add_child(void_overlay)
	void_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	void_overlay.mouse_filter=Control.MOUSE_FILTER_IGNORE
	void_overlay.color=Color(.55,.04,.04,0)
	sleep_overlay=ColorRect.new()
	sleep_overlay.name="SleepView"
	sleep_overlay.mouse_filter=Control.MOUSE_FILTER_IGNORE
	sleep_overlay.z_index=100
	canvas.add_child(sleep_overlay)
	sleep_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sleep_overlay.color=Color(0,0,0,0)
	sleep_overlay.hide()
	# Separate, noninteractive status just above the hotbar. The sleep fade
	# (z=100) still covers this label at full black.
	sleep_count_label=Label.new()
	sleep_count_label.name="SleepingCount"
	canvas.add_child(sleep_count_label)
	sleep_count_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	sleep_count_label.offset_left=-122
	sleep_count_label.offset_right=122
	sleep_count_label.offset_top=-213
	sleep_count_label.offset_bottom=-173
	sleep_count_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	sleep_count_label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	sleep_count_label.mouse_filter=Control.MOUSE_FILTER_IGNORE
	sleep_count_label.add_theme_font_size_override("font_size",24)
	sleep_count_label.add_theme_color_override("font_color",Color("#fff3cb"))
	sleep_count_label.add_theme_color_override("font_outline_color",Color.BLACK)
	sleep_count_label.add_theme_constant_override("outline_size",7)
	sleep_count_label.hide()
	hud=Label.new()
	hud.position=Vector2(15,12)
	hud.add_theme_font_size_override("font_size",20)
	hud.add_theme_color_override("font_outline_color",Color.BLACK)
	hud.add_theme_constant_override("outline_size",6)
	canvas.add_child(hud)
	var cross := Label.new()
	cross.text="+"
	cross.add_theme_font_size_override("font_size",28)
	cross.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	canvas.add_child(cross)
	local_camera_view=LOCAL_CAMERA_VIEW.new()
	add_child(local_camera_view)
	local_camera_view.bind(self,camera,cross)
	make_menu(canvas)
	make_sign_editor()
	updater=UPDATER.new()
	add_child(updater)
	updater.connect("status_changed",on_update_state)
	updater.connect("install_ready",install_update)
	on_update_state(updater.get_state())
	if not OS.has_feature("headless"):
		Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	hud_update()
	if lan_mode:
		lan=LAN_SESSION.new()
		lan.name="LAN"
		add_child(lan)
		var lan_name: String=load_player_name()
		if lan_args.size()>=3 and lan_args[0]=="--lan-join" and lan_args[2].begins_with("nome="): lan_name=lan_args[2].substr(5)
		var hosting: bool=lan_args[0] in ["--lan-host","--lan-host-cavernas","--lan-host-biomas","--lan-host-vilas","--lan-host-seed","--lan-host-seed-v2","--lan-host-seed-v3","--lan-host-seed-v4","--lan-host-seed-v5","--lan-host-seed-v6","--lan-host-inferno","--lan-host-inferno-v2"]
		var host_path: String=SEEDS.path_for(terrain_seed,true,terrain_generation) if hosting and terrain_generation in [5,6,7,8,9,10,SEEDS.INFERNO_PROFILE,SEEDS.INFERNO_NEW_PROFILE] else (LAN_SESSION.HOST_VILLAGES_SAVE if hosting and terrain_generation==4 else (LAN_SESSION.HOST_BIOMES_SAVE if hosting and terrain_generation==3 else (LAN_SESSION.HOST_CAVERN_SAVE if hosting and terrain_generation==2 else LAN_SESSION.HOST_SAVE)))
		var started:bool=lan.call("start",self,hosting,lan_args[1],"pvp" in lan_args.slice(2),host_path,LAN_SESSION.DEVICE_SAVE,lan_name,terrain_generation if hosting else 1,terrain_seed if hosting and terrain_generation in [5,6,7,8,9,10,SEEDS.INFERNO_PROFILE,SEEDS.INFERNO_NEW_PROFILE] else 0)
		if not started and not hosting: lan.call("_mark_guest_disconnected",str(lan.get("status")).trim_prefix("LAN: "))
		if started and hosting:
			update_menu_subtitle()
			refresh_active_lan_title()
		hud_update()

func movement_speed(running: bool) -> float:
	return RUN_SPEED if running else WALK_SPEED

func has_support(pos: Vector3) -> bool:
	var p := Vector3i(floori(pos.x),floori(pos.y-.08),floori(pos.z))
	return solid_at(p) not in [AIR,TORCH]

func has_edge_support(pos: Vector3) -> bool:
	if has_support(pos): return true
	for n: Vector3 in [Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD,Vector3.BACK,Vector3(-1,0,-1),Vector3(-1,0,1),Vector3(1,0,-1),Vector3(1,0,1)]:
		if has_support(pos+n.normalized()*.17): return true
	return false

func edge_lean_for(pos: Vector3,preferred: Vector3) -> Vector3:
	var dir := Vector3(preferred.x,0,preferred.z).normalized()
	if dir.length_squared()>.001 and not has_support(pos+dir*.32):
		return dir*.32
	var best:=Vector3.ZERO
	var best_dot:=-2.0
	for n: Vector3 in [Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD,Vector3.BACK]:
		if not has_support(pos+n*.32) and n.dot(dir)>best_dot:
			best=n
			best_dot=n.dot(dir)
	return best*.32

func safe_edge_velocity(pos: Vector3,velocity: Vector3,dt: float) -> Vector3:
	var horizontal := Vector3(velocity.x,0,velocity.z)
	if has_edge_support(pos+horizontal*dt): return velocity
	if has_edge_support(pos+Vector3(velocity.x*dt,0,0)):
		return Vector3(velocity.x,velocity.y,0)
	if has_edge_support(pos+Vector3(0,0,velocity.z*dt)):
		return Vector3(0,velocity.y,velocity.z)
	return Vector3(0,velocity.y,0)

func crossed_water(from: Vector3,to: Vector3) -> bool:
	if to.y>=from.y: return false
	var steps := clampi(ceili(from.distance_to(to)*4.0),1,128)
	for i in range(steps+1):
		var p := from.lerp(to,float(i)/float(steps))+Vector3(0,.035,0)
		if in_water(p): return true
	return false

func swim_vertical_target(rising: bool,fast_dive: bool) -> float:
	if rising: return 2.8
	return -4.0 if fast_dive else -2.0

# Near a real bank, keep rising after the feet break the water surface.
# The swim/air transition otherwise loses upward thrust while the capsule is
# still blocked by the bank. No position snap or general air jump.
func shallow_water_jump(pos: Vector3) -> bool:
	var cell:=Vector3i(floori(pos.x),floori(pos.y+.15),floori(pos.z))
	return block_at(cell)==WATER and block_at(cell+Vector3i.UP)!=WATER and surface_height(cell)<=.65

func swim_shore_lip(pos: Vector3,direction: Vector3) -> float:
	if direction.length_squared()<.01: return -INF
	var water:=Vector3i(floori(pos.x),floori(pos.y+.15),floori(pos.z))
	for offset in range(3):
		var w:=water+Vector3i.DOWN*offset
		if block_at(w)!=WATER: continue
		if block_at(w+Vector3i.UP)==WATER: return -INF # rise normally in deep water
		var surface:=float(w.y)+surface_height(w)
		if pos.y<surface-.95 or pos.y>surface+1.19: return -INF
		var ahead:=pos+Vector3(direction.x,0,direction.z).normalized()*.60
		var cell:=Vector3i(floori(ahead.x),w.y,floori(ahead.z))
		if cell.x==w.x and cell.z==w.z: return -INF
		for y in range(floori(surface+1.12)-1,w.y-1,-1):
			cell.y=y
			var top:=float(y)+1.0
			if pos.y>top+.10 or top<surface-.10: continue
			var center:=Vector3(cell)+Vector3(.5,.99,.5)
			if not suffocation_solid_point(center): continue
			var landing:=center+Vector3.UP*.045
			if not position_is_clear(landing) or in_water(landing+Vector3.UP*.15): continue
			return top
		return -INF
	return -INF

func goblin_ground(cell: Vector3i) -> bool:
	return solid_at(cell)!=AIR and block_at(cell+Vector3i.UP) in [AIR,RABBIT_RUG] and block_at(cell+Vector3i.UP*2) in [AIR,RABBIT_RUG]

func goblin_spawn_players() -> Array[Vector3]:
	var out:Array[Vector3]=[]
	if is_instance_valid(player):out.append(player.position)
	if lan_mode and is_instance_valid(lan) and lan.hosting:
		# Include every accepted peer, even those beyond the host-loaded sectors.
		for id:int in lan.positions:
			if id!=1 and lan.participants.has(id):
				var pos:Vector3=lan.positions[id]
				if pos.is_finite():out.append(pos)
	return out

func goblin_spawn_safety() -> Dictionary:
	# One snapshot per search (at most once per 5s with no candidate).
	# Actual placed torches protect even when their visual light is culled.
	var torches:Dictionary={}
	var built:Dictionary={}
	for p:Vector3i in torch_cells:
		if block_at(p)!=TORCH:continue
		var key:=sector_at(p)
		if not torches.has(key):torches[key]=[]
		torches[key].append(Vector3(p)+Vector3(.5,.5,.5))
	for p:Vector3i in changes:
		if int(changes[p]) in [AIR,TORCH]:continue
		var column:=Vector2i(p.x,p.z)
		if not built.has(column):built[column]=[]
		built[column].append(p.y)
	for key:Vector2i in dynamic_camps:
		for p:Vector3i in dynamic_camps[key]:
			if block_at(p)==AIR:continue
			var column:=Vector2i(p.x,p.z)
			if not built.has(column):built[column]=[]
			built[column].append(p.y)
	# Optional future profile 4 emits villages from a pure per-sector overlay,
	# not dynamic_camps. Its roads/yards/houses count as constructions too.
	if terrain_generation in [4,5,6,7,8,9,10] and has_method("village_sector_blocks"):
		for key:Vector2i in chunks:
			var generated:Dictionary=call("village_sector_blocks",key)
			for p:Vector3i in generated:
				if block_at(p)==AIR:continue
				var column:=Vector2i(p.x,p.z)
				if not built.has(column):built[column]=[]
				built[column].append(p.y)
	return {"torches":torches,"built":built}

func goblin_spawn_column_built(built:Dictionary,column:Vector2i,ground_y:int) -> bool:
	for y in built.get(column,[]):
		if absi(int(y)-ground_y)<=4:return true
	return false

func goblin_spawn_near_build(cell:Vector3i,built:Dictionary) -> bool:
	if built.is_empty():return false
	var center:=Vector2i(cell.x,cell.z)
	for dx in range(-GOBLIN_SPAWN_BUILD_RADIUS,GOBLIN_SPAWN_BUILD_RADIUS+1):
		for dz in range(-GOBLIN_SPAWN_BUILD_RADIUS,GOBLIN_SPAWN_BUILD_RADIUS+1):
			if dx*dx+dz*dz>GOBLIN_SPAWN_BUILD_RADIUS*GOBLIN_SPAWN_BUILD_RADIUS:continue
			if goblin_spawn_column_built(built,center+Vector2i(dx,dz),cell.y):return true
	# Open-roof fenced yards are also protected when a constructed
	# perimeter is detected in all four cardinal directions.
	var sides:=0
	for d:Vector2i in [Vector2i.RIGHT,Vector2i.LEFT,Vector2i.UP,Vector2i.DOWN]:
		for distance in range(GOBLIN_SPAWN_BUILD_RADIUS+1,GOBLIN_SPAWN_FENCE_SCAN+1):
			if goblin_spawn_column_built(built,center+d*distance,cell.y):
				sides+=1
				break
	return sides==4

func goblin_spawn_near_torch(pos:Vector3,torches:Dictionary) -> bool:
	if torches.is_empty():return false
	var key:=sector_at(Vector3i(floori(pos.x),floori(pos.y),floori(pos.z)))
	for x in range(-1,2):
		for z in range(-1,2):
			for torch:Vector3 in torches.get(key+Vector2i(x,z),[]):
				if torch.distance_squared_to(pos+Vector3.UP*.8)<=GOBLIN_SPAWN_TORCH_RADIUS*GOBLIN_SPAWN_TORCH_RADIUS:return true
	return false

func goblin_spawn_candidate(cell:Vector3i,players:Array[Vector3],safety:Dictionary) -> bool:
	if not chunks.has(sector_at(cell)) or cell.y+3>MAX_Y:return false
	var pos:=Vector3(cell)+Vector3(.5,1.04,.5)
	for p:Vector3 in players:
		var flat:=Vector2(pos.x-p.x,pos.z-p.z)
		if flat.length_squared()<GOBLIN_SPAWN_MIN_DISTANCE*GOBLIN_SPAWN_MIN_DISTANCE:return false
	# Only natural surface, clear sky, no cave, roof, placed floor or water.
	if changes.has(cell) or solid_at(cell) not in [GRASS,DIRT,STONE,SAND] or not goblin_ground(cell):return false
	if not position_is_clear(pos):return false
	if not inferno_active():
		for y in range(cell.y+1,MAX_Y+1):
			if block_at(Vector3i(cell.x,y,cell.z))!=AIR:return false
	if goblin_spawn_near_torch(pos,safety["torches"]) or goblin_spawn_near_build(cell,safety["built"]):return false
	for d:Vector3i in [Vector3i.RIGHT,Vector3i.LEFT,Vector3i.FORWARD,Vector3i.BACK]:
		var near:=cell+d
		near.y=height_at(near.x,near.z)
		if chunks.has(sector_at(near)) and absi(near.y-cell.y)<=1 and goblin_ground(near):return true
	return false

# Choose world coordinates from currently resident collision sectors, not
# rings around a player. The safety filter later excludes every participant.
func goblin_region_candidates(sequence:int) -> Array[Vector2i]:
	var sectors:Array[Vector2i]=[]
	for key:Vector2i in chunks: sectors.append(key)
	sectors.sort_custom(func(a:Vector2i,b:Vector2i):return hash(Vector3i(a.x,a.y,sequence))<hash(Vector3i(b.x,b.y,sequence)))
	var points:Array[Vector2i]=[]
	# Interleave sectors; sample multiple columns without loading extra chunks.
	for attempt in range(8):
		for key:Vector2i in sectors:
			var salt:=hash(Vector3i(key.x,key.y,sequence*11+attempt))
			points.append(key*SIZE+Vector2i(posmod(salt,SIZE),posmod(salt>>8,SIZE)))
	return points

func goblin_spawn() -> Vector3:
	var players:=goblin_spawn_players()
	goblin_spawn_origin=Vector3.INF
	goblin_spawn_sequence+=1
	if players.is_empty() or chunks.is_empty():return Vector3.INF
	var safety:=goblin_spawn_safety()
	for point:Vector2i in goblin_region_candidates(goblin_spawn_sequence):
		var cell:=Vector3i(point.x,height_at(point.x,point.y),point.y)
		if goblin_spawn_candidate(cell,players,safety):
			return Vector3(cell)+Vector3(.5,1.04,.5)
	return Vector3.INF # never spawn close to a player or inside a base

func goblin_respawn_delay() -> float:
	if inferno_active():return 72.0
	# Choose once, at death/retirement; sunrise, sunset or /dia /noite
	# never changes a pending cooldown or instantly creates a new actor.
	var cycle:=fposmod(day_clock,DAY_SECONDS+NIGHT_SECONDS)
	return GOBLIN_DAY_RESPAWN_SECONDS if cycle<DAY_SECONDS else GOBLIN_NIGHT_RESPAWN_SECONDS

func goblin_wait_for_spawn(seconds:float) -> void:
	goblin_waiting_spawn=true
	goblin_spawn_retry=maxf(0.0,seconds)
	goblin.visible=false
	goblin.collision_layer=0
	goblin.collision_mask=0
	goblin.velocity=Vector3.ZERO
	goblin_attack_pending=false
	goblin_attack_flash=0.0
	goblin_chasing=false
	goblin_prey_id=-1
	reset_goblin_route_memory()

func inferno_active()->bool:
	return terrain_generation in [11,12]

func goblin_display_name()->String:
	return "Goblin esqueleto" if inferno_active() else "Goblin"

func setup_goblin() -> void:
	goblin=CharacterBody3D.new()
	goblin.name="GoblinEsqueleto" if inferno_active() else "GoblinTeste"
	goblin.set_meta("lan_mob_id",0)
	goblin.collision_layer=2
	goblin.collision_mask=1
	var collider:=CollisionShape3D.new()
	var capsule:=CapsuleShape3D.new()
	capsule.radius=.29
	capsule.height=1.62
	collider.shape=capsule
	collider.position.y=.81
	goblin.add_child(collider)
	var model: Node3D=INFERNO_MOBS.skeleton() if inferno_active() else GOBLIN_MODEL.instantiate()
	goblin_model=model
	goblin.add_child(model)
	var palette:=StandardMaterial3D.new()
	goblin_palette=palette
	palette.vertex_color_use_as_albedo=true
	palette.albedo_color=Color.WHITE
	palette.roughness=.78
	palette.rim_enabled=true
	palette.rim=.12
	palette.rim_tint=.15
	palette.cull_mode=BaseMaterial3D.CULL_DISABLED
	for child in model.find_children("*","MeshInstance3D",true,false):
		var mesh_node:=child as MeshInstance3D
		mesh_node.material_override=palette
	goblin_head=model.find_child("Cabeca_girar",true,false) as Node3D
	# Preserve the signature pointed ears while reducing head width and excess depth.
	if is_instance_valid(goblin_head): goblin_head.scale=Vector3(.78,.94,.92)
	for suffix in ["E","D"]:
		goblin_arms.append(model.find_child("Braco_"+suffix,true,false) as Node3D)
		goblin_legs.append(model.find_child("Perna_"+suffix,true,false) as Node3D)
		goblin_elbows.append(model.find_child("Cotovelo_"+suffix,true,false) as Node3D)
		goblin_knees.append(model.find_child("Joelho_"+suffix,true,false) as Node3D)
	for i in range(2):
		# Bring the shoulders a little closer to the torso and tuck the upper arms.
		var side: float=-1.0 if i==0 else 1.0
		if is_instance_valid(goblin_arms[i]):
			goblin_arms[i].position.x=side*.295
			goblin_arms[i].rotation.z=-side*.09
			goblin_arms[i].scale=Vector3(.96,1.035,.96)
	if is_instance_valid(goblin_elbows[1]):
		var club:=MeshInstance3D.new()
		club.name="Porrete" # Model visual attached to the right forearm.
		var wood_mesh:=CylinderMesh.new()
		wood_mesh.top_radius=.10
		wood_mesh.bottom_radius=.034
		wood_mesh.height=.64
		wood_mesh.radial_segments=7
		wood_mesh.rings=1
		club.mesh=wood_mesh
		var wood_mat:=StandardMaterial3D.new()
		wood_mat.albedo_color=Color("#795332")
		wood_mat.roughness=1.0
		club.material_override=wood_mat
		club.position=Vector3(.03,-.25,.26)
		club.rotation.x=PI/2.0
		goblin_elbows[1].add_child(club)
		var rounded_tip:=MeshInstance3D.new()
		rounded_tip.name="PorretePonta"
		var tip_mesh:=SphereMesh.new()
		tip_mesh.radius=.109
		tip_mesh.height=.21
		tip_mesh.radial_segments=10
		tip_mesh.rings=4
		rounded_tip.mesh=tip_mesh
		rounded_tip.material_override=wood_mat
		rounded_tip.position.y=.30
		club.add_child(rounded_tip)
	add_child(goblin)
	# Guests instantiate a hidden representation only; host chooses the
	# first destination after authoritative participant list is available.
	if lan_mode:goblin_wait_for_spawn(0.0)
	else:goblin_reset()

func goblin_reset(target:Vector3=Vector3.INF) -> bool:
	if target.is_finite():goblin_spawn_origin=Vector3.INF
	var pos:=target if target.is_finite() else goblin_spawn()
	if not pos.is_finite():
		goblin_wait_for_spawn(GOBLIN_SPAWN_RETRY_SECONDS)
		return false
	goblin.position=pos
	goblin_waiting_spawn=false
	goblin_spawn_retry=0.0
	goblin_target=goblin.position
	goblin.velocity=Vector3.ZERO
	goblin_rethink=0.0
	reset_goblin_route_memory()
	goblin_health=100
	goblin_lava_elapsed=0.0
	goblin_prey_id=-1
	goblin_swimming=false
	goblin_entry_timer=0.0
	goblin_exit_target=Vector3.INF
	goblin_hurt_timer=0.0
	goblin_knockback=Vector3.ZERO
	if is_instance_valid(goblin_palette): goblin_palette.emission_enabled=false
	goblin_respawn_timer=0.0
	goblin_attack_timer=1.0
	goblin_attack_pending=false
	goblin_attack_flash=0.0
	if is_instance_valid(goblin_head): goblin_head.rotation=Vector3.ZERO
	goblin.collision_layer=2
	goblin.collision_mask=1
	if is_instance_valid(goblin_model):
		goblin_model.rotation=Vector3.ZERO
		goblin_model.position=Vector3.ZERO
	goblin.visible=true
	return true

func drop_ember_charcoal(pos:Vector3)->bool:
	if not inferno_active() or not pos.is_finite():return false
	var cell:=Vector3i(floori(pos.x),floori(pos.y),floori(pos.z))
	if lan_mode:return is_instance_valid(lan) and lan.hosting and lan.spawn_ember_charcoal(cell)
	drop_mined(cell,ITEM_CHARCOAL)
	return true

func drop_rabbit_hide(pos: Vector3) -> bool:
	if not pos.is_finite(): return false
	var cell:=Vector3i(floori(pos.x),floori(pos.y),floori(pos.z))
	if lan_mode:
		return is_instance_valid(lan) and lan.hosting and lan.spawn_rabbit_hide(cell)
	drop_mined(cell,ITEM_RABBIT_HIDE)
	return true

func drop_wolf_hide(pos:Vector3)->bool:
	if not pos.is_finite():return false
	var cell:=Vector3i(floori(pos.x),floori(pos.y),floori(pos.z))
	if lan_mode:return is_instance_valid(lan) and lan.hosting and lan.spawn_wolf_hide(cell)
	drop_mined(cell,ITEM_WOLF_HIDE)
	return true

func drop_goblin_club(roll: float) -> bool:
	if roll>=.10: return false
	var p:=Vector3i(floori(goblin.position.x),floori(goblin.position.y),floori(goblin.position.z))
	if lan_mode:
		return is_instance_valid(lan) and lan.hosting and lan.spawn_mob_club(p,randi_range(10,35))
	var id:=next_apple_id
	drop_item(p,ITEM_CLUB)
	drop_club_durability[id]=randi_range(10,35)
	return true

func player_attack_creature(body: Node3D) -> bool:
	if not is_instance_valid(mob_manager): return false
	var kind:=selected_material()
	var damage:=20
	if kind==ITEM_CLUB and not club_durability.is_empty(): damage=30
	elif kind==ITEM_WOOD_SWORD and not sword_durability.is_empty(): damage=25
	elif kind in NEW_TOOLS and kind not in GEAR_ITEMS and tool_remaining(kind)>0:
		damage=35 if kind==ITEM_STONE_SWORD else (25 if kind==ITEM_STONE_AXE else 20)
	if not mob_manager.call("hurt_creature",body,damage): return false
	if kind==ITEM_CLUB and not club_durability.is_empty():
		wear_tool(ITEM_CLUB)
	elif kind==ITEM_WOOD_SWORD and not sword_durability.is_empty():
		wear_tool(ITEM_WOOD_SWORD)
	elif kind in NEW_TOOLS and kind not in GEAR_ITEMS and tool_remaining(kind)>0: wear_tool(kind)
	return true

func player_attack_goblin() -> bool:
	if selected_material()==ITEM_CLUB and not club_durability.is_empty():
		if not damage_goblin(30): return false
		wear_tool(ITEM_CLUB)
		return true
	if selected_material()==ITEM_WOOD_SWORD and not sword_durability.is_empty():
		if not damage_goblin(25): return false
		wear_tool(ITEM_WOOD_SWORD)
		return true
	var tool:=selected_material()
	if tool in NEW_TOOLS and tool not in GEAR_ITEMS and tool_remaining(tool)>0:
		var damage:=35 if tool==ITEM_STONE_SWORD else (25 if tool==ITEM_STONE_AXE else 20)
		if not damage_goblin(damage): return false
		wear_tool(tool)
		return true
	return damage_goblin(20)

func damage_goblin(amount: int,source: Vector3=Vector3.INF,heat:bool=false) -> bool:
	if goblin_health<=0 or goblin_waiting_spawn or amount<=0:return false
	goblin_health=maxi(0,goblin_health-amount)
	goblin_hurt_timer=.22
	goblin_attack_pending=false
	goblin_attack_flash=0.0
	var away:=goblin.position-(source if source.is_finite() else player.position)
	away.y=0.0
	goblin_knockback=Vector3.ZERO if heat else (away.normalized()*2.8 if away.length_squared()>.001 else -goblin.basis.z*2.8)
	if is_instance_valid(goblin_palette):
		goblin_palette.emission_enabled=true
		goblin_palette.emission=Color("#e2352f")
		goblin_palette.emission_energy_multiplier=.7
	hit_text="%s: %d/100" % [goblin_display_name(),goblin_health]
	if goblin_health==0:
		goblin.visible=true
		goblin.collision_layer=0
		goblin.velocity=Vector3.ZERO
		goblin_death_cooldown=goblin_respawn_delay()
		goblin_respawn_timer=goblin_death_cooldown
		if not heat:drop_goblin_club(randf())
		hit_text=goblin_display_name()+" derrotado!"
	return true

func goblin_attack_player() -> void:
	var damage:=12 if inferno_active() else 10
	if lan_mode:
		lan_mob_damage_player(lan_goblin_target_id,damage,goblin.position,"Ataque do goblin esqueleto" if inferno_active() else "Ataque do goblin")
		return
	if health>damage:
		var away:=player.position-goblin.position
		away.y=0.0
		player_knockback=away.normalized()*3.1 if away.length_squared()>.001 else goblin.basis.z*3.1
		player_knockback_timer=.22
	apply_combat_damage(damage,goblin.position,"Ataque do goblin esqueleto" if inferno_active() else "Ataque do goblin")

func goblin_target_position() -> Vector3:
	return lan_goblin_target_pos if lan_mode and lan_goblin_target_pos.is_finite() else player.position

func goblin_live_prey(id:int) -> Dictionary:
	if not is_instance_valid(mob_manager):return {}
	var entry:Dictionary=mob_manager.creatures.get(id,{})
	if entry.is_empty() or not is_instance_valid(entry["body"]) or int(entry["hp"])<=0:return {}
	var animal:CharacterBody3D=entry["body"]
	if not chunks.has(sector_at(goblin_step_cell(animal.position))) or in_water(animal.position+Vector3.UP*.15):return {}
	return entry

func goblin_predator_position(id:int) -> Vector3:
	if goblin_health<=0 or goblin_waiting_spawn or not is_instance_valid(goblin) or id!=goblin_prey_id:return Vector3.INF
	return goblin.position

func goblin_pursuit_position()->Vector3:
	var prey:=goblin_live_prey(goblin_prey_id)
	if not prey.is_empty():return prey["body"].position
	return goblin_target_position()

func goblin_update_prey(player_distance:float)->void:
	if inferno_active():
		goblin_prey_id=-1
		return
	var chosen:=-1
	if player_distance>=GOBLIN_PLAYER_PRIORITY_RANGE and not goblin_is_wet() and not goblin_swimming and is_instance_valid(mob_manager):
		var best:=GOBLIN_PREY_RADIUS
		# Keep a selected live nearby animal through ordinary movement.
		# Avoid making a four-animal population oscillate targets every frame.
		var old:=goblin_live_prey(goblin_prey_id)
		if not old.is_empty() and goblin.position.distance_to(old["body"].position)<=GOBLIN_PREY_RADIUS+2.0:
			chosen=goblin_prey_id
		else:
			for id:int in mob_manager.creatures.keys():
				var entry:=goblin_live_prey(id)
				if entry.is_empty():continue
				var d:=goblin.position.distance_to(entry["body"].position)
				if d<best:
					best=d
					chosen=id
	if chosen==goblin_prey_id:return
	goblin_prey_id=chosen
	# A wind-up belongs to one target. It must not transfer to a new
	# target when a player approaches or the animal is killed/despawned.
	goblin_attack_pending=false
	goblin_attack_flash=0.0
	goblin_target=goblin.position
	goblin_rethink=0.0
	reset_goblin_route_memory()

func goblin_clear_pursuit_attack()->bool:
	if goblin_prey_id<0:return goblin_clear_attack()
	var prey:=goblin_live_prey(goblin_prey_id)
	if prey.is_empty() or goblin_is_wet() or goblin.position.distance_to(goblin_target_position())<GOBLIN_PLAYER_PRIORITY_RANGE:return false
	var animal:CharacterBody3D=prey["body"]
	if goblin.position.distance_to(animal.position)>1.60:return false
	var origin:=goblin.position+Vector3.UP*.82
	var end:=animal.position+Vector3.UP*(.32 if prey["species"]=="rabbit" else .48)
	if not lan_mob_clear_path(origin,end):return false
	var q:=PhysicsRayQueryParameters3D.create(origin,end,1,[goblin.get_rid(),animal.get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()

func lan_mob_clear_path(origin: Vector3,end: Vector3) -> bool:
	if not origin.is_finite() or not end.is_finite(): return false
	var count:=maxi(1,ceili(origin.distance_to(end)*10.0))
	for i in range(1,count):
		var p:=origin.lerp(end,float(i)/float(count))
		var cell:=Vector3i(floori(p.x),floori(p.y),floori(p.z))
		if solid_at(cell)!=AIR: return false
	return true

func lan_mob_damage_player(id: int,amount: int,source: Vector3,reason: String) -> void:
	if lan_mode and is_instance_valid(lan) and lan.hosting: lan.mob_damage_player(id,amount,source,reason)

func lan_advance_mobs(dt: float,targets: Dictionary) -> void:
	if not performance_logger.enabled:
		_perf_lan_advance_mobs(dt,targets)
		return
	var started:=Time.get_ticks_usec()
	_perf_lan_advance_mobs(dt,targets)
	performance_logger.record_work("mobs",Time.get_ticks_usec()-started)

func _perf_lan_advance_mobs(dt: float,targets: Dictionary) -> void:
	if not lan_mode or not is_instance_valid(lan) or not lan.hosting or targets.is_empty(): return
	if not is_instance_valid(goblin): setup_goblin()
	# advance_goblin handles loss of the collision sector by hiding and
	# waiting, never by instantly relocating next to the host.
	var nearest:=1
	var distance:=INF
	for peer: int in targets:
		var d:=goblin.position.distance_squared_to(Vector3(targets[peer]))
		if d<distance:
			distance=d
			nearest=peer
	if nearest!=lan_goblin_target_id:
		goblin_attack_pending=false
		goblin_attack_flash=0.0
		goblin_rethink=0.0
		reset_goblin_route_memory()
	lan_goblin_target_id=nearest
	lan_goblin_target_pos=targets.get(nearest,player.position)
	if not goblin_waiting_spawn:goblin.collision_mask=1
	if goblin_health>0 and not goblin_waiting_spawn:goblin.collision_layer=2
	advance_goblin(dt)
	if is_instance_valid(mob_manager): mob_manager.advance(dt,targets)

func lan_mob_occupies(cell: Vector3i) -> bool:
	if is_instance_valid(goblin) and goblin_health>0 and goblin.visible:
		if AABB(goblin.position+Vector3(-.29,.02,-.29),Vector3(.58,1.58,.58)).intersects(AABB(Vector3(cell),Vector3.ONE)): return true
	return is_instance_valid(mob_manager) and mob_manager.occupies(cell)

func lan_mob_info(id: int) -> Dictionary:
	if id==0:
		if not is_instance_valid(goblin) or goblin_health<=0 or not goblin.visible: return {}
		return {"pos":goblin.position,"height":.9,"hp":goblin_health}
	if not is_instance_valid(mob_manager) or not mob_manager.creatures.has(id): return {}
	var e: Dictionary=mob_manager.creatures[id]
	return {"pos":e["body"].position,"height":.38 if e["species"]==INFERNO_MOBS.EMBER_SPECIES else (.45 if e["species"]=="rabbit" else .7),"hp":int(e["hp"])}

func lan_mob_hit(id: int,amount: int,source: Vector3) -> bool:
	if not lan_mode or not is_instance_valid(lan) or not lan.hosting: return false
	if id==0: return damage_goblin(amount,source)
	if not is_instance_valid(mob_manager) or not mob_manager.creatures.has(id): return false
	return bool(mob_manager.hurt_creature(mob_manager.creatures[id]["body"],amount,true))

# LAN world adapters that do not simulate creatures may omit these hooks.
func lan_restore_rabbit_family(rows:Array)->void:
	if is_instance_valid(mob_manager):mob_manager.load_family(rows)
	else:pending_rabbit_rows=rows.duplicate(true)

func lan_rabbit_family_rows()->Array:
	return mob_manager.family_rows() if is_instance_valid(mob_manager) else pending_rabbit_rows.duplicate(true)

func lan_mob_rows() -> Array:
	var gob: Array=[]
	if is_instance_valid(goblin):
		var fall:=smoothstep(0.0,.65,goblin_death_cooldown-goblin_respawn_timer) if goblin_health<=0 else 0.0
		gob=[goblin.position,goblin.rotation.y,goblin_health,goblin.visible,Vector2(goblin.velocity.x,goblin.velocity.z).length()>.15,goblin_swimming,goblin_hurt_timer>0.0,goblin_attack_flash,fall]
	return [gob,mob_manager.network_rows() if is_instance_valid(mob_manager) else []]

func lan_sync_mob_rows(gob: Array,animals: Array) -> void:
	if not lan_mode or not is_instance_valid(lan) or lan.hosting: return
	var stale:=lan_mob_snapshot_age>1.2
	lan_mob_snapshot_age=0.0
	if is_instance_valid(mob_manager): mob_manager.sync_remote_rows(animals)
	if gob.size()!=9 or not gob[0] is Vector3 or not gob[0].is_finite() or not is_finite(float(gob[1])) or int(gob[2])<0 or int(gob[2])>100:
		lan_goblin_remote.clear()
		if is_instance_valid(goblin):
			goblin.visible=false
			goblin.collision_layer=0
		return
	if not is_instance_valid(goblin): setup_goblin()
	var new_life:bool=lan_goblin_remote.is_empty() or stale or (not bool(lan_goblin_remote[3]) and bool(gob[3])) or (int(lan_goblin_remote[2])<=0 and int(gob[2])>0)
	if new_life:
		# Hidden/dead mob's distant new spawn is not a 100ms dash through
		# intervening blocks. Ordinary live snapshots stay interpolated.
		goblin.position=gob[0]
		goblin.rotation.y=float(gob[1])
	goblin_waiting_spawn=false # remote representation is not an AI timer
	lan_goblin_from=goblin.position
	lan_goblin_to=gob[0]
	lan_goblin_yaw_from=goblin.rotation.y
	lan_goblin_yaw_to=float(gob[1])
	lan_goblin_pose_elapsed=0.0
	lan_goblin_remote=gob.duplicate()
	goblin_health=int(gob[2])
	goblin.collision_mask=0
	goblin_swimming=bool(gob[5])
	if is_instance_valid(goblin_palette):
		goblin_palette.emission_enabled=bool(gob[6])
		goblin_palette.emission=Color("#e2352f")
		goblin_palette.emission_energy_multiplier=.7

func lan_advance_mob_visuals(dt: float) -> void:
	if not lan_mode or not is_instance_valid(lan) or lan.hosting: return
	lan_mob_snapshot_age+=dt
	if is_instance_valid(mob_manager):
		mob_manager.advance_remote(dt,player.position)
		if lan_mob_snapshot_age>1.2:
			for e: Dictionary in mob_manager.creatures.values()+mob_manager.corpses.values():
				e["body"].visible=false
				e["body"].collision_layer=0
	if not is_instance_valid(goblin) or lan_goblin_remote.is_empty(): return
	lan_goblin_pose_elapsed=minf(.10,lan_goblin_pose_elapsed+dt)
	var t:=lan_goblin_pose_elapsed/.10
	goblin.position=lan_goblin_from.lerp(lan_goblin_to,t)
	goblin.rotation.y=lerp_angle(lan_goblin_yaw_from,lan_goblin_yaw_to,t)
	goblin.visible=lan_mob_snapshot_age<=1.2 and bool(lan_goblin_remote[3]) and goblin.position.distance_to(player.position)<GOBLIN_ACTIVITY_RADIUS
	goblin.collision_layer=2 if goblin.visible and goblin_health>0 else 0
	if not goblin.visible: return
	if goblin_health<=0:
		pose_goblin_defeat(clampf(float(lan_goblin_remote[8]),0.0,1.0))
	else:
		animate_goblin(dt,bool(lan_goblin_remote[4]))
		var flash:=clampf(float(lan_goblin_remote[7])-lan_goblin_pose_elapsed,0.0,GOBLIN_SWING_TIME)
		if flash>0.0 and is_instance_valid(goblin_arms[1]): goblin_arms[1].rotation.x=-1.30*sin(PI*(1.0-flash/GOBLIN_SWING_TIME))

func lan_mob_knockback(source: Vector3,reason: String) -> void:
	if reason not in ["Ataque do goblin","Ataque do goblin esqueleto"] or not source.is_finite(): return # wolf has no knockback in solo
	var away:=player.position-source
	away.y=0.0
	player_knockback=away.normalized()*3.1 if away.length_squared()>.001 else Vector3.BACK*3.1
	player_knockback_timer=.22

func goblin_clear_attack() -> bool:
	if goblin.position.distance_to(goblin_target_position())>1.8: return false
	var origin:=goblin.position+Vector3.UP*.9
	var end:=goblin_target_position()+Vector3.UP*.9
	var q:=PhysicsRayQueryParameters3D.create(origin,end,1,[player.get_rid(),goblin.get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()

func reset_goblin_route_memory() -> void:
	goblin_failed_steps.clear()
	goblin_blocked_seconds=0.0
	goblin_route_waiting=false
	goblin_jump_attempts=0
	goblin_exit_probe=Vector3.INF
	goblin_swim_probe=Vector3.INF
	goblin_swim_waypoint=Vector3.INF
	goblin_swim_refresh=0.0

func goblin_step_cell(target: Vector3) -> Vector3i:
	return Vector3i(floori(target.x),floori(target.y-.08),floori(target.z))

func goblin_step_recently_failed(step: Vector3i) -> bool:
	return float(goblin_failed_steps.get(step,-INF))>goblin_nav_clock

func goblin_avoid_target() -> void:
	# A physically blocked next step is temporarily excluded from the next search.
	goblin_failed_steps[goblin_step_cell(goblin_target)]=goblin_nav_clock+3.0
	goblin_target=goblin.position
	goblin_rethink=0.0
	goblin_route_waiting=false
	goblin_entry_timer=0.0
	goblin_jump_attempts=0
	goblin_blocked_seconds=0.0

func goblin_next_steps(base: Vector3i) -> Array[Vector3i]:
	var result: Array[Vector3i]=[]
	for d: Vector3i in [Vector3i.RIGHT,Vector3i.LEFT,Vector3i.FORWARD,Vector3i.BACK]:
		for height in [0,1,-1]:
			var q:=base+d+Vector3i.UP*int(height)
			if not chunks.has(sector_at(q)) or not goblin_ground(q): continue
			if height==1 and block_at(base+Vector3i.UP*3)!=AIR: continue
			if height==-1 and block_at(q+Vector3i.UP*3)!=AIR: continue
			result.append(q)
			break
	return result

func goblin_water_entry(base: Vector3i,target: Vector3) -> Vector3:
	var best:=Vector3.INF
	var best_score:=INF
	for d: Vector3i in [Vector3i.RIGHT,Vector3i.LEFT,Vector3i.FORWARD,Vector3i.BACK]:
		var cell:=base+d
		for dy in [0,-1,-2,-3,1]:
			var p:=cell+Vector3i.UP*int(dy)
			if block_at(p)!=WATER or solid_at(p+Vector3i.UP)!=AIR or goblin_step_recently_failed(p): continue
			var entry:=Vector3(p)+Vector3(.5,surface_height(p)*.5,.5)
			var score:=entry.distance_squared_to(target)
			if score<best_score:
				best=entry
				best_score=score
	return best

func goblin_player_wet() -> bool:
	var p:=Vector3i(floori(goblin_target_position().x),floori(goblin_target_position().y),floori(goblin_target_position().z))
	if lan_mode: return in_water(goblin_target_position()+Vector3.UP*.15) or in_water(goblin_target_position()+Vector3.UP*1.52) or (block_at(p)==WATER and in_water(goblin_target_position()-Vector3.UP*.06))
	return swimming or in_water(player.position+Vector3.UP*.15) or in_water(camera.global_position) or (block_at(p)==WATER and in_water(player.position-Vector3.UP*.06))

func goblin_choose_destination() -> void:
	var base:=goblin_step_cell(goblin.position)
	goblin_route_waiting=false
	for failed: Vector3i in goblin_failed_steps.keys():
		if not goblin_step_recently_failed(failed): goblin_failed_steps.erase(failed)
	if goblin_chasing:
		var water_pursuit:=goblin_prey_id<0 and goblin_player_wet()
		if water_pursuit:
			var entry:=goblin_water_entry(base,goblin_pursuit_position())
			if entry.is_finite():
				goblin_target=entry
				goblin_entry_timer=3.0
				goblin_rethink=3.0
				return
		var target:=Vector3i(floori(goblin_pursuit_position().x),floori(goblin_pursuit_position().y-.08),floori(goblin_pursuit_position().z))
		var queue: Array[Vector3i]=[base]
		var first: Dictionary={}
		first[base]=base
		var best:=base
		var best_dist:=Vector3(base-target).length_squared()
		var water_best:=base
		var water_score:=INF
		var cursor:=0
		# Bounded breadth-first search finds useful detours around stair flights and walls.
		while cursor<queue.size() and cursor<240:
			var current:=queue[cursor]
			cursor+=1
			var dist:=Vector3(current-target).length_squared()
			if dist<best_dist:
				best=current
				best_dist=dist
			if water_pursuit and current!=base:
				var water_entry:=goblin_water_entry(current,goblin_pursuit_position())
				if water_entry.is_finite():
					var score:=water_entry.distance_squared_to(goblin_pursuit_position())+Vector3(current-base).length_squared()*.35
					if score<water_score:
						water_score=score
						water_best=current
			if dist<=1.0 and not water_pursuit: break
			for q in goblin_next_steps(current):
				if first.has(q) or maxi(absi(q.x-base.x),absi(q.z-base.z))>10: continue
				if current==base and goblin_step_recently_failed(q): continue
				first[q]=q if current==base else first[current]
				queue.append(q)
		if water_pursuit and water_best!=base: best=water_best
		if best!=base:
			var step: Vector3i=first[best]
			goblin_target=Vector3(step)+Vector3(.5,1.04,.5)
			goblin_rethink=1.0
			return
		# No reachable improvement: wait before another bounded search, rather than pace every frame.
		goblin_target=goblin.position
		goblin_route_waiting=true
		goblin_rethink=.6
		return
	var nearby_steps:=goblin_next_steps(base)
	for failed: Vector3i in goblin_failed_steps.keys(): nearby_steps.erase(failed)
	nearby_steps.shuffle()
	if not nearby_steps.is_empty():
		goblin_target=Vector3(nearby_steps[0])+Vector3(.5,1.04,.5)
		goblin_rethink=1.4
	else:
		goblin_target=goblin.position
		goblin_route_waiting=true
		goblin_rethink=.6

func animate_goblin(dt: float,walking: bool) -> void:
	if not is_instance_valid(goblin_head): return
	var swim_pose:=goblin_swimming
	if walking or swim_pose:
		var speed:=Vector2(goblin.get_real_velocity().x,goblin.get_real_velocity().z).length()
		goblin_clock+=dt*(5.8 if swim_pose else clampf(speed*5.8,4.5,10.0))
	goblin_idle_phase+=dt*1.8
	for i in range(2):
		var side:float=-1.0 if i==0 else 1.0
		var stride:=sin(goblin_clock+float(i)*PI) if walking or swim_pose else 0.0
		if swim_pose:
			# Paddling/treading: arms sweep outward and back, knees kick gently.
			# The body leans into water travel instead of repeating the walking stride.
			if is_instance_valid(goblin_arms[i]):
				goblin_arms[i].rotation.x=lerpf(goblin_arms[i].rotation.x,-.48-stride*.58,minf(1.,dt*12.))
				goblin_arms[i].rotation.z=lerpf(goblin_arms[i].rotation.z,-side*(.25+.22*absf(stride)),minf(1.,dt*12.))
			if is_instance_valid(goblin_legs[i]): goblin_legs[i].rotation.x=lerpf(goblin_legs[i].rotation.x,.10+stride*.24,minf(1.,dt*12.))
			if is_instance_valid(goblin_elbows[i]): goblin_elbows[i].rotation.x=-.36-.32*maxf(0.,-stride)
			if is_instance_valid(goblin_knees[i]): goblin_knees[i].rotation.x=-.14-.18*maxf(0.,stride)
		else:
			if is_instance_valid(goblin_arms[i]):
				goblin_arms[i].rotation.x=lerpf(goblin_arms[i].rotation.x,-stride*.38,minf(1.,dt*12.))
				goblin_arms[i].rotation.z=lerpf(goblin_arms[i].rotation.z,-side*.09,minf(1.,dt*12.))
			if is_instance_valid(goblin_legs[i]): goblin_legs[i].rotation.x=lerpf(goblin_legs[i].rotation.x,stride*.47,minf(1.,dt*12.))
			if is_instance_valid(goblin_elbows[i]): goblin_elbows[i].rotation.x=-.12-.14*maxf(0.,-stride)
			if is_instance_valid(goblin_knees[i]): goblin_knees[i].rotation.x=-.20*maxf(0.,stride)
	var to_player:=goblin_pursuit_position()-goblin.position
	var yaw:=sin(goblin_idle_phase*.65)*.19
	var gaze_pitch:=0.0
	if goblin_chasing:
		yaw=clampf(wrapf(atan2(to_player.x,to_player.z)-goblin.rotation.y,-PI,PI),-.65,.65)
		gaze_pitch=clampf(-atan2(to_player.y,maxf(.1,Vector2(to_player.x,to_player.z).length())),-.24,.24)
	goblin_head.rotation.y=lerp_angle(goblin_head.rotation.y,yaw,minf(1.,dt*4.))
	goblin_head.rotation.x=lerpf(goblin_head.rotation.x,gaze_pitch,minf(1.,dt*4.))
	if is_instance_valid(goblin_model):
		var bob:=sin(goblin_clock)*.026 if swim_pose else (absf(sin(goblin_clock))*.023 if walking else (sin(goblin_idle_phase)+1.0)*.006)
		goblin_model.position.y=lerpf(goblin_model.position.y,bob,minf(1.0,dt*8.0))
		var lean:=.34 if swim_pose and walking else (.18 if swim_pose else 0.0)
		goblin_model.rotation.x=lerpf(goblin_model.rotation.x,lean,minf(1.0,dt*8.0))
		goblin_model.rotation.z=lerpf(goblin_model.rotation.z,sin(goblin_clock)*(.045 if swim_pose else .022) if walking or swim_pose else sin(goblin_idle_phase)*.006,minf(1.0,dt*8.0))

func find_goblin_shore(origin: Vector3,excluded: Vector3=Vector3.INF) -> Vector3:
	var cx:=floori(origin.x)
	var cz:=floori(origin.z)
	var best:=Vector3.INF
	var best_score:=INF
	# Search near the actual height of water, including player-built elevated pools.
	var highest:=mini(MAX_Y-1,floori(origin.y)+6)
	var lowest:=maxi(MIN_Y,floori(origin.y)-4)
	for z in range(cz-10,cz+11):
		for x in range(cx-10,cx+11):
			for y in range(highest,lowest-1,-1):
				var floor_cell:=Vector3i(x,y,z)
				if not goblin_ground(floor_cell) or not chunks.has(sector_at(floor_cell)): continue
				var target:=Vector3(floor_cell)+Vector3(.5,1.04,.5)
				var water_neighbor:=false
				for d: Vector3i in [Vector3i.RIGHT,Vector3i.LEFT,Vector3i.FORWARD,Vector3i.BACK]:
					for dy:int in [-1,0,1]:
						var neighbor:=floor_cell+d+Vector3i.UP*dy
						if block_at(neighbor)!=WATER: continue
						var column:=goblin_water_column(Vector3(neighbor)+Vector3(.5,.15,.5))
						if is_finite(column.y) and target.y<=column.y+GOBLIN_MAX_SHORE_RISE:
							water_neighbor=true
							break
					if water_neighbor: break
				if not water_neighbor: continue
				if excluded.is_finite() and excluded.distance_squared_to(target)<.1: continue
				var score:=Vector2(target.x-origin.x,target.z-origin.z).length_squared()+absf(target.y-origin.y)*.6
				if score<best_score:
					best_score=score
					best=target
	return best

func goblin_swim_cell(p: Vector3i) -> bool:
	return chunks.has(sector_at(p)) and block_at(p)==WATER and solid_at(p+Vector3i.UP)==AIR

func goblin_swim_step(origin: Vector3,goal: Vector3) -> Vector3:
	# Only needed after stalled direct pursuit. Search connected water cells, never through a solid block.
	var base:=Vector3i(floori(origin.x),floori(origin.y+.15),floori(origin.z))
	if not goblin_swim_cell(base): base+=Vector3i.DOWN
	if not goblin_swim_cell(base): return Vector3.INF
	var first: Dictionary={}
	first[base]=base
	var queue: Array[Vector3i]=[base]
	var best:=base
	var best_score: float=Vector3(base).distance_squared_to(goal)
	var cursor:=0
	while cursor<queue.size() and cursor<160:
		var p: Vector3i=queue[cursor]
		cursor+=1
		var score: float=(Vector3(p)+Vector3(.5,.25,.5)).distance_squared_to(goal)
		if score<best_score:
			best_score=score
			best=p
		if score<.25: break
		for dir: Vector3i in [Vector3i.RIGHT,Vector3i.LEFT,Vector3i.FORWARD,Vector3i.BACK,Vector3i.UP,Vector3i.DOWN]:
			var q:=p+dir
			if first.has(q) or maxi(absi(q.x-base.x),absi(q.z-base.z))>7 or absi(q.y-base.y)>5 or not goblin_swim_cell(q): continue
			first[q]=q if p==base else first[p]
			queue.append(q)
	if best==base: return Vector3.INF
	var next: Vector3i=first[best]
	return Vector3(next)+Vector3(.5,minf(.25,surface_height(next)*.5),.5)

# Find the contiguous body of water at the mob's own feet/torso. The surface
# may be flowing, elevated or several blocks deep. Never use the player's Y
# as a water surface, and do not scan across a solid ceiling/floor.
func goblin_water_column(pos:Vector3) -> Vector2:
	var cell:=Vector3i(floori(pos.x),floori(pos.y),floori(pos.z))
	var wet:=Vector3i.ZERO
	var found:=false
	for offset:float in [0.15,0.65,-.15,.0]:
		var q:=Vector3i(cell.x,floori(pos.y+offset),cell.z)
		if block_at(q)==WATER:
			wet=q
			found=true
			break
	if not found: return Vector2.INF
	var top:=wet
	while top.y<MAX_Y and block_at(top+Vector3i.UP)==WATER: top+=Vector3i.UP
	var bottom:=wet
	while bottom.y>MIN_Y and block_at(bottom+Vector3i.DOWN)==WATER: bottom+=Vector3i.DOWN
	return Vector2(float(bottom.y),float(top.y)+surface_height(top))

func goblin_float_height(column:Vector2,dive:bool) -> float:
	var rest:=maxf(column.x+.04,column.y-GOBLIN_FLOAT_DEPTH)
	# A fully submerged target can invite a dive, but the goblin is a
	# different swimmer/body: keep its independent buoyant offset.
	if dive and in_water(goblin_target_position()+Vector3.UP*1.52):
		return clampf(goblin_target_position().y+.30,column.x+.04,rest)
	return rest

func goblin_water_vertical(dt:float,height:float,up_speed:float=1.45) -> float:
	var aimed:=clampf((height-goblin.position.y)*2.7,-1.35,up_speed)
	return move_toward(goblin.velocity.y,aimed,maxf(0.0,dt)*5.0)

func goblin_is_wet() -> bool:
	return in_water(goblin.position+Vector3.UP*.15) or in_water(goblin.position+Vector3.UP*.65) or (goblin_swimming and in_water(goblin.position-Vector3.UP*.15))

func advance_goblin_swim(dt: float,chase_water: bool=false) -> bool:
	var wet:=goblin_is_wet()
	var column:=goblin_water_column(goblin.position)
	if not wet and not goblin_swimming: return false
	if wet and chase_water and is_finite(column.y):
		goblin_swimming=true
		goblin_exit_refresh=0.0
		goblin_exit_target=Vector3.INF
		goblin_exit_probe=Vector3.INF
		goblin_swim_refresh-=dt
		if goblin_swim_refresh<=0.0:
			var stalled:=goblin_swim_probe.is_finite() and goblin.position.distance_to(goblin_swim_probe)<.22
			goblin_swim_probe=goblin.position
			if stalled or goblin_swim_waypoint.is_finite():
				if stalled or goblin.position.distance_to(goblin_swim_waypoint)<.18:
					goblin_swim_waypoint=goblin_swim_step(goblin.position,goblin_target_position())
			goblin_swim_refresh=.8
		var aim:=goblin_target_position()
		if goblin_swim_waypoint.is_finite() and goblin.position.distance_to(goblin_swim_waypoint)>.18: aim=goblin_swim_waypoint
		var pursuit:=aim-goblin.position
		var flat:=Vector3(pursuit.x,0,pursuit.z)
		var direction:=flat.normalized() if flat.length()>.15 else Vector3.ZERO
		goblin.velocity.x=direction.x*1.05
		goblin.velocity.z=direction.z*1.05
		var float_y:=goblin_float_height(column,true)
		# Detours can guide the swimmer down through water around an obstacle,
		# but cannot pull him above the locally buoyant head-up height.
		if goblin_swim_waypoint.is_finite() and aim==goblin_swim_waypoint:
			float_y=clampf(aim.y,column.x+.04,float_y)
		goblin.velocity.y=goblin_water_vertical(dt,float_y)
		if direction.length_squared()>.01:
			goblin.rotation.y=lerp_angle(goblin.rotation.y,atan2(direction.x,direction.z),minf(1.,dt*7.))
		goblin.move_and_slide()
		animate_goblin(dt,true)
		return true
	goblin_swim_probe=Vector3.INF
	goblin_swim_waypoint=Vector3.INF
	goblin_swim_refresh=0.0
	if not goblin_swimming:
		goblin_swimming=true
		goblin_exit_refresh=0.0
		goblin_exit_probe=Vector3.INF
	goblin_exit_refresh-=dt
	if goblin_exit_refresh<=0.0 and wet:
		var valid_target:=goblin_exit_target.is_finite()
		if valid_target: valid_target=goblin_ground(goblin_step_cell(goblin_exit_target))
		var stalled:=goblin_exit_probe.is_finite() and goblin.position.distance_to(goblin_exit_probe)<.15
		if not valid_target:
			goblin_exit_target=find_goblin_shore(goblin.position)
		elif stalled:
			var alternative:=find_goblin_shore(goblin.position,goblin_exit_target)
			if alternative.is_finite(): goblin_exit_target=alternative
		goblin_exit_probe=goblin.position
		goblin_exit_refresh=1.3
	if not goblin_exit_target.is_finite():
		if wet and is_finite(column.y):
			# No reachable exit: tread at the actual waterline, never float up
			# into air indefinitely as the old constant upward velocity did.
			goblin.velocity=Vector3(0,goblin_water_vertical(dt,goblin_float_height(column,false)),0)
			goblin.move_and_slide()
			animate_goblin(dt,false)
			return true
		goblin_swimming=false
		return false
	var toward:=goblin_exit_target-goblin.position
	var flat:=Vector3(toward.x,0,toward.z)
	if not wet and goblin.is_on_floor():
		goblin_swimming=false
		goblin_exit_target=Vector3.INF
		goblin_target=goblin.position
		goblin_rethink=0.0
		return false
	var dir:=flat.normalized() if flat.length()>.09 else Vector3.ZERO
	var shore:=goblin_step_cell(goblin_exit_target)
	# Only raise the feet above buoyant height right next to real dry land.
	# If the far bank is high or blocked, continue floating; never walk
	# across open water at the height of the player standing ashore.
	var can_climb:=flat.length()<=1.18 and goblin_ground(shore) and not in_water(goblin_exit_target+Vector3.UP*.05)
	if is_finite(column.y):
		can_climb=can_climb and goblin_exit_target.y<=column.y+GOBLIN_MAX_SHORE_RISE
	elif wet:
		can_climb=false
	var shore_speed:=.70 if can_climb and toward.y>.30 else 1.30
	goblin.velocity.x=dir.x*shore_speed
	goblin.velocity.z=dir.z*shore_speed
	if can_climb:
		goblin.velocity.y=goblin_water_vertical(dt,goblin_exit_target.y,2.45)
	elif wet and is_finite(column.y):
		goblin.velocity.y=goblin_water_vertical(dt,goblin_float_height(column,false))
	else:
		goblin.velocity.y=-.05 if goblin.is_on_floor() else goblin.velocity.y-12.0*dt
	if dir.length_squared()>.01:
		goblin.rotation.y=lerp_angle(goblin.rotation.y,atan2(dir.x,dir.z),minf(1.,dt*8.))
	goblin.move_and_slide()
	animate_goblin(dt,true)
	return true

func pose_goblin_defeat(fall: float) -> void:
	if not is_instance_valid(goblin_model): return
	# Neutral limbs before laying the model flat, rather than retaining a walking stride.
	for i in range(2):
		for joint in [goblin_arms[i],goblin_legs[i],goblin_elbows[i],goblin_knees[i]]:
			if is_instance_valid(joint): joint.rotation.x=lerpf(joint.rotation.x,0.0,fall)
	if is_instance_valid(goblin_head):
		goblin_head.rotation.y=lerpf(goblin_head.rotation.y,0.0,fall)
		goblin_head.rotation.x=lerpf(goblin_head.rotation.x,0.0,fall)
	goblin_model.rotation.z=lerpf(goblin_model.rotation.z,0.0,fall)
	goblin_model.rotation.x=-PI*.5*fall
	goblin_model.position=Vector3.ZERO
	# Rest the body bounding box on the foot plane. Do not let the held club lift the body.
	var min_y:=INF
	for child in goblin_model.find_children("*","MeshInstance3D",true,false):
		var part:=child as MeshInstance3D
		if String(part.name).begins_with("Porrete"): continue
		var box:=part.get_aabb()
		for corner in range(8):
			var local_corner:=goblin.to_local(part.to_global(box.get_endpoint(corner)))
			min_y=minf(min_y,local_corner.y)
	if is_finite(min_y): goblin_model.position.y=.02-min_y

func advance_goblin_attack_motion() -> void:
	# Start a readable wind-up; the damage lands once at the strike, not at animation start.
	if goblin_attack_timer<=0.0:
		goblin_attack_timer=1.2 if inferno_active() else 1.4
		goblin_attack_flash=GOBLIN_SWING_TIME
		goblin_attack_pending=true
	elif goblin_attack_pending and goblin_attack_flash<=.18:
		goblin_attack_pending=false
		if goblin_prey_id>=0:
			if goblin_clear_pursuit_attack():mob_manager.hurt_creature_by_mob(goblin_prey_id,20)
		else:goblin_attack_player()
	if goblin_attack_flash>0.0 and is_instance_valid(goblin_arms[1]):
		var progress:=1.0-goblin_attack_flash/GOBLIN_SWING_TIME
		goblin_arms[1].rotation.x=-1.30*sin(PI*progress)

func advance_goblin(dt: float) -> void:
	if not performance_logger.enabled:
		_perf_advance_goblin(dt)
		return
	var started:=Time.get_ticks_usec()
	_perf_advance_goblin(dt)
	performance_logger.record_work("goblin",Time.get_ticks_usec()-started)

func _perf_advance_goblin(dt: float) -> void:
	if not is_instance_valid(goblin):return
	if goblin_waiting_spawn:
		goblin_spawn_retry=maxf(0.0,goblin_spawn_retry-dt)
		if goblin_spawn_retry<=0.0:goblin_reset()
		return
	# Retire a live mob whose actual collision sector unloaded, or who fell
	# out of the world. Keep the death animation/cooldown independent.
	if goblin_health>0 and (not chunks.has(sector_at(goblin_step_cell(goblin.position))) or goblin.position.y<MIN_Y-8):
		goblin_wait_for_spawn(goblin_respawn_delay())
		return
	if inferno_active() and goblin_health>0:
		var burn:=INFERNO_MOBS.burn_step(goblin_lava_elapsed,dt,in_lava(goblin.position+Vector3.UP*.12))
		goblin_lava_elapsed=burn.x
		if int(burn.y)>0:damage_goblin(int(burn.y),goblin.position,true)
	goblin_nav_clock+=dt
	goblin_player_hit_timer=maxf(0.0,goblin_player_hit_timer-dt)
	goblin_attack_timer=maxf(0.0,goblin_attack_timer-dt)
	goblin_attack_flash=maxf(0.0,goblin_attack_flash-dt)
	var was_hurt:=goblin_hurt_timer>0.0
	goblin_hurt_timer=maxf(0.0,goblin_hurt_timer-dt)
	if was_hurt and goblin_hurt_timer<=0.0 and is_instance_valid(goblin_palette): goblin_palette.emission_enabled=false
	if goblin_health<=0:
		goblin_respawn_timer-=dt
		var elapsed:=goblin_death_cooldown-goblin_respawn_timer
		var fall:=smoothstep(0.0,.65,elapsed)
		if elapsed<=3.0:
			goblin.collision_layer=0
			goblin.collision_mask=1
			goblin.velocity=Vector3(0,maxf(-24.0,goblin.velocity.y-18.0*dt),0)
			if goblin.move_and_collide(goblin.velocity*dt)!=null: goblin.velocity=Vector3.ZERO
			if is_instance_valid(goblin_model) and (fall<1.0 or absf(goblin_model.rotation.x+PI*.5)>.001): pose_goblin_defeat(fall)
		goblin.visible=elapsed<3.0 and goblin.position.distance_to(goblin_target_position())<GOBLIN_ACTIVITY_RADIUS
		if goblin_respawn_timer<=0.0: goblin_reset()
		return
	var nearby:=goblin.position.distance_to(goblin_target_position())<GOBLIN_ACTIVITY_RADIUS
	goblin.visible=nearby
	if not nearby: return
	if goblin_hurt_timer>0.0:
		goblin.velocity.x=goblin_knockback.x
		goblin.velocity.z=goblin_knockback.z
		var hurt_water:=goblin_water_column(goblin.position)
		if goblin_is_wet() and is_finite(hurt_water.y):
			goblin_swimming=true
			goblin.velocity.y=goblin_water_vertical(dt,goblin_float_height(hurt_water,false))
		else:
			goblin.velocity.y=-.05 if goblin.is_on_floor() else goblin.velocity.y-12.0*dt
		goblin.move_and_slide()
		animate_goblin(dt,false)
		goblin_target=goblin.position
		goblin_rethink=0.0
		return
	var distance:=goblin.position.distance_to(goblin_target_position())
	goblin_update_prey(distance)
	goblin_chasing=distance<GOBLIN_PLAYER_PRIORITY_RANGE or goblin_prey_id>=0
	var player_wet:=goblin_prey_id<0 and goblin_player_wet()
	var npc_wet:=goblin_is_wet()
	# If the swimmer actually reached dry support, clear its swimming pose
	# before an immediate attack can bypass the ordinary shore-exit path.
	if goblin_swimming and not npc_wet and goblin.is_on_floor():
		goblin_swimming=false
		goblin_exit_target=Vector3.INF
		goblin_target=goblin.position
		goblin_rethink=0.0
	if goblin_chasing and goblin_clear_pursuit_attack() and (not npc_wet or player_wet):
		var facing:=goblin_pursuit_position()-goblin.position
		goblin.rotation.y=lerp_angle(goblin.rotation.y,atan2(facing.x,facing.z),minf(1.,dt*12.))
		goblin.velocity.x=0
		goblin.velocity.z=0
		var attack_water:=goblin_water_column(goblin.position) if npc_wet else Vector2.INF
		if npc_wet and is_finite(attack_water.y):
			goblin_swimming=true
			goblin.velocity.y=goblin_water_vertical(dt,goblin_float_height(attack_water,true))
		else:
			goblin.velocity.y=-.05 if goblin.is_on_floor() else goblin.velocity.y-12.0*dt
		goblin.move_and_slide()
		animate_goblin(dt,false)
		# Re-check contact after physical movement: no strikes through a
		# wall or bank if the body moved during the attack frame.
		if goblin_clear_pursuit_attack() and (not goblin_is_wet() or player_wet):
			advance_goblin_attack_motion()
		else:
			goblin_attack_pending=false
			goblin_attack_flash=0.0
		return
	# A dodged or obstructed strike is cancelled rather than damaging from a distance.
	goblin_attack_pending=false
	goblin_attack_flash=0.0
	if advance_goblin_swim(dt,goblin_chasing and player_wet):
		goblin_entry_timer=0.0
		return
	goblin_entry_timer=maxf(0.0,goblin_entry_timer-dt)
	if not player_wet: goblin_entry_timer=0.0
	goblin_rethink-=dt
	var reached_step:=Vector2(goblin.position.x-goblin_target.x,goblin.position.z-goblin_target.z).length()<.12 and absf(goblin.position.y-goblin_target.y)<.25
	# Commit to a chosen jump until landing, instead of reconsidering the staircase in midair.
	if goblin_entry_timer<=0.0 and goblin.is_on_floor() and (goblin_rethink<=0.0 or (reached_step and not goblin_route_waiting)):
		goblin_choose_destination()
	var delta:=goblin_target-goblin.position
	var target_height:=delta.y
	delta.y=0.0
	var moving:=delta.length()>.12
	var dir:=delta.normalized() if moving else Vector3.ZERO
	var speed:=.85 if goblin_entry_timer>0.0 else ((2.15 if inferno_active() else 1.75) if goblin_chasing else 1.2)
	goblin.velocity.x=dir.x*speed
	goblin.velocity.z=dir.z*speed
	if moving and target_height>.45 and goblin.is_on_floor():
		var jump_cell:=goblin_step_cell(goblin_target)
		if jump_cell!=goblin_jump_step:
			goblin_jump_step=jump_cell
			goblin_jump_attempts=0
		goblin_jump_attempts+=1
		if goblin_jump_attempts<=2:
			goblin.velocity.y=5.4
		else:
			goblin_avoid_target()
			goblin.velocity=Vector3(0,-.05,0)
	else:
		goblin.velocity.y=-.05 if goblin.is_on_floor() else goblin.velocity.y-12.0*dt
	if moving: goblin.rotation.y=lerp_angle(goblin.rotation.y,atan2(dir.x,dir.z),minf(1.,dt*8.))
	goblin.move_and_slide()
	if moving and goblin.is_on_floor() and goblin.get_real_velocity().dot(dir)<.12:
		goblin_blocked_seconds+=dt
		if goblin_blocked_seconds>=.55: goblin_avoid_target()
	else:
		goblin_blocked_seconds=0.0
	if reached_step: goblin_jump_attempts=0
	animate_goblin(dt,moving and goblin.get_real_velocity().length()>.15)

func daylight_factor(t: float) -> float:
	if terrain_generation in [11,12]:return .05
	t=fposmod(t,DAY_SECONDS+NIGHT_SECONDS)
	if t<DAY_SECONDS-90.0: return 1.0
	if t<DAY_SECONDS: return lerpf(1.0,.05,smoothstep(DAY_SECONDS-90.0,DAY_SECONDS,t))
	if t<DAY_SECONDS+NIGHT_SECONDS-60.0: return .05
	return lerpf(.05,1.0,smoothstep(DAY_SECONDS+NIGHT_SECONDS-60.0,DAY_SECONDS+NIGHT_SECONDS,t))

# A cheap per-player sky query only runs with the existing 4 Hz daylight
# update. A vertical shaft stays bright even deep below the terrain; a nearby
# entrance gives graded light only through a connected, light-permeable path.
const CAVE_SKY_RADIUS:=5
const CAVE_SKY_DIRECTIONS: Array[Vector3i]=[Vector3i.LEFT,Vector3i.RIGHT,Vector3i.FORWARD,Vector3i.BACK,Vector3i.UP,Vector3i.DOWN]

func cave_light_passes(kind: int) -> bool:
	# Foliage lets daylight through. Its geometry already casts local shade;
	# a canopy must never dim the entire scene as if the sky were sealed by rock.
	return kind in [AIR,WATER,LEAVES,GLASS,TORCH,WOOD_FENCE,WOOD_GATE,WOOD_GATE_OPEN,WOOD_LADDER,WOOD_SIGN,DOOR_OPEN,DOOR_TOP_OPEN,WINDOW_DOOR_OPEN,WINDOW_DOOR_TOP_OPEN,WINDOW_DOOR_TOP]+SPECIES.EXTRA_LEAVES+SPECIES.EXTRA_DOOR_OPEN

func cave_column_sees_sky(cell: Vector3i) -> bool:
	if terrain_generation in [11,12]:return false
	for y in range(maxi(MIN_Y,cell.y+1),MAX_Y+1):
		if not cave_light_passes(solid_at(Vector3i(cell.x,y,cell.z))): return false
	return true

func cave_skylight(at: Vector3) -> float:
	if terrain_generation in [11,12]:return 0.0
	if not at.is_finite(): return 1.0
	var origin:=Vector3i(floori(at.x),floori(at.y),floori(at.z))
	if cave_column_sees_sky(origin): return 1.0
	var queue: Array[Vector3i]=[origin]
	var distances: Dictionary={origin:0}
	var cursor:=0
	# Manhattan radius caps the search at 231 cells, normally far fewer
	# in solid rock. Stop on the first connected sky-visible column.
	while cursor<queue.size():
		var cell: Vector3i=queue[cursor]
		cursor+=1
		var distance: int=distances[cell]
		if distance>=CAVE_SKY_RADIUS: continue
		for direction: Vector3i in CAVE_SKY_DIRECTIONS:
			var next:=cell+direction
			if distances.has(next) or next.y<MIN_Y or next.y>MAX_Y+1: continue
			if not cave_light_passes(solid_at(next)): continue
			var step:=distance+1
			distances[next]=step
			if cave_column_sees_sky(next):
				# An outdoor head at the edge of a step/overhang is still in
				# daylight when there is an adjacent open sky column. Only
				# below terrain (or further under cover) use the cave falloff.
				if step==1 and direction.y==0 and origin.y>height_at(origin.x,origin.z): return 1.0
				return pow(1.0-float(step)/float(CAVE_SKY_RADIUS+1),1.35)
			queue.append(next)
	return 0.0

func camera_sky_exposure() -> float:
	if terrain_generation in [11,12]:return 0.0
	if not is_instance_valid(camera): return 1.0
	var at: Vector3=camera.global_position
	var cell:=Vector3i(floori(at.x),floori(at.y),floori(at.z))
	# Crouch lean can put the camera just inside a neighboring rock voxel.
	# Sample the player's actual head column instead of treating that visual
	# offset as entering a separate cavern. Never sample through solid walls.
	if is_instance_valid(player) and not cave_light_passes(solid_at(cell)):
		var fallback:=Vector3(player.global_position.x,at.y,player.global_position.z)
		var safe_cell:=Vector3i(floori(fallback.x),floori(fallback.y),floori(fallback.z))
		if cave_light_passes(solid_at(safe_cell)): at=fallback
	return cave_skylight(at)

# Hide distant underground geometry with cave fog, but keep the visible
# horizon/day sky outside an above-ground building matching the actual time.
func sky_fog_exposure(exposure: float) -> float:
	if terrain_generation in [11,12]:return 0.0
	if not is_instance_valid(camera): return 1.0
	var p: Vector3=camera.global_position
	return exposure if floori(p.y)<=height_at(floori(p.x),floori(p.z)) else 1.0

# Explicit reinitialization / test call, e.g. loading a LAN world snapshot.
func apply_daylight() -> void:
	cave_exposure_target=camera_sky_exposure()
	cave_exposure_current=cave_exposure_target
	cave_fog_target=sky_fog_exposure(cave_exposure_target)
	cave_fog_current=cave_fog_target
	_render_daylight(cave_exposure_current)

func _render_daylight(exposure: float) -> void:
	if not is_instance_valid(day_environment) or not is_instance_valid(day_sun): return
	if terrain_generation in [11,12]:
		day_environment.background_color=Color("#261011")
		day_environment.fog_light_color=Color("#321824")
		day_environment.ambient_light_color=Color("#b66a4f")
		day_environment.ambient_light_energy=.24
		day_sun.light_energy=0.0
		return
	var light:=daylight_factor(day_clock)
	var sky:=Color("#14243d").lerp(Color("#9bbcc5"),light)
	day_environment.background_color=sky
	# Keep the real sky visible and only dim fog in distant closed tunnels.
	day_environment.fog_light_color=Color("#15171b").lerp(sky,cave_fog_current)
	var outside_ambient:=Color("#7c98c8").lerp(Color("#d6e5d9"),light)
	day_environment.ambient_light_color=Color("#a5a8ab").lerp(outside_ambient,exposure)
	day_environment.ambient_light_energy=lerpf(.045,lerpf(.18,.75,light),exposure)
	day_sun.light_energy=lerpf(.045,1.0,light)*exposure
	day_sun.light_color=Color("#a0b8ec").lerp(Color.WHITE,light)
	# Existing warm local OmniLights are independent of this sky exposure.

func advance_daylight(dt: float) -> void:
	if not lan_mode and sleep_phase in [1,2,3,4]: return
	if lan_mode and is_instance_valid(lan) and lan.hosting and lan.sleep_round_active(): return
	day_clock=fposmod(day_clock+dt,DAY_SECONDS+NIGHT_SECONDS)

# Sample geometry only at the old 4 Hz rate, even on LAN. Interpolate the
# lighting parameters cheaply during transitions to avoid whole-scene flashes
# while crossing a voxel edge, landing, or entering/exiting underground.
func advance_cave_light(dt: float) -> void:
	daylight_update_timer+=dt
	var sampled:=false
	if daylight_update_timer>=.25:
		daylight_update_timer=fmod(daylight_update_timer,.25)
		cave_exposure_target=camera_sky_exposure()
		cave_fog_target=sky_fog_exposure(cave_exposure_target)
		sampled=true
	var step:=minf(dt,.1)*CAVE_EXPOSURE_RATE
	var next:=move_toward(cave_exposure_current,cave_exposure_target,step)
	var next_fog:=move_toward(cave_fog_current,cave_fog_target,step)
	if sampled or not is_equal_approx(next,cave_exposure_current) or not is_equal_approx(next_fog,cave_fog_current):
		cave_exposure_current=next
		cave_fog_current=next_fog
		_render_daylight(next)

func day_label() -> String:
	if terrain_generation in [11,12]:return "Inferno · Sem céu"
	var minutes:=0
	var label:="Dia"
	if day_clock<DAY_SECONDS:
		minutes=360+floori(day_clock/DAY_SECONDS*720.0)
	else:
		label="Noite"
		minutes=1080+floori((day_clock-DAY_SECONDS)/NIGHT_SECONDS*720.0)
	minutes=posmod(minutes,1440)
	return "%s %02d:%02d" % [label,floori(float(minutes)/60.0),minutes%60]

# Presentation runs on rendered frames. The canonical aim and collision body
# remain unchanged; the entire frame is black before the clock changes.
# Called only for authoritative LAN counts; changing values updates one
# label, without reformatting or refreshing the main HUD every network tick.
func lan_set_sleep_count(sleeping:int,total:int)->void:
	if not is_instance_valid(sleep_count_label):return
	var state:=Vector2i(sleeping,total)
	if sleep_count_state==state:return
	sleep_count_state=state
	sleep_count_label.visible=sleeping>0 and total>0 and not lan_disconnected and not lan_exit_pending
	sleep_count_label.text="Dormindo: %d/%d" % [sleeping,total] if sleeping>0 and total>0 else ""

func set_lan_sleeping(value:bool) -> void:
	lan_sleeping=value
	if value:lan_clear_player_contact()
	if value:
		if sleep_phase==0 or sleep_phase==5: begin_sleep_presentation()
	elif sleep_phase!=0 and sleep_phase!=5: begin_sleep_wake(false)

# The view may move to the bed, but survival/reach still use the nearby
# canonical player's original eye. Nothing about the saved pose changes.
func canonical_eye_position()->Vector3:
	if sleep_phase!=0 and is_instance_valid(player):
		return player.global_transform*sleep_rest_camera.origin
	return camera.global_position

func begin_sleep_presentation() -> void:
	cancel_food_eating()
	if is_instance_valid(camera) and is_instance_valid(player):
		if sleep_phase==0:sleep_rest_camera=camera.transform
		sleep_camera_from=camera.global_transform
		sleep_body_origin=player.global_position
		var actual:=bed_base_for(bed_respawn)
		if actual!=NO_BED_SPAWN:
			sleep_camera_target=SLEEP_POSE.eye(actual,int(structure_orientation[actual]))
		else:
			# A bed removed during the LAN message can never change player
			# position; the old upward view remains a harmless fallback.
			sleep_camera_target=Transform3D(Basis(Vector3.UP,player.rotation.y)*Basis(Vector3.RIGHT,SLEEP_VIEW_PITCH),sleep_camera_from.origin)
	sleep_phase=1
	sleep_elapsed=0.0
	sleep_visual_blend=0.0
	sleep_alpha=0.0
	sleep_cancel_sent=false
	sleep_dawn_committed=false
	sleep_round_token=0
	cancel_mining()
	if is_instance_valid(mining_view):mining_view.hide()
	if is_instance_valid(player): player.velocity=Vector3.ZERO

func begin_sleep_fade(token:int) -> void:
	if sleep_phase not in [1,2]: return
	sleep_round_token=token
	# A delayed packet may arrive before our upward animation finishes.
	if sleep_phase==1: return
	sleep_phase=3
	sleep_elapsed=0.0

func begin_sleep_wake(dawn:bool) -> void:
	if sleep_phase==0 or sleep_phase==5: return
	sleep_dawn_committed=dawn
	sleep_wake_from=Vector2(sleep_visual_blend,sleep_alpha)
	if is_instance_valid(camera):sleep_camera_wake_from=camera.global_transform
	sleep_phase=5
	sleep_elapsed=0.0
	lan_sleeping=false

func cancel_sleep_presentation() -> void:
	if sleep_phase not in [1,2,3,4] or sleep_cancel_sent: return
	sleep_cancel_sent=true
	if lan_mode and is_instance_valid(lan):
		lan.request_wake()
	else:
		begin_sleep_wake(false)

func sleep_input(event:InputEvent)->bool:
	if sleep_phase==0: return false
	if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_ESCAPE,KEY_W,KEY_A,KEY_S,KEY_D,KEY_SPACE]:
		cancel_sleep_presentation()
	elif event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:
		cancel_sleep_presentation()
	# Consume all gameplay inputs until the original camera aim is restored.
	return true

func clear_sleep_presentation() -> void:
	if sleep_phase!=0 and is_instance_valid(camera):
		camera.transform=sleep_rest_camera
	sleep_phase=0
	sleep_elapsed=0.0
	sleep_alpha=0.0
	sleep_cancel_sent=false
	sleep_dawn_committed=false
	sleep_round_token=0
	sleep_visual_blend=0.0
	if is_instance_valid(sleep_overlay):
		sleep_overlay.color=Color(0,0,0,0)
		sleep_overlay.hide()

func _process(dt:float) -> void:
	advance_game_sfx(dt)

	if performance_logger.enabled:
		var now:=Time.get_ticks_usec()
		performance_logger.record_frame(now,_performance_mode(),_performance_ui(),is_instance_valid(player) and Vector2(player.velocity.x,player.velocity.z).length_squared()>.01)
		if performance_logger.due(now):
			performance_logger.emit_sample(now,_performance_metrics())
			if not performance_logger.enabled:_update_performance_button()
	if not is_instance_valid(camera) or not is_instance_valid(sleep_overlay): return
	if lan_disconnected or lan_exit_pending:
		if is_instance_valid(local_camera_view):local_camera_view.suspend()
		if sleep_phase!=0: clear_sleep_presentation()
		return
	if sleep_phase==0: return
	if is_instance_valid(local_camera_view):local_camera_view.suspend()
	# Death or an authoritative teleport moves the actual player: do not
	# fly the view across the world from its former mattress.
	if player.global_position.distance_to(sleep_body_origin)>.5:
		lan_sleeping=false
		clear_sleep_presentation()
		return
	if sleep_phase in [1,2,3,4] and (menu_open or inventory_open or command_open): cancel_sleep_presentation()
	sleep_elapsed+=minf(dt,.1)
	match sleep_phase:
		1:
			sleep_visual_blend=smoothstep(0.0,SLEEP_LIE_SECONDS,sleep_elapsed)
			if sleep_elapsed>=SLEEP_LIE_SECONDS:
				sleep_phase=2
				sleep_elapsed=0.0
		2:
			if (not lan_mode and sleep_elapsed>=SLEEP_HOLD_SECONDS) or (lan_mode and sleep_round_token>0):
				sleep_phase=3
				sleep_elapsed=0.0
		3:
			sleep_alpha=smoothstep(0.0,SLEEP_FADE_SECONDS,sleep_elapsed)
			if sleep_elapsed>=SLEEP_FADE_SECONDS:
				sleep_phase=4
				sleep_elapsed=0.0
		4:
			# One rendered frame at full black precedes the authoritative dawn.
			if not sleep_cancel_sent and sleep_elapsed>=.10:
				if lan_mode:
					if sleep_round_token>0:
						lan.sleep_black_ready(sleep_round_token)
						sleep_round_token=0
				else:
					if bed_safe_position(bed_respawn).is_finite():
						day_clock=0.0
						apply_daylight()
						hit_text="Você descansou. Amanheceu!"
						begin_sleep_wake(true)
					else: begin_sleep_wake(false)
		5:
			var t:=smoothstep(0.0,SLEEP_WAKE_SECONDS,sleep_elapsed)
			sleep_visual_blend=lerpf(sleep_wake_from.x,0.0,t)
			sleep_alpha=lerpf(sleep_wake_from.y,0.0,t)
			if sleep_elapsed>=SLEEP_WAKE_SECONDS:
				clear_sleep_presentation()
				return
			camera.global_transform=sleep_camera_wake_from.interpolate_with(player.global_transform*sleep_rest_camera,t)
	if sleep_phase!=5:camera.global_transform=SLEEP_POSE.lie_eye(sleep_camera_from,sleep_camera_target,sleep_visual_blend)
	sleep_overlay.color=Color(0,0,0,sleep_alpha)
	sleep_overlay.visible=sleep_alpha>0.0

# Grounded step assistance uses the actual swept capsule and terrain mesh.
# At most half a voxel (+ small contact tolerance) and only the part of the
# requested movement blocked this physics frame. No position assignment.
const PLAYER_STEP_HEIGHT:=.50
const PLAYER_STEP_TOLERANCE:=.025
const PLAYER_STEP_SWEEP:=.535

func _step_player_body_collision(c:KinematicCollision3D)->bool:
	if c==null:return false
	var collider:Object=c.get_collider()
	return is_instance_valid(collider) and (collider.has_meta("lan_peer") or (collider is CollisionObject3D and (collider.collision_layer&LAN_PLAYER_BODY_LAYER)!=0))

func move_player_with_step(dt:float,allow_step:bool)->bool:
	var before:Vector3=player.global_position
	var requested:=Vector3(player.velocity.x,0,player.velocity.z)*dt
	player.move_and_slide()
	if not allow_step or requested.length_squared()<.000025 or player.get_slide_collision_count()==0:return false
	var direction:=requested.normalized()
	var progress:=(player.global_position-before).dot(direction)
	var remaining:=requested.length()-maxf(0.0,progress)
	if remaining<.012:return false
	# Require a blocking side collision, not just an ordinary floor contact.
	# A remote player never becomes an automatic step or a push-through path.
	var side_blocked:=false
	for i in range(player.get_slide_collision_count()):
		var collision:=player.get_slide_collision(i)
		if _step_player_body_collision(collision):return false
		var normal:=collision.get_normal()
		if normal.y<.70 and normal.dot(direction)<-.12:side_blocked=true
	if not side_blocked:return false
	var local_transform:=player.global_transform
	var lift:=Vector3.UP*PLAYER_STEP_SWEEP
	var forward:=direction*remaining
	var down:=Vector3.DOWN*(PLAYER_STEP_SWEEP+.08)
	# 1. Headroom above current feet, 2. sweep the blocked horizontal amount
	# at step height, 3. actual supporting surface below the raised capsule.
	var probe:=KinematicCollision3D.new()
	if player.test_move(local_transform,lift,probe,.001,false):return false
	var lifted:=local_transform.translated(lift)
	if player.test_move(lifted,forward,probe,.001,false):return false
	var over:=lifted.translated(forward)
	if not player.test_move(over,down,probe,.001,false) or _step_player_body_collision(probe):return false
	var rise:=PLAYER_STEP_SWEEP+probe.get_travel().y
	if rise<.025 or rise>PLAYER_STEP_HEIGHT+PLAYER_STEP_TOLERANCE or probe.get_normal().y<.65:return false
	var support_point:Vector3=probe.get_position()-probe.get_normal()*.015
	var support_cell:=Vector3i(floori(support_point.x),floori(support_point.y),floori(support_point.z))
	var kind:=block_at(support_cell)
	if kind in [AIR,WATER,RABBIT_RUG,WOOD_FENCE,WOOD_GATE,WOOD_GATE_OPEN,DOOR,DOOR_OPEN,DOOR_TOP,DOOR_TOP_OPEN,WINDOW_DOOR,WINDOW_DOOR_OPEN,WINDOW_DOOR_TOP,WINDOW_DOOR_TOP_OPEN,WOOD_LADDER,TORCH]+SPECIES.EXTRA_DOOR_PARTS:return false
	var target:=over.origin+probe.get_travel()
	if in_water(target+Vector3.UP*.15):return false
	# All three moves are the same swept queries just approved. If a moving
	# obstacle changes the path at commit, lower back through real physics.
	var blocked:=player.move_and_collide(lift,false,.001)
	if blocked!=null:
		player.move_and_collide(Vector3.DOWN*maxf(0.0,blocked.get_travel().y),false,.001)
		return false
	if player.move_and_collide(forward,false,.001)!=null:
		player.move_and_collide(down,false,.001)
		return false
	player.move_and_collide(down,false,.001)
	player.velocity.y=minf(0.0,player.velocity.y)
	return true

func _physics_process(dt: float) -> void:
	if not performance_logger.enabled:
		_perf__physics_process(dt)
		return
	var started:=Time.get_ticks_usec()
	_perf__physics_process(dt)
	performance_logger.record_physics(Time.get_ticks_usec()-started)

func _perf__physics_process(dt: float) -> void:
	advance_cave_light(dt)
	lan_hunger_activity=HUNGER_RULES.IDLE
	lan_crouching=false
	chest_lid_tick+=dt
	if chest_lid_tick>=.25:
		chest_lid_tick=0.0
		if not chest_lids.is_empty() or not open_chest_cells.is_empty(): refresh_chest_lids()
	advance_mining_debris(dt)
	advance_sand_visuals(dt)
	if is_instance_valid(player): advance_furnaces(dt)
	if not is_instance_valid(player): return
	var ui_blocks_input:=menu_open or command_open or inventory_open or (is_instance_valid(creative_palette) and creative_palette.visible) or (is_instance_valid(sign_dialog) and sign_dialog.visible)
	if ui_blocks_input or sleep_phase!=0 or lan_exit_pending or lan_disconnected:cancel_food_eating()
	if ui_blocks_input:
		if is_instance_valid(mining_view): mining_view.hide()
		# Solo may pause; a LAN player's personal UI must never pause their
		# body in midair or prevent landing damage on the shared world.
		if not lan_mode: return
		if mining_hold_active or mining_kind!=AIR: cancel_mining()
	if lan_mode and (lan_exit_pending or not is_instance_valid(lan) or not bool(lan.get("ready_for_play"))):
		lan_clear_player_contact()
		player.collision_mask=1
		if mining_hold_active or mining_kind!=AIR: cancel_mining()
		if is_instance_valid(mining_view): mining_view.hide()
		hud_update()
		return
	if lan_mode:player.collision_mask=1|LAN_PLAYER_BODY_LAYER
	advance_daylight(dt)
	if sleep_phase!=0:
		player.velocity=Vector3.ZERO
		hud_update()
		return
	var move := Vector3.ZERO
	var move_forward:=not ui_blocks_input and Input.is_physical_key_pressed(KEY_W)
	var move_back:=not ui_blocks_input and Input.is_physical_key_pressed(KEY_S)
	var jump_pressed:=not ui_blocks_input and Input.is_physical_key_pressed(KEY_SPACE)
	var sneak_pressed:=not ui_blocks_input and Input.is_physical_key_pressed(KEY_SHIFT)
	var run_pressed:=not ui_blocks_input and Input.is_physical_key_pressed(KEY_CTRL)
	if move_forward: move.z-=1.0
	if move_back: move.z+=1.0
	if not ui_blocks_input and Input.is_physical_key_pressed(KEY_A): move.x-=1.0
	if not ui_blocks_input and Input.is_physical_key_pressed(KEY_D): move.x+=1.0
	if move.length_squared()>.001: lan_hunger_activity=HUNGER_RULES.activity(true,run_pressed)
	var grounded := player.is_on_floor() or edge_anchor
	if grounded: airborne_support_placed=false
	var jumping := not grounded or jump_pressed
	swimming=in_water(player.position+Vector3(.0,.15,.0))
	var lava_motion:=in_lava(player.position+Vector3.UP*.15)
	var cautious := not swimming and not lava_motion and grounded and sneak_pressed and not jump_pressed
	var speed := 1.25 if lava_motion else (2.7 if swimming else (AIR_SPEED if jumping else (2.0 if cautious else movement_speed(run_pressed))))
	var direction := player.basis*move.normalized()
	player.velocity.x=direction.x*speed
	player.velocity.z=direction.z*speed
	if player_knockback_timer>0.0:
		player_knockback_timer=maxf(0.,player_knockback_timer-dt)
		player.velocity.x=player_knockback.x
		player.velocity.z=player_knockback.z
	if lan_mode:player.velocity=lan_player_contact_velocity(player.velocity,dt,cautious,player_knockback_timer>0.0)
	if cautious: player.velocity=safe_edge_velocity(player.position,player.velocity,dt)
	var shore_lip:float=-INF
	if jump_pressed and not sneak_pressed and (swimming or not grounded) and player_knockback_timer<=0.0 and move.length_squared()>.01:
		shore_lip=swim_shore_lip(player.position,direction)
	if creative_mode and creative_flying:
		player.velocity=creative_flight_velocity(direction,jump_pressed,sneak_pressed)
		if player.position.y>=MAX_Y+18 and player.velocity.y>0:player.velocity.y=0.0
		if player.position.y<=MIN_Y+.1 and player.velocity.y<0:player.velocity.y=0.0
		if (player.position.x<=MIN_X+.5 and player.velocity.x<0) or (player.position.x>=MAX_X-.5 and player.velocity.x>0):player.velocity.x=0.0
		if (player.position.z<=MIN_Z+.5 and player.velocity.z<0) or (player.position.z>=MAX_Z-.5 and player.velocity.z>0):player.velocity.z=0.0
		cautious=false
		fall_tracking=false
	elif lava_motion:
		var target_y:=2.4 if jump_pressed else (-1.1 if sneak_pressed else -.35)
		player.velocity.y=move_toward(clampf(player.velocity.y,-4.,3.),target_y,dt*4.0)
	elif swimming and grounded and jump_pressed and not sneak_pressed and player_knockback_timer<=0.0 and shallow_water_jump(player.position):
		# Standing on the bed of a shallow stream is a normal ground jump.
		player.velocity.y=5.4
	elif is_finite(shore_lip):
		# Only until the capsule can cross the ledge, always through real physics.
		player.velocity.y=move_toward(clampf(player.velocity.y,-5.5,4.5),2.8,dt*12.0)
	elif swimming:
		var target_y:=swim_vertical_target(jump_pressed,sneak_pressed)
		player.velocity.y=move_toward(clampf(player.velocity.y,-5.5,4.5),target_y,dt*8.0)
	elif not grounded:
		player.velocity.y-=12.0*dt
	elif jump_pressed:
		player.velocity.y=5.4
	else:
		player.velocity.y=-.05
	if not (creative_mode and creative_flying) and not swimming and not lava_motion and player_on_ladder():
		if move_forward or jump_pressed: player.velocity.y=2.8
		elif move_back or sneak_pressed: player.velocity.y=-2.4
		else: player.velocity.y=0.0
		fall_tracking=false
	var previous_pos := player.position
	if lan_mode and position_is_clear(previous_pos):
		lan_last_clear_position=previous_pos
		lan_last_clear_ms=Time.get_ticks_msec()
	var previous_y := previous_pos.y
	# Keep crouched ledge anchoring, swim controls, and combat knockback
	# separate from ordinary grounded step assistance.
	var collision_loading:=protect_local_stream_motion(dt)
	move_player_with_step(dt,not collision_loading and grounded and not jumping and not swimming and not lava_motion and not cautious and player_knockback_timer<=0.0 and not player_on_ladder() and move.length_squared()>.001 and lan_contact_velocity.length_squared()<.01)
	if cautious:
		var anchor_y:=float(floori(previous_y-.08))+1.015
		if absf(anchor_y-previous_y)>.35: anchor_y=previous_y
		var anchored_pos := Vector3(player.position.x,anchor_y,player.position.z)
		if has_edge_support(anchored_pos):
			edge_anchor=true
			edge_safe_valid=true
			last_edge_safe=anchored_pos
			player.position=anchored_pos
			player.velocity.y=0.0
		else:
			if edge_safe_valid and has_edge_support(last_edge_safe):
				player.position=last_edge_safe
				edge_anchor=true
			else:
				player.position=previous_pos
				edge_anchor=has_edge_support(previous_pos)
			player.velocity=Vector3.ZERO
	else:
		edge_anchor=false
		edge_safe_valid=false
	lan_crouching=cautious and (player.is_on_floor() or edge_anchor) and not in_water(player.position+Vector3(0,.15,0)) and not player_on_ladder()
	var lean := Vector3.ZERO
	if cautious:
		var preferred := direction if direction.length_squared()>.001 else player.basis.z
		lean=player.basis.inverse()*edge_lean_for(player.position,preferred)
	var camera_target := Vector3(lean.x,1.35 if cautious else 1.52,lean.z)
	camera.position=camera.position.lerp(camera_target,minf(1.0,dt*14.0))
	if in_water(player.position+Vector3(0,.15,0)) or crossed_water(previous_pos,player.position) or in_lava(player.position+Vector3.UP*.15):
		fall_tracking=false
	elif player.is_on_floor() or edge_anchor:
		if fall_tracking:
			var distance := fall_origin-player.position.y
			fall_tracking=false
			apply_damage(fall_damage(distance))
	else:
		if not fall_tracking:
			fall_tracking=true
			fall_origin=previous_y
	var head_under := in_water(camera.global_position)
	if not lan_mode and not creative_mode:
		var embedded:=head_embedded_in_solid(survival_head_center(player.position,lan_crouching))
		advance_suffocation(dt,embedded)
		advance_survival(dt,head_under,move.length_squared()>.001,run_pressed,embedded)
		advance_lava_hazard(dt)
	if is_instance_valid(water_overlay):
		water_overlay.color=Color(.74,.12,.01,.46) if in_lava(camera.global_position) else (Color(.05,.27,.45,.22) if head_under else Color(.05,.27,.45,0))
	var red_target := clampf((float(MIN_Y)-player.position.y)/14.0,0.0,1.0)*.7
	void_red=move_toward(void_red,red_target,dt*1.2)
	hit_flash=move_toward(hit_flash,0.0,dt*.8)
	if is_instance_valid(void_overlay): void_overlay.color=Color(.55,.04,.04,maxf(void_red,hit_flash))
	stream_step(dt)
	if not lan_mode: advance_decay(dt)
	if not lan_mode: advance_falling_trees(dt)
	if not lan_mode: advance_grass(dt)
	if not lan_mode: advance_sand_authority(dt)
	advance_water(dt)
	if not lan_mode: update_apples(dt)
	else:
		lan_drop_render_timer+=dt
		if lan_drop_render_timer>=.2:
			lan_drop_render_timer=0.0
			render_lan_ground_drops()
	if not lan_mode: advance_plantings(dt)
	if not lan_mode: advance_crops(dt)
	if not lan_mode: advance_goblin(dt)
	if not lan_mode and is_instance_valid(mob_manager): _performance_advance_animals(dt)
	if not ui_blocks_input:
		advance_mining(dt)
		refresh_mining_view(dt)
	if is_instance_valid(local_camera_view):local_camera_view.update_view(dt)
	if not lan_mode: advance_bow(dt)
	else:advance_lan_bow_visuals(dt)
	advance_torches(dt)
	advance_lava_lights(dt)
	advance_signs(dt)
	if player.position.y<=float(MIN_Y)-14.0:
		if lan_mode and is_instance_valid(lan) and not lan.hosting:
			apply_damage(health,"Vazio")
			return
		player.position=respawn_position()
		ensure_near(player.position)
		player.velocity=Vector3.ZERO
		fall_tracking=false
		edge_anchor=false
		health=100
		reset_survival()
		update_health()
		hit_text="Você voltou do vazio."
	hud_timer+=dt
	if hud_timer>=.25:
		hud_timer=0.0
		update_target()
		hud_update()

# A single mesh per stage. Jagged branches thicken and spread across the struck face.
# Pale outline + dark core read against light/dark blocks without relying on hue.
func append_crack_line(st: SurfaceTool,a: Vector2,b: Vector2,width: float,depth: float,col: Color) -> void:
	var perp: Vector2=(b-a).orthogonal().normalized()*width*.5
	var quad: Array[Vector3]=[
		Vector3(a.x-perp.x,a.y-perp.y,depth),
		Vector3(b.x-perp.x,b.y-perp.y,depth),
		Vector3(b.x+perp.x,b.y+perp.y,depth),
		Vector3(a.x+perp.x,a.y+perp.y,depth)]
	st.set_normal(Vector3.BACK)
	st.set_color(col)
	for idx: int in [0,1,2,0,2,3]: st.add_vertex(quad[idx])

func make_crack_stage(stage: int) -> ArrayMesh:
	# Each branch is a chain of irregular segments; each stage includes all earlier ones.
	var branches: Array=[
		[Vector2(-.04,.02),Vector2(.05,-.075),Vector2(.12,-.04),Vector2(.25,-.16)],
		[Vector2(.05,-.075),Vector2(-.09,-.21),Vector2(-.18,-.18),Vector2(-.26,-.42)],
		[Vector2(-.04,.02),Vector2(-.14,.10),Vector2(-.17,.24),Vector2(-.39,.40)],
		[Vector2(.12,-.04),Vector2(.19,.09),Vector2(.33,.13),Vector2(.45,.30)],
		[Vector2(-.14,.10),Vector2(-.31,.03),Vector2(-.45,-.06)],
		[Vector2(.25,-.16),Vector2(.32,-.32),Vector2(.46,-.36)],
		[Vector2(-.17,.24),Vector2(.01,.29),Vector2(.07,.45)],
		[Vector2(-.09,-.21),Vector2(.04,-.30),Vector2(.02,-.46)],
		[Vector2(.19,.09),Vector2(.12,.22),Vector2(.27,.35),Vector2(.24,.46)],
		[Vector2(-.31,.03),Vector2(-.32,-.13),Vector2(-.44,-.25)]]
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in range(mini(branches.size(),(stage+1)*2)):
		var points: Array=branches[k]
		for i in range(points.size()-1):
			append_crack_line(st,points[i],points[i+1],.023+float(stage)*.002,0.0,Color("#f1e9dc"))
			append_crack_line(st,points[i],points[i+1],.012+float(stage)*.002,.001,Color("#211d1a"))
	return st.commit()

func prepare_mining_feedback() -> void:
	for stage in range(CRACK_STAGES): crack_meshes.append(make_crack_stage(stage))
	var crack_mat:=StandardMaterial3D.new()
	crack_mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	crack_mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	crack_mat.vertex_color_use_as_albedo=true
	crack_overlay=MeshInstance3D.new()
	crack_overlay.name="MiningCrackOverlay"
	crack_overlay.mesh=crack_meshes[0]
	crack_overlay.material_override=crack_mat
	crack_overlay.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(crack_overlay)
	crack_overlay.hide()
	mining_view=Node3D.new()
	mining_view.name="FirstPersonMiningView"
	camera.add_child(mining_view)
	mining_view.position=MINING_VIEW_IDLE
	var arm_builder:=SurfaceTool.new()
	arm_builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool_box(arm_builder,Vector3(0,.06,0),Vector3(.14,.28,.15),Color("#705239"))
	tool_box(arm_builder,Vector3(0,.225,-.015),Vector3(.14,.11,.14),Color("#c69a74"))
	arm_builder.generate_normals()
	var held_mat:=StandardMaterial3D.new()
	held_mat.vertex_color_use_as_albedo=true
	held_mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	held_mat.roughness=.9
	mining_view_arm=MeshInstance3D.new()
	mining_view_arm.name="Arm"
	mining_view_arm.mesh=arm_builder.commit()
	mining_view_arm.material_override=held_mat
	mining_view_arm.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mining_view.add_child(mining_view_arm)
	mining_view_tool=MeshInstance3D.new()
	mining_view_tool.name="HeldTool"
	mining_view_tool.material_override=held_mat
	mining_view_tool.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mining_view_tool.position=Vector3(-.025,.36,-.035)
	mining_view_tool.rotation.z=.16
	mining_view.add_child(mining_view_tool)
	mining_view_tool.hide()
	mining_view_wall_query.shape=mining_view_wall_box
	mining_view_wall_query.collision_mask=1
	mining_view_wall_query.collide_with_bodies=true
	mining_view_wall_query.collide_with_areas=false
	mining_view_wall_query.margin=.025
	mining_view_wall_query.exclude=[player.get_rid()]
	mining_view_wall_ray.collision_mask=1
	mining_view_wall_ray.exclude=[player.get_rid()]
	mining_view_wall_ray.collide_with_areas=false
	mining_view_local_bounds=mining_view_arm.transform*mining_view_arm.mesh.get_aabb()
	mining_view.hide()
	prepare_mining_debris()

func debris_visual_kind(kind: int) -> int:
	if kind==GLASS or dropped_block_meshes.has(kind): return kind
	if kind==FURNACE: return STONE
	if kind==TORCH: return WOOD
	# Wooden structures reuse the timber atlas tile rather than a generic gray cube.
	return PLANKS

func prepare_mining_debris() -> void:
	mining_debris_glass_mesh.size=Vector3(.32,.32,.32)
	for i in range(DEBRIS_POOL_GROUPS):
		var multi:=MultiMesh.new()
		multi.transform_format=MultiMesh.TRANSFORM_3D
		multi.mesh=dropped_block_meshes[WOOD]
		multi.instance_count=DEBRIS_GROUP_CAPACITY
		multi.visible_instance_count=0
		var node:=MultiMeshInstance3D.new()
		node.name="MiningDebris%d" % i
		node.multimesh=multi
		node.material_override=material
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
		node.hide()
		mining_debris_nodes.append(node)
		mining_debris_groups.append({"kind":AIR,"serial":0,"particles":[]})

func paint_mining_debris_group(index: int) -> void:
	var particles: Array=mining_debris_groups[index]["particles"]
	var node:=mining_debris_nodes[index]
	node.multimesh.visible_instance_count=particles.size()
	node.visible=not particles.is_empty()
	for i in range(particles.size()):
		var part: Dictionary=particles[i]
		var shrink: float=clampf(float(part["life"])/.14,.05,1.0)
		var basis:=Basis.from_euler(part["rotation"]).scaled(Vector3.ONE*float(part["size"])*shrink)
		node.multimesh.set_instance_transform(i,Transform3D(basis,part["position"]))

func emit_mining_debris(cell: Vector3i,broken_kind: int,hit_normal: Vector3=Vector3.UP) -> void:
	if broken_kind in [AIR,BEDROCK,WATER] or mining_debris_nodes.is_empty(): return
	var visual_kind:=debris_visual_kind(broken_kind)
	var index: int=-1
	var first_empty: int=-1
	var oldest: int=0
	for i in range(mining_debris_groups.size()):
		var state: Dictionary=mining_debris_groups[i]
		var parts: Array=state["particles"]
		if not parts.is_empty() and int(state["kind"])==visual_kind:
			index=i
			break
		if parts.is_empty() and first_empty<0: first_empty=i
		if int(state["serial"])<int(mining_debris_groups[oldest]["serial"]): oldest=i
	if index<0: index=first_empty if first_empty>=0 else oldest
	var group: Dictionary=mining_debris_groups[index]
	var particles: Array=group["particles"]
	var node:=mining_debris_nodes[index]
	if int(group["kind"])!=visual_kind:
		particles.clear()
		group["kind"]=visual_kind
		node.multimesh.visible_instance_count=0
		node.multimesh.mesh=mining_debris_glass_mesh if visual_kind==GLASS else dropped_block_meshes[visual_kind]
		node.material_override=glass_material if visual_kind==GLASS else material
	# Bound lifetime and memory even during very rapid successive block breaks.
	while particles.size()+DEBRIS_BURST_COUNT>DEBRIS_GROUP_CAPACITY: particles.pop_front()
	mining_debris_serial+=1
	group["serial"]=mining_debris_serial
	var rng:=RandomNumberGenerator.new()
	rng.seed=hash([cell,mining_debris_serial])
	var normal:=hit_normal.normalized() if hit_normal.length_squared()>.01 else Vector3.UP
	var origin:=Vector3(cell)+Vector3.ONE*.5+normal*.27
	for i in range(DEBRIS_BURST_COUNT):
		var scatter:=Vector3(rng.randf_range(-.15,.15),rng.randf_range(-.15,.15),rng.randf_range(-.15,.15))
		var velocity:=Vector3(rng.randf_range(-1.6,1.6),rng.randf_range(.55,2.35),rng.randf_range(-1.6,1.6))+normal*.95
		var turn:=Vector3(rng.randf_range(-4.0,4.0),rng.randf_range(-4.0,4.0),rng.randf_range(-4.0,4.0))
		particles.append({"position":origin+scatter,"velocity":velocity,"rotation":turn*.2,"spin":turn,"life":rng.randf_range(.30,.48),"size":rng.randf_range(.22,.37)})
	paint_mining_debris_group(index)

func advance_mining_debris(dt: float) -> void:
	if mining_debris_nodes.is_empty(): return
	for i in range(mining_debris_groups.size()):
		var particles: Array=mining_debris_groups[i]["particles"]
		if particles.is_empty(): continue
		for j in range(particles.size()-1,-1,-1):
			var part: Dictionary=particles[j]
			part["life"]=float(part["life"])-dt
			if float(part["life"])<=0.0:
				particles.remove_at(j)
				continue
			var velocity: Vector3=part["velocity"]
			velocity.y-=8.0*dt
			part["velocity"]=velocity
			part["position"]=Vector3(part["position"])+velocity*dt
			part["rotation"]=Vector3(part["rotation"])+Vector3(part["spin"])*dt
		paint_mining_debris_group(i)

func update_mining_crack(progress: float,hit_point: Vector3,hit_normal: Vector3) -> void:
	if not is_instance_valid(crack_overlay) or hit_normal.length_squared()<.01: return
	var stage: int=clampi(floori(progress*float(CRACK_STAGES)),0,CRACK_STAGES-1)
	if crack_stage!=stage:
		crack_stage=stage
		crack_overlay.mesh=crack_meshes[stage]
	var normal:=hit_normal.normalized()
	var right:=Vector3.UP.cross(normal).normalized() if absf(normal.y)<.9 else Vector3.RIGHT
	var up:=normal.cross(right).normalized()
	var center:=Vector3(mining_cell)+Vector3.ONE*.5
	# Non-cubic decorations use a compact local crack on their real contact surface.
	var compact: bool=mining_kind in STRUCTURE_BLOCKS and mining_kind!=FURNACE
	if compact:
		center=hit_point
	else:
		center+=normal*(hit_point-center).dot(normal)
	var face_scale: float=.25 if compact else 1.0
	crack_overlay.global_transform=Transform3D(Basis(right,up,normal).scaled(Vector3.ONE*face_scale),center+normal*.009)
	crack_overlay.show()

func reset_mining_feedback() -> void:
	crack_stage=-1
	if is_instance_valid(crack_overlay): crack_overlay.hide()
	if is_instance_valid(mining_view):
		# No teleport back through nearby terrain during input cancellation;
		# the next physics update safely returns the idle pose.
		mining_view_pose_position=MINING_VIEW_IDLE
		mining_view_pose_rotation=Vector3.ZERO

func refresh_mining_view(dt: float) -> void:
	if not is_instance_valid(mining_view): return
	if Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED or menu_open or command_open or inventory_open or lan_exit_pending:
		cancel_food_eating()
		mining_view.hide()
		return
	update_mining_view_pose(dt)

func begin_food_eating(kind:int)->void:
	# This method is presentation-only: caller already committed stock/hunger.
	if kind not in EDIBLE_CROPS and kind!=ITEM_APPLE:return
	if menu_open or command_open or inventory_open or sleep_phase!=0 or lan_exit_pending or lan_disconnected:return
	var held:=selected_material()
	if held!=kind and held!=AIR and not (kind==ITEM_VEGETABLE_STEW and held==ITEM_WOOD_BOWL):return
	food_eat_kind=kind
	food_eat_slot=selected
	food_eat_elapsed=0.0
	food_eat_beats=0

func cancel_food_eating()->void:
	food_eat_kind=AIR
	food_eat_elapsed=0.0
	food_eat_beats=0

static func food_bite_weight(elapsed:float)->float:
	# Three visible lift/return arcs. Rounded apex, no instantaneous snap.
	var phase:=fposmod(elapsed,.44)/.44
	return pow(sin(PI*phase),1.35)

func advance_food_eating(dt:float)->float:
	if food_eat_kind==AIR:return 0.0
	var held:=selected_material()
	if selected!=food_eat_slot or (held!=food_eat_kind and held!=AIR and not (food_eat_kind==ITEM_VEGETABLE_STEW and held==ITEM_WOOD_BOWL)) or mining_kind!=AIR:
		cancel_food_eating()
		return 0.0
	food_eat_elapsed=minf(FOOD_EAT_DURATION,food_eat_elapsed+maxf(0.0,dt))
	while food_eat_beats<FOOD_EAT_BEATS.size() and food_eat_elapsed>=FOOD_EAT_BEATS[food_eat_beats]:
		food_eat_beats+=1
		# The dedicated SFX patch supplies this callback; one invocation per bite.
		if has_method("notify_food_chew"):call("notify_food_chew")
	if food_eat_elapsed>=FOOD_EAT_DURATION:
		cancel_food_eating()
		return 0.0
	return food_bite_weight(food_eat_elapsed)

func update_mining_view_pose(dt: float) -> void:
	var bite:=advance_food_eating(dt)
	var held: int=creative_held_kind()
	if not creative_mode and stock(held)<=0: held=AIR
	# Even the LAST apple remains visible during the accepted bite.
	if food_eat_kind!=AIR:held=food_eat_kind
	if mining_view_kind!=held:
		mining_view_kind=held
		configure_held_visual(mining_view_tool,held)
		mining_view_local_bounds=mining_view_arm.transform*mining_view_arm.mesh.get_aabb()
		if mining_view_tool.visible and mining_view_tool.mesh!=null:
			mining_view_local_bounds=mining_view_local_bounds.merge(mining_view_tool.transform*mining_view_tool.mesh.get_aabb())
	var strike:=0.0
	if mining_kind!=AIR:
		var duration:=mining_seconds(mining_kind,mining_item)
		if lan_mode: duration=LAN_SESSION.mining_duration(mining_kind,mining_network_tool)+.12
		var cycle: float=maxf(.10,minf(.38,duration))
		strike=sin(PI*fposmod(mining_elapsed,cycle)/cycle)
	# Swing from the lower-right corner toward the block; return to rest between hits.
	var target_position:=MINING_VIEW_IDLE+Vector3(-.21,.105,-.09)*strike
	var target_rotation:=Vector3(-.64,0,.70)*strike
	if food_eat_kind!=AIR:
		target_position=MINING_VIEW_IDLE+Vector3(-.35,.39,.34)*bite
		target_rotation=Vector3(-.78,.18,.55)*bite
	var response: float=clampf(dt*22.0,0.0,1.0)
	mining_view_pose_position=mining_view_pose_position.lerp(target_position,response)
	mining_view_pose_rotation=mining_view_pose_rotation.lerp(target_rotation,response)
	var pose:=Transform3D(Basis.from_euler(mining_view_pose_rotation),mining_view_pose_position)
	# Include the entire animated arm and held mesh, their route back
	# toward the camera, and the downward retreat. Scaling this camera-local
	# volume gives nested conservative bounds even for angled slabs/roofs.
	var box:=pose*mining_view_local_bounds
	box=box.merge(AABB(box.position-Vector3.UP*VIEW_WALL_RETRACT_Y,box.size)).expand(Vector3.ZERO)
	var safe:=mining_view_wall_clearance(box)
	# Clamp inward immediately: interpolation through a wall is not safe.
	# The return is eased over several ticks as the wall moves away.
	mining_view_clearance=minf(safe,move_toward(mining_view_clearance,safe,dt*5.0))
	if mining_view_clearance<VIEW_WALL_MIN_VISIBLE:
		mining_view.hide()
		return
	mining_view.show()
	var retreat:=Vector3.DOWN*VIEW_WALL_RETRACT_Y*(1.0-mining_view_clearance)
	mining_view.position=(mining_view_pose_position+retreat)*mining_view_clearance
	mining_view.rotation=mining_view_pose_rotation
	mining_view.scale=Vector3.ONE*mining_view_clearance

func mining_view_wall_clearance(box:AABB)->float:
	# A concave sector collider can report no overlap once the centre of
	# the test box is already behind a one-sided triangle (notably a side
	# wall). Full voxel solids therefore also constrain our expanding
	# camera-centred AABB analytically, independent of triangle winding.
	var camera_pos:=camera.global_position
	var world_box:=camera.global_transform*box
	var cells:=world_box.grow(.025)
	var cap:=1.0
	var partial:=false
	for x in range(floori(cells.position.x),floori(cells.end.x)+1):
		for y in range(floori(cells.position.y),floori(cells.end.y)+1):
			for z in range(floori(cells.position.z),floori(cells.end.z)+1):
				var cell:=Vector3i(x,y,z)
				var kind:=solid_at(cell)
				if kind in VIEW_WALL_FULL_BLOCKS:
					var obstacle:=AABB(Vector3(cell),Vector3.ONE).grow(.025)
					var required:=0.0
					for axis in range(3):
						if camera_pos[axis]<obstacle.position[axis]:
							var span:=world_box.end[axis]-camera_pos[axis]
							required=maxf(required,(obstacle.position[axis]-camera_pos[axis])/span if span>.00001 else INF)
						elif camera_pos[axis]>obstacle.end[axis]:
							var span:=camera_pos[axis]-world_box.position[axis]
							required=maxf(required,(camera_pos[axis]-obstacle.end[axis])/span if span>.00001 else INF)
					cap=minf(cap,maxf(0.0,required-.005))
				elif kind in STRUCTURE_BLOCKS or kind==FARMLAND:partial=true
	if cap<VIEW_WALL_MIN_VISIBLE:return cap
	var space:=get_world_3d().direct_space_state
	# A ray fan is only needed next to partial geometry. It catches thin
	# sides while the volume query covers interior faces/corners. Do not
	# replace inclined roofs or slabs with full block collision.
	if partial:
		mining_view_wall_ray.from=camera_pos
		for i in range(8):
			var tip:=box.get_endpoint(i)
			var endpoint:=camera.global_transform*(tip*cap)
			var length:=camera_pos.distance_to(endpoint)
			if length<.001:continue
			mining_view_wall_ray.to=endpoint
			var hit:=space.intersect_ray(mining_view_wall_ray)
			if not hit.is_empty():
				cap=minf(cap,cap*maxf(0.0,(camera_pos.distance_to(hit.position)-.025)/length))
				if cap<VIEW_WALL_MIN_VISIBLE:return cap
	# One reusable query in the open; bounded extra refinements only
	# next to real colliders. No changes to world/character physics.
	if mining_view_wall_fits(space,box,cap):return cap
	var lo:=0.0
	var hi:=cap
	for i in range(4):
		var mid:=(lo+hi)*.5
		if mining_view_wall_fits(space,box,mid):lo=mid
		else:hi=mid
	return lo

func mining_view_wall_fits(space:PhysicsDirectSpaceState3D,box:AABB,factor:float)->bool:
	mining_view_wall_box.size=box.size*factor
	var offset:=Transform3D(Basis.IDENTITY,box.get_center()*factor)
	mining_view_wall_query.transform=camera.global_transform*offset
	return space.intersect_shape(mining_view_wall_query,1).is_empty()

func mining_seconds(kind: int,tool: int) -> float:
	return LAN_SESSION.mining_duration(kind,tool if tool_remaining(tool)>0 else 0)

func mining_target_allowed(p: Vector3i,kind: int) -> bool:
	if lan_mode and is_instance_valid(lan) and not lan.hosting and not lan.local_mining_allowed:return false
	if selected_material() in [ITEM_WOOD_SWORD,ITEM_STONE_SWORD]: return false
	if kind in [AIR,BEDROCK,WATER,LAVA]: return false
	if lan_mode and kind not in LAN_SESSION.BLOCKS: return false
	if kind==CHEST and chest_break_plan(p).is_empty():return false
	if kind==FURNACE and FURNACE_QUEUE.has_contents(furnace_states.get(p,{})): return false
	return true

func reset_mining_retry() -> void:
	mining_retry_kind=AIR
	mining_retry_count=0
	mining_retry_cooldown=0.0

func arm_mining_hold() -> void:
	mining_hold_active=true
	mining_hold_item=selected_material()
	mining_hold_slot=selected
	reset_mining_retry()

func start_mining(p: Vector3i) -> bool:
	if lan_mode and is_instance_valid(lan) and not lan.hosting and not lan.local_mining_allowed:
		cancel_mining()
		hit_text="O anfitrião bloqueou sua quebra de blocos."
		hud_update()
		return false
	if selected_material() in [ITEM_WOOD_SWORD,ITEM_STONE_SWORD]:
		cancel_mining()
		hit_text="Espada serve para combate, não para quebrar blocos."
		return false
	var kind:=block_at(p)
	if not mining_target_allowed(p,kind):
		hit_text="Sem espaço no chão para soltar todo o baú. Recolha itens antes." if kind==CHEST else ("Recolha o produto antes de quebrar a fornalha." if kind==FURNACE else "Não escavável")
		return false
	arm_mining_hold()
	# A prior LAN finish can still be awaiting block+tool confirmation. Do not
	# send another begin with stale inventory even if the user clicks again.
	if not mining_finish_pending.is_empty(): return true
	return begin_mining_target(p,kind)

func begin_mining_target(p: Vector3i,kind: int) -> bool:
	if not mining_target_allowed(p,kind): return false
	mining_cell=p
	mining_elapsed=0.0
	mining_item=selected_material()
	mining_kind=kind
	mining_network_token=0
	mining_rebuild_ms=-10000
	mining_gap_elapsed=0.0
	reset_mining_feedback()
	if lan_mode and is_instance_valid(lan):
		# Recompute the effective tool after every host-confirmed finish, including breakage.
		mining_network_tool=mining_item if mining_item in LAN_SESSION.STORE.MINING_TOOL_IDS and stock(mining_item)>0 else 0
		if lan.has_method("mining_feedback_for"):
			mining_network_token=int(lan.call("request_mining_begin",p,mining_network_tool))
		else:lan.call("request_mining_begin",p,mining_network_tool) # isolated legacy test façade
	return true

func cancel_mining(end_hold: bool=true) -> void:
	if mining_kind!=AIR and lan_mode and is_instance_valid(lan):
		if mining_network_token>0:lan.call("request_mining_cancel",mining_network_token)
		else:lan.call("request_mining_cancel")
	mining_network_token=0
	mining_kind=AIR
	mining_elapsed=0.0
	if end_hold:
		mining_hold_active=false
		mining_hold_slot=0
		reset_mining_retry()
		# Menus/release must cancel a still-live early FINISH ticket immediately.
		# Keep pending confirmation until the host tells us whether it already
		# committed (the reliable commit cannot be undone).
		if not mining_finish_pending.is_empty() and is_instance_valid(lan):
			var token:=int(mining_finish_pending.get("token",0))
			if token>0 and not bool(mining_finish_pending.get("cancel_sent",false)):
				var feedback:Dictionary=lan.call("mining_feedback_for",token)
				if str(feedback.get("status","")) not in ["done","changed","denied","cancelled","chest_no_space"]:
					mining_finish_pending["cancel_sent"]=true
					lan.call("request_mining_cancel",token)
	# Already submitted successful finishes are confirmed, never replayed.
	reset_mining_feedback()

func mining_retry_target(cell:Vector3i,kind:int) -> void:
	if not mining_hold_active:
		cancel_mining()
		return
	if mining_retry_cell!=cell or mining_retry_kind!=kind:
		mining_retry_count=0
		mining_retry_cell=cell
		mining_retry_kind=kind
	mining_retry_count+=1
	mining_retry_cooldown=MINING_RETRY_COOLDOWN
	cancel_mining(false)
	hit_text="LAN: tentando novamente." if mining_retry_count<2 else "LAN: mire outro bloco para continuar."

func mining_hit_matches(hit:Dictionary,cell:Vector3i) -> bool:
	if hit.is_empty() or not is_instance_valid(hit.get("collider")):return false
	var collider:Object=hit.collider
	if collider==goblin or collider.has_meta("lan_peer") or collider.has_meta("sapling_cell") or collider.has_meta("crop_cell") or collider.has_meta("creature_id"):return false
	var point:Vector3=hit.position-hit.normal*.015
	return Vector3i(floori(point.x),floori(point.y),floori(point.z))==cell

func mining_rebuild_gap(cell:Vector3i,kind:int,hit:Dictionary={}) -> bool:
	if Time.get_ticks_msec()-mining_rebuild_ms>MINING_RAY_GRACE_MS or block_at(cell)!=kind:return false
	var origin:=camera.global_position
	var forward:Vector3=-camera.global_transform.basis.z
	var intersection:Variant=AABB(Vector3(cell),Vector3.ONE).intersects_segment(origin,origin+forward*5.0)
	if not intersection is Vector3:return false
	if hit.is_empty() or not is_instance_valid(hit.get("collider")):return true
	# A real ray may pass momentarily through the replaced shape and hit
	# something BEHIND it; never delay an actual nearer/different aim.
	var point:Vector3=hit.position
	var toward:=point-origin
	return toward.length()>.01 and toward.normalized().dot(forward)>.999 and toward.length()>origin.distance_to(intersection)+.05

func mining_emit_confirmed(pending:Dictionary) -> void:
	var cell:Vector3i=pending["cell"]
	var tool:=int(pending["tool"])
	if block_at(cell)==AIR:
		var broken_kind:=int(pending["kind"])
		if broken_kind in STRUCTURE_BLOCKS and broken_kind not in [CHEST,FURNACE,TORCH,RABBIT_RUG]:
			play_break_sfx(broken_kind,cell)
		emit_mining_debris(cell,broken_kind,pending.get("normal",Vector3.UP))
		if int(pending["kind"])==GLASS:
			hit_text="Vidro estilhaçado! Não pode ser recuperado."
		elif not LAN_SESSION.mining_yields(int(pending["kind"]),tool):
			hit_text="LAN: quebrou "+item_name(int(pending["kind"])).to_lower()+". Sem material: use uma picareta."

# A tool disappearing due to the pending mine's last use is not a user
# selection change. Wait for the authoritative DONE, then continue bare-handed
# in the same physical slot; dropping/selecting another slot still cancels.
func mining_pending_break_candidate()->bool:
	return mining_hold_active and selected==mining_hold_slot and selected_material()==AIR and int(mining_finish_pending.get("tool",0))==mining_hold_item and mining_hold_item in LAN_SESSION.STORE.MINING_TOOL_IDS and int(mining_finish_pending.get("uses",0))==1

func mining_adopt_confirmed_break(pending:Dictionary)->void:
	if mining_hold_active and selected==mining_hold_slot and selected_material()==AIR and int(pending.get("tool",0))==mining_hold_item and mining_hold_item in LAN_SESSION.STORE.MINING_TOOL_IDS and int(pending.get("uses",0))==1 and stock(mining_hold_item)==int(pending.get("count",0))-1:
		mining_hold_item=AIR

func confirm_mining_finish(dt:float,held:bool=false,hit:Dictionary={}) -> bool:
	if mining_finish_pending.is_empty():return true
	var pending:Dictionary=mining_finish_pending
	var cell:Vector3i=pending["cell"]
	var tool:=int(pending["tool"])
	var kind:=int(pending["kind"])
	var token:=int(pending.get("token",0))
	var block_changed:bool=block_at(cell)!=kind
	var tool_changed:bool=tool==0 or tool_remaining(tool)!=int(pending["uses"]) or stock(tool)!=int(pending["count"])
	if token>0 and is_instance_valid(lan) and lan.has_method("mining_feedback_for"):
		var feedback:Dictionary=lan.call("mining_feedback_for",token)
		var status:=str(feedback.get("status",""))
		# A DONE acknowledgement follows the reliable block and tool commits.
		# It distinguishes our own break from another player's identical edit.
		if status=="done":
			mining_adopt_confirmed_break(pending)
			mining_emit_confirmed(pending)
			mining_finish_pending.clear()
			reset_mining_retry()
			return true
		if status=="cancelled":
			mining_finish_pending.clear()
			return true
		if status=="changed" and block_changed:
			mining_finish_pending.clear()
			reset_mining_retry()
			return true
		if status=="chest_no_space":
			mining_finish_pending.clear()
			cancel_mining()
			hit_text="Sem espaço no chão para soltar todo o baú. Recolha itens antes."
			hud_update()
			return false
		if status=="denied" or status=="changed":
			# A changed block can be received a frame after the feedback. The
			# bounded cooldown prevents a new ticket against a stale collider.
			mining_finish_pending.clear()
			mining_retry_target(cell,kind)
			return false
		var matches:=held and mining_hold_active and mining_hit_matches(hit,cell)
		var gap:=held and mining_hold_active and mining_rebuild_gap(cell,kind,hit)
		if not matches and not gap and not bool(pending.get("cancel_sent",false)):
			pending["cancel_sent"]=true
			lan.call("request_mining_cancel",token)
		if status=="early" and Time.get_ticks_msec()<int(feedback.get("ready_at",0)) and not bool(pending.get("cancel_sent",false)):
			# The explicit host deadline bounds waiting even for a slow hand
			# ticket; do not spend the lost-reply timeout while it is known live.
			pending["elapsed"]=0.0
		if status=="early" and matches and not bool(pending.get("cancel_sent",false)) and Time.get_ticks_msec()>=int(feedback.get("ready_at",0)):
			var retries:=int(pending.get("retries",0))
			if retries<MINING_SAME_TICKET_RETRIES:
				pending["retries"]=retries+1
				pending["elapsed"]=0.0
				# Same live server ticket, never start another timer or spend
				# anything until it confirms the original FINISH.
				lan.call("request_mining_finish",cell,tool,token)
			else:
				lan.call("request_mining_cancel",token)
				mining_finish_pending.clear()
				mining_retry_target(cell,kind)
				return false
	else:
		# Compatibility for isolated recording test façades; real peers use
		# the serial acknowledgement above.
		if block_changed and tool_changed:
			mining_adopt_confirmed_break(pending)
			mining_emit_confirmed(pending)
			mining_finish_pending.clear()
			reset_mining_retry()
			return true
	pending["elapsed"]=float(pending["elapsed"])+maxf(0.0,dt)
	if pending["elapsed"]>=MINING_CONFIRM_TIMEOUT:
		if token>0 and is_instance_valid(lan):lan.call("request_mining_cancel",token)
		mining_finish_pending.clear()
		mining_retry_target(cell,kind)
	return false

func mining_ray() -> Dictionary:
	var origin:=camera.global_position
	var q:=PhysicsRayQueryParameters3D.create(origin,origin-camera.global_transform.basis.z*5.0,7|TORCH_RAY_LAYER,[player.get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(q)

func advance_mining(dt: float) -> void:
	var held: bool=Input.mouse_mode==Input.MOUSE_MODE_CAPTURED and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	# This also services an outstanding LAN confirmation after releasing the mouse.
	if not mining_hold_active and mining_kind==AIR and mining_finish_pending.is_empty(): return
	step_mining_hold(dt,held,mining_ray() if held and mining_hold_active else {})

func step_mining_hold(dt: float,held: bool,hit: Dictionary) -> void:
	if not held or selected!=mining_hold_slot or (selected_material()!=mining_hold_item and not mining_pending_break_candidate()):
		cancel_mining()
		confirm_mining_finish(dt)
		return
	if not confirm_mining_finish(dt,held,hit) or not mining_hold_active:return
	# Denied/cancelled/changed tickets never enable the new hand tool.
	if selected!=mining_hold_slot or selected_material()!=mining_hold_item:
		cancel_mining()
		return
	mining_retry_cooldown=maxf(0.0,mining_retry_cooldown-maxf(0.0,dt))
	if hit.is_empty():
		# Pause only a recently rebuilt collider while our real aim still
		# intersects the unchanged logical target; no progress during a gap.
		if mining_kind!=AIR:
			mining_gap_elapsed+=maxf(0.0,dt)
			if mining_gap_elapsed>float(MINING_RAY_GRACE_MS)*.001 or not mining_rebuild_gap(mining_cell,mining_kind):cancel_mining(false)
		return
	if not is_instance_valid(hit.get("collider")) or hit.collider==goblin or hit.collider.has_meta("lan_peer") or hit.collider.has_meta("sapling_cell") or hit.collider.has_meta("crop_cell") or hit.collider.has_meta("creature_id") or hit.collider.has_meta("grass_tuft_sector"):
		# Another actor can cross the ray during a held mining gesture; only
		# pause the mining ticket. Never turn a held click into combat/harvest.
		if lan_mode:
			if mining_kind!=AIR: cancel_mining(false)
		else: cancel_mining()
		return
	var point: Vector3=hit.position-hit.normal*.015
	var cell:=Vector3i(floori(point.x),floori(point.y),floori(point.z))
	var kind:=block_at(cell)
	if mining_kind!=AIR and (mining_cell!=cell or kind!=mining_kind):
		if mining_cell!=cell and mining_rebuild_gap(mining_cell,mining_kind,hit):
			mining_gap_elapsed+=maxf(0.0,dt)
			if mining_gap_elapsed<=float(MINING_RAY_GRACE_MS)*.001:return
		# Never carry progress or the previous host ticket to another target.
		cancel_mining(false)
	if mining_kind==AIR:
		if not mining_target_allowed(cell,kind): return
		if mining_retry_cooldown>0.0: return
		if mining_retry_kind!=AIR:
			if cell!=mining_retry_cell or kind!=mining_retry_kind: reset_mining_retry()
			elif mining_retry_count>=2: return
		begin_mining_target(cell,kind)
		return # do not credit elapsed until the next physics frame
	if not mining_target_allowed(cell,kind):
		cancel_mining(false)
		return
	mining_gap_elapsed=0.0
	mining_elapsed+=dt
	var duration:=mining_seconds(mining_kind,mining_item)
	if lan_mode:duration=LAN_SESSION.mining_duration(mining_kind,mining_network_tool)+.12
	if mining_network_token>0 and is_instance_valid(lan):
		var feedback:Dictionary=lan.call("mining_feedback_for",mining_network_token)
		var status:=str(feedback.get("status",""))
		if status in ["denied","changed","cancelled"] or (status in ["","pending"] and mining_elapsed>maxf(duration,MINING_CONFIRM_TIMEOUT)):
			mining_retry_target(mining_cell,mining_kind)
			return
		# Local physics may catch up faster than wall time during a mesh
		# rebuild. Only finish after the host has acknowledged BEGIN and
		# its measured duration has safely elapsed.
		if status not in ["begun","early"] or Time.get_ticks_msec()<int(feedback.get("ready_at",0)):
			var ratio:=minf(.99,mining_elapsed/duration)
			update_mining_crack(ratio,hit.position,hit.normal)
			hit_text="Escavando %s: %d%%" % [item_name(mining_kind),floori(100.0*ratio)]
			return
	if mining_elapsed>=duration:
		if lan_mode:
			if is_instance_valid(lan):
				mining_finish_pending={"cell":mining_cell,"kind":mining_kind,"tool":mining_network_tool,"uses":tool_remaining(mining_network_tool),"count":stock(mining_network_tool),"elapsed":0.0,"normal":hit.normal,"token":mining_network_token,"retries":0}
				if mining_network_token>0:lan.call("request_mining_finish",mining_cell,mining_network_tool,mining_network_token)
				else:lan.call("request_mining_finish",mining_cell,mining_network_tool)
			else: mining_hold_active=false
			mining_kind=AIR
			mining_elapsed=0.0
			reset_mining_feedback()
			return
		var result:=player_dig_block(mining_cell)
		if result!=AIR:
			emit_mining_debris(mining_cell,mining_kind,hit.normal)
			hit_text="Vidro estilhaçado! Não pode ser recuperado." if result==GLASS else "Quebrou "+item_name(result).to_lower()+ (". Recolha no chão." if LAN_SESSION.mining_yields(result,mining_item if tool_remaining(mining_item)>0 else 0) else ". Sem material: use uma picareta.")
			if mining_item in NEW_TOOLS and mining_item not in GEAR_ITEMS and tool_remaining(mining_item)>0:
				var last_use:=tool_remaining(mining_item)==1
				wear_tool(mining_item)
				if last_use and mining_hold_active and selected==mining_hold_slot and selected_material()==AIR:
					mining_hold_item=AIR
		# Failed/blocked targets must not keep issuing mining attempts on a held click.
		cancel_mining(result==AIR)
	else:
		update_mining_crack(mining_elapsed/duration,hit.position,hit.normal)
		hit_text="Escavando %s: %d%%" % [item_name(mining_kind),floori(100.0*mining_elapsed/duration)]

func select_block_kind(kind: int) -> bool:
	if kind not in [GRASS,DIRT,STONE,WOOD,LEAVES,PLANKS,WORKBENCH,DOOR,WINDOW_DOOR,RABBIT_RUG,WOOD_FENCE,WOOD_GATE,WOOD_LADDER,CHEST,FURNACE,TORCH,WOOD_STAIRS,COAL_ORE,IRON_ORE,BED,BED_LEATHER,SAND,GLASS,HAY_BLOCK,WOOD_SLAB,WOOD_ROOF,WOOD_SIGN]+SPECIES.EXTRA_PLACEABLE or stock(kind)<=0:
		hit_text="Você não tem esse bloco no inventário."
		return false
	var slot:=slot_items.find(kind)
	if slot>=0:
		selected=slot+1
		hud_update()
		return true
	return assign_slot(selected,kind)

func try_toggle_structure() -> bool:
	if Input.is_physical_key_pressed(KEY_SHIFT): return false
	var origin:=camera.global_position
	var q:=PhysicsRayQueryParameters3D.create(origin,origin-camera.global_transform.basis.z*5.0,1,[player.get_rid()])
	var hit:=get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty(): return false
	var point: Vector3=hit.position-hit.normal*.015
	var cell:=Vector3i(floori(point.x),floori(point.y),floori(point.z))
	var kind:=block_at(cell)
	if kind==WOOD_SIGN:
		open_sign_editor(cell)
		return true
	if kind in BED_PARTS:
		set_bed_spawn(cell)
		return true
	if kind in [CHEST,FURNACE]:
		open_storage(cell,kind)
		return true
	return toggle_structure(cell)

func try_open_bench() -> bool:
	if Input.is_physical_key_pressed(KEY_SHIFT): return false
	var origin:=camera.global_position
	var q:=PhysicsRayQueryParameters3D.create(origin,origin-camera.global_transform.basis.z*5.0,1,[player.get_rid()])
	var hit:=get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty(): return false
	var point: Vector3=hit.position-hit.normal*.015
	var cell:=Vector3i(floori(point.x),floori(point.y),floori(point.z))
	if block_at(cell)!=WORKBENCH: return false
	set_inventory(true,true,cell)
	return true

func pick_aimed_block() -> void:
	var origin:=camera.global_position
	var q:=PhysicsRayQueryParameters3D.create(origin,origin-camera.global_transform.basis.z*5.0,1|TORCH_RAY_LAYER,[player.get_rid()])
	var hit:=get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty(): return
	var point: Vector3=hit.position-hit.normal*.015
	var kind:=structure_item(block_at(Vector3i(floori(point.x),floori(point.y),floori(point.z))))
	if creative_mode:
		if kind in creative_catalog_items():creative_assign_item(kind)
	else:select_block_kind(kind)

func scroll_slot(slot: int, direction: int) -> int:
	return posmod(slot-1+direction,6)+1

# Use the same camera ray for target interaction and placement. Hotbar stores
# an assigned item even when its stack is empty: it is not a held item then.
func try_carrot_lure()->bool:
	if selected_material()!=ITEM_CARROT or stock(ITEM_CARROT)<=0 or not is_instance_valid(mob_manager):return false
	var origin:=camera.global_position
	var ray:=PhysicsRayQueryParameters3D.create(origin,origin-camera.global_transform.basis.z*5.0,3,[player.get_rid()])
	var hit:=get_world_3d().direct_space_state.intersect_ray(ray)
	if hit.is_empty() or not hit.collider.has_meta("creature_id"):return false
	var id:=int(hit.collider.get_meta("creature_id"))
	var e:Dictionary=mob_manager.creatures.get(id,{})
	if e.get("species","")!="rabbit":return false
	if lan_mode:
		if is_instance_valid(lan):lan.request_rabbit_lure(id)
	else:
		var action:String=mob_manager.carrot_action(id,1,player.position)
		if action=="feed":
			_selected_hotbar_debit(ITEM_CARROT)
			change_stock(ITEM_CARROT,-1)
			mob_manager.mark_fed(id)
		rabbit_feedback(action)
		hud_update()
	return true

func rabbit_feedback(action:String)->void:
	match action:
		"lure":hit_text="Coelho atraído! Aproxime-se e clique para alimentar."
		"feed":hit_text="Coelho alimentado! Procure outro adulto."
		"rest":hit_text="Coelho já alimentado ou descansando."
		"baby":hit_text="Filhote precisa crescer primeiro."
		"full":hit_text="Já há muitos coelhos na sua criação."
		_:hit_text="Coelho fora de alcance."

func lan_rabbit_lure(id:int,peer:int,pos:Vector3)->bool:
	return lan_mode and is_instance_valid(lan) and lan.hosting and is_instance_valid(mob_manager) and mob_manager.invite_rabbit(id,peer,pos)

func can_till(cell:Vector3i)->bool:
	if cell.y<=MIN_Y or cell.y>=MAX_Y or absi(cell.x)>=MAX_X or absi(cell.z)>=MAX_Z:return false
	var above:=cell+Vector3i.UP
	return solid_at(cell) in [GRASS,DIRT] and block_at(above)==AIR and not crop_growth.has(above) and not plantings.has(above)

func till_soil(cell:Vector3i)->bool:
	if lan_mode or selected_material()!=ITEM_WOOD_HOE or tool_remaining(ITEM_WOOD_HOE)<=0 or not can_till(cell):return false
	if (Vector3(cell)+Vector3(.5,1,.5)).distance_to(player.position+Vector3.UP)>5.0:return false
	changes[cell]=FARMLAND
	grass_after_edit(cell)
	rebuild_around(cell)
	wear_tool(ITEM_WOOD_HOE)
	hit_text="Terra arada! Pode plantar."
	hud_update()
	return true

func try_till_soil()->bool:
	if selected_material()!=ITEM_WOOD_HOE or stock(ITEM_WOOD_HOE)<=0:return false
	var origin:=camera.global_position
	var ray:=PhysicsRayQueryParameters3D.create(origin,origin-camera.global_transform.basis.z*5.0,1,[player.get_rid()])
	var hit:=get_world_3d().direct_space_state.intersect_ray(ray)
	if hit.is_empty():return true
	var inside:Vector3=hit.position-hit.normal*.015
	var cell:=Vector3i(floori(inside.x),floori(inside.y),floori(inside.z))
	if hit.normal.y>.65:
		if lan_mode:
			if is_instance_valid(lan):lan.request_till(cell)
		else:till_soil(cell)
	return true

func lan_right_click(shift: bool) -> void:
	if not is_instance_valid(lan) or not bool(lan.get("ready_for_play")): return
	if sleep_phase!=0:
		cancel_sleep_presentation()
		return
	# Like solo, an equipped shield reserves right-click for defense.
	if selected_material()==ITEM_SHIELD and tool_remaining(ITEM_SHIELD)>0:return
	if try_till_soil():return
	if try_carrot_lure():return
	var origin:=camera.global_position
	var query:=PhysicsRayQueryParameters3D.create(origin,origin-camera.global_transform.basis.z*5.0,1,[player.get_rid()])
	var hit:=get_world_3d().direct_space_state.intersect_ray(query)
	if not shift and not hit.is_empty():
		var inside:Vector3=hit.position-hit.normal*.015
		var cell:=Vector3i(floori(inside.x),floori(inside.y),floori(inside.z))
		match block_at(cell):
			WORKBENCH:
				set_inventory(true,true,cell)
				return
			WOOD_SIGN:
				open_sign_editor(cell)
				return
			BED,BED_HEAD,BED_LEATHER,BED_LEATHER_HEAD:
				lan.call("request_bed",cell)
				return
			CHEST,FURNACE:
				open_storage(cell,block_at(cell))
				return
			DOOR,DOOR_OPEN,DOOR_TOP,DOOR_TOP_OPEN,WINDOW_DOOR,WINDOW_DOOR_OPEN,WINDOW_DOOR_TOP,WINDOW_DOOR_TOP_OPEN,WOOD_GATE,WOOD_GATE_OPEN:
				lan.call("request_toggle",cell)
				return
	var held:=selected_material()
	if stock(held)<=0: return
	if bucket_is_empty(held):
		pick_water_in_view(held)
		return
	if held in [ITEM_WATER_BUCKET,ITEM_IRON_WATER_BUCKET] and pour_water_in_view(held): return
	if not shift and (held in EDIBLE_CROPS or held==ITEM_APPLE):
		lan.call("request_eat",held)
		return
	if hit.is_empty(): return
	var destination:=build_target(hit.position,hit.normal)
	# Inset interactive meshes (furnace, chest, doors) can return their own
	# occupied cell from the usual .015 offset. Shift means place alongside.
	if shift and block_at(destination) in [CHEST,FURNACE,DOOR,DOOR_OPEN,DOOR_TOP,DOOR_TOP_OPEN,WINDOW_DOOR,WINDOW_DOOR_OPEN,WINDOW_DOOR_TOP,WINDOW_DOOR_TOP_OPEN,WOOD_GATE,WOOD_GATE_OPEN,WOOD_SIGN,BED,BED_HEAD,BED_LEATHER,BED_LEATHER_HEAD]:
		var inside:Vector3=hit.position-hit.normal*.015
		var cell:=Vector3i(floori(inside.x),floori(inside.y),floori(inside.z))
		if destination==cell:
			var n:Vector3=hit.normal
			if absf(n.y)>=absf(n.x) and absf(n.y)>=absf(n.z): destination+=Vector3i.UP if n.y>0 else Vector3i.DOWN
			elif absf(n.x)>=absf(n.z): destination+=Vector3i.RIGHT if n.x>0 else Vector3i.LEFT
			else: destination+=Vector3i.BACK if n.z>0 else Vector3i.FORWARD
	if held in [ITEM_WATER_BUCKET,ITEM_IRON_WATER_BUCKET]: place_water(destination,held)
	elif held in CROP_SEEDS: lan.call("request_crop",true,destination,held)
	elif held in SPECIES.SAPLINGS: lan.call("request_sapling",true,destination,held)
	elif held in LAN_SESSION.BLOCKS: lan.call("request_block",true,destination,held,placement_mount(held,hit.position,hit.normal,shift))

func _unhandled_input(event: InputEvent) -> void:
	if front_menu_only:
		if event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:
			if lan_menu.visible:close_lan_menu()
			elif world_menu.visible:close_world_menu()
			elif is_instance_valid(inferno_menu) and inferno_menu.visible:close_inferno_menu()
			get_viewport().set_input_as_handled()
		return
	if lan_disconnected: return
	if sleep_input(event):
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and not event.pressed:
		cancel_mining()
		return
	if not is_instance_valid(camera) or (is_instance_valid(sign_dialog) and sign_dialog.visible):
		return
	if event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:
		if is_instance_valid(lan_menu) and lan_menu.visible: close_lan_menu()
		elif is_instance_valid(world_menu) and world_menu.visible:close_world_menu()
		else: set_menu(not menu_open)
		get_viewport().set_input_as_handled()
		return
	if menu_open or command_open or inventory_open or (is_instance_valid(creative_palette) and creative_palette.visible):
		return
	if lan_mode and (not is_instance_valid(lan) or not bool(lan.get("ready_for_play"))):
		if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_T:
			set_command(true)
			get_viewport().set_input_as_handled()
		return
	if creative_mode and event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_SPACE:
		var now:=Time.get_ticks_msec()
		if now-creative_last_space<=350:
			creative_flying=not creative_flying
			creative_last_space=-10000
			player.velocity=Vector3.ZERO
			fall_tracking=false
			hud_update()
		else:creative_last_space=now
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_F5:
		if is_instance_valid(local_camera_view):local_camera_view.cycle()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_E:
		if creative_mode:creative_palette_show(true)
		else:set_inventory(true)
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_T:
		set_command(true)
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_Q:
		if creative_mode:
			creative_assign_item(AIR)
			get_viewport().set_input_as_handled()
			return
		cancel_food_eating()
		drop_selected()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed:
		if creative_mode and event.keycode>=KEY_1 and event.keycode<=KEY_6:
			creative_select_slot(event.keycode-KEY_1+1)
			get_viewport().set_input_as_handled()
			return
		match event.keycode:
			KEY_1: selected=GRASS
			KEY_2: selected=DIRT
			KEY_3: selected=STONE
			KEY_4: selected=4
			KEY_5: selected=5
			KEY_6: selected=6
		hud_update()
	if event is InputEventMouseButton and event.pressed:
		if event.button_index==MOUSE_BUTTON_MIDDLE and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
			pick_aimed_block()
			return
		if event.button_index==MOUSE_BUTTON_WHEEL_UP:
			if creative_mode:creative_select_slot(scroll_slot(creative_selected,-1))
			else:selected=scroll_slot(selected,-1)
			hud_update()
			return
		if event.button_index==MOUSE_BUTTON_WHEEL_DOWN:
			if creative_mode:creative_select_slot(scroll_slot(creative_selected,1))
			else:selected=scroll_slot(selected,1)
			hud_update()
			return
	if event is InputEventMouseMotion and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
		if lan_sleeping: return
		player.rotate_y(-event.relative.x*.0025)
		look_pitch=clampf(look_pitch-event.relative.y*.0025,-1.52,1.52)
		camera.rotation.x=look_pitch
	if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:
		if event.button_index==MOUSE_BUTTON_LEFT:cancel_food_eating()
		cancel_mining()
		if creative_mode and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
			creative_click(event.button_index==MOUSE_BUTTON_RIGHT)
			return
		# Armor changes are deliberate inventory-column actions only. Holding
		# a second matching piece (or waiting for a Q-drop acknowledgement)
		# must never translate a world click into removal of worn equipment.
		if event.button_index==MOUSE_BUTTON_RIGHT and selected_material() in ALL_ARMOR_ITEMS:
			hit_text="Equipe ou retire a armadura na coluna do inventário (E)."
			hud_update()
			get_viewport().set_input_as_handled()
			return
		if Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
			return
		if lan_mode:
			if not is_instance_valid(lan): return
			if event.button_index==MOUSE_BUTTON_LEFT and selected_material()==ITEM_BOW:
				launch_bow(camera.global_position,-camera.global_transform.basis.z)
				return
			if event.button_index==MOUSE_BUTTON_RIGHT:
				lan_right_click(event.shift_pressed or Input.is_physical_key_pressed(KEY_SHIFT))
				return
			var start:=camera.global_position
			var query_lan:=PhysicsRayQueryParameters3D.create(start,start-camera.global_transform.basis.z*5.0,7|TORCH_RAY_LAYER,[player.get_rid()])
			var hit_lan:=get_world_3d().direct_space_state.intersect_ray(query_lan)
			if hit_lan.is_empty():
				arm_mining_hold()
				return
			if hit_lan.collider==goblin or hit_lan.collider.has_meta("creature_id"):
				lan.call("request_mob_attack",0 if hit_lan.collider==goblin else int(hit_lan.collider.get_meta("creature_id")))
				return
			if hit_lan.collider.has_meta("lan_peer"):
				lan.call("request_attack",int(hit_lan.collider.get_meta("lan_peer")))
				return
			if hit_lan.collider.has_meta("grass_tuft_sector"):
				lan.call("request_grass_tuft",grass_tuft_hit_cell(hit_lan))
				return
			if hit_lan.collider.has_meta("crop_cell"):
				lan.call("request_crop",false,hit_lan.collider.get_meta("crop_cell"))
				return
			if hit_lan.collider.has_meta("sapling_cell"):
				lan.call("request_sapling",false,hit_lan.collider.get_meta("sapling_cell"))
				return
			var point_lan: Vector3=hit_lan.position-hit_lan.normal*.015
			var cell_lan:=Vector3i(floori(point_lan.x),floori(point_lan.y),floori(point_lan.z))
			if block_at(cell_lan)==FURNACE and FURNACE_QUEUE.has_contents(furnace_states.get(cell_lan,{})):
				hit_text="Recolha o produto antes de quebrar a fornalha."
				hud_update()
				return
			start_mining(cell_lan)
			return
		var gear_selected:=selected_material()
		if event.button_index==MOUSE_BUTTON_LEFT and gear_selected==ITEM_BOW:
			cancel_mining()
			launch_bow(camera.global_position,-camera.global_transform.basis.z)
			return
		if event.button_index==MOUSE_BUTTON_RIGHT and gear_selected==ITEM_SHIELD and stock(ITEM_SHIELD)>0: return
		if event.button_index==MOUSE_BUTTON_RIGHT and try_till_soil():return
		if event.button_index==MOUSE_BUTTON_RIGHT and try_carrot_lure():return
		if event.button_index==MOUSE_BUTTON_RIGHT and (try_toggle_structure() or try_open_bench()): return
		if event.button_index==MOUSE_BUTTON_RIGHT and bucket_is_empty(selected_material()):
			pick_water_in_view(selected_material())
			return
		if event.button_index==MOUSE_BUTTON_RIGHT and selected_material() in [ITEM_WATER_BUCKET,ITEM_IRON_WATER_BUCKET]:
			var tick:=Engine.get_physics_frames()
			if tick==last_place_tick: return
			if pour_water_in_view(selected_material()):
				last_place_tick=tick
				return
		if event.button_index==MOUSE_BUTTON_RIGHT and selected_material() in EDIBLE_CROPS:
			eat_crop_food(selected_material())
			return
		if event.button_index==MOUSE_BUTTON_RIGHT and selected_material()==ITEM_APPLE:
			eat_apple()
			return
		var from := camera.global_position
		var to := from-camera.global_transform.basis.z*5.0
		var query := PhysicsRayQueryParameters3D.create(from,to,(7|TORCH_RAY_LAYER) if event.button_index==MOUSE_BUTTON_LEFT else 1,[player.get_rid()])
		var hit := get_world_3d().direct_space_state.intersect_ray(query)
		if not hit.is_empty():
			if event.button_index==MOUSE_BUTTON_LEFT and hit.collider.has_meta("creature_id"):
				cancel_mining()
				if from.distance_to(hit.position)<=3.0: player_attack_creature(hit.collider)
				return
			if event.button_index==MOUSE_BUTTON_LEFT and hit.collider==goblin:
				if from.distance_to(hit.position)<=3.0 and goblin_player_hit_timer<=0.0:
					if player_attack_goblin(): goblin_player_hit_timer=.45
				return
			if event.button_index==MOUSE_BUTTON_LEFT and hit.collider.has_meta("grass_tuft_sector"):
				break_grass_tuft(grass_tuft_hit_cell(hit))
				return
			if event.button_index==MOUSE_BUTTON_LEFT and hit.collider.has_meta("crop_cell"):
				harvest_crop(hit.collider.get_meta("crop_cell"))
				return
			if event.button_index==MOUSE_BUTTON_LEFT and hit.collider.has_meta("sapling_cell"):
				break_sapling(hit.collider.get_meta("sapling_cell"))
				return
			var placing: bool = event.button_index==MOUSE_BUTTON_RIGHT
			var point: Vector3 = hit.position+hit.normal*(.015 if placing else -.015)
			var p := build_target(hit.position,hit.normal) if placing else Vector3i(floori(point.x),floori(point.y),floori(point.z))
			if placing:
				var tick:=Engine.get_physics_frames()
				if tick==last_place_tick: return
				var kind:=selected_material()
				if kind in [ITEM_WATER_BUCKET,ITEM_IRON_WATER_BUCKET]:
					if place_water(p,kind): last_place_tick=tick
				elif kind in CROP_SEEDS:
					if plant_seed(p,kind): last_place_tick=tick
				elif kind in SPECIES.SAPLINGS:
					if plant_sapling(p,kind): last_place_tick=tick
				else:
					if place_block(p,kind,placement_mount(kind,hit.position,hit.normal,Input.is_physical_key_pressed(KEY_SHIFT))):
						last_place_tick=tick
						hit_text="Bloco colocado!"
					else: hit_text="Sem material ou espaço para colocar"
				return
			start_mining(p)

func hud_update() -> void:
	if not performance_logger.enabled:
		_perf_hud_update()
		return
	var started:=Time.get_ticks_usec()
	_perf_hud_update()
	performance_logger.record_work("hud",Time.get_ticks_usec()-started)

func _perf_hud_update() -> void:
	if is_instance_valid(hotbar):
		hotbar.call("set_protection",armor_protection())
		hotbar.call("set_protection_visible",not menu_open and not lan_disconnected and not lan_exit_pending)
	if not is_instance_valid(hud):
		return
	# While the guest has no confirmed terrain, motion MUST stay paused.
	# Put the reason first, rather than showing a normal flying/void HUD.
	if lan_mode and (not is_instance_valid(lan) or not bool(lan.get("ready_for_play")) or lan_exit_pending):
		var state:=str(lan.get("status")) if is_instance_valid(lan) else "LAN: iniciando"
		hud.text="REINO GOBLIN • ENTRADA LAN\n"+state+"\nMovimento pausado até o mapa estar sincronizado.\nSe não entrar, confira se todos estão na mesma versão e o anfitrião está aberto.\nT: /lan sair | ESC: menu"
		return
	var pos := player.position
	var layer := floori(pos.y+0.001)
	var ground := height_at(floori(pos.x),floori(pos.z))+1
	var depth := maxi(0,ground-layer)
	hud.text="REINO GOBLIN • 0.1.116 | %s\n%d FPS | %d chamadas de desenho | %d setores\nÚltima malha: %.1f ms | etapa: %.1f ms | fila: %d\nPedra: %d | Terra: %d | Grama: %d\nWASD: mover | Ctrl: correr | Shift: borda/mergulho | Espaço: pular | Esq: escavar | Dir: colocar | E: inventário | Meio: selecionar | Q: soltar | F5: câmera | T: comandos | ESC: menu\nX: %d | Y: %d | Z: %d | Profundidade: %d m\nAlvo: %s\n%s" % [day_label(),Engine.get_frames_per_second(),Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),chunks.size(),mesh_ms,stream_slice_ms,stream_queue.size()+(0 if stream_job.is_empty() else 1),stone_count,dirt_count,grass_count,floori(pos.x),layer,floori(pos.z),depth,target_text+(" | Nadando: Espaço sobe, Shift mergulha" if swimming else ""),hit_text]

	if creative_mode:hud.text+="\nCRIATIVO | "+creative_item_description(creative_kind)+" | "+("VOANDO" if creative_flying else "Espaço 2x: voar")+" | E: catálogo"
	if lan_mode:
		hud.text+="\n"+str(lan.get("status")) if is_instance_valid(lan) else "\nLAN: iniciando"
		hud.text+="\nLAN: mundo persistente do host | construção, fabricação básica e cultivo | criaturas ainda desativadas."
		if terrain_generation==0: hud.text+="\nAguardando geração e mapa do anfitrião."
		elif terrain_generation==2: hud.text+="\nCavernas naturais v2 · mundo LAN separado."
		elif terrain_generation==3: hud.text+="\nBioma: "+biome_name(biome_at(floori(pos.x),floori(pos.z)))+" · Mundo LAN com biomas"
		elif terrain_generation in [5,6,7,8,9,10,11,12]: hud.text+="\nBioma: "+biome_name(biome_at(floori(pos.x),floori(pos.z)))+" · Semente: "+str(terrain_seed)
		elif terrain_generation==4: hud.text+="\nBioma: "+biome_name(biome_at(floori(pos.x),floori(pos.z)))+" · Biomas e vilas naturais (mapa LAN separado)"
	else:
		hud.text+="\nCavernas naturais v2 · mundo solo separado" if terrain_generation==2 else "\nT: /lan para ver opções de jogo local"
		if terrain_generation in [5,6,7,8,9,10,11,12]:
			hud.text+="\nBioma: "+biome_name(biome_at(floori(pos.x),floori(pos.z)))+" · Semente: "+str(terrain_seed)
		elif world_biomes:
			hud.text+="\nBioma: "+biome_name(biome_at(floori(pos.x),floori(pos.z)))+" | /missao — "+str(mission_index)+"/"+str(BIOME_MISSIONS.size())
			if not biome_save_compatible: hud.text+="\nSave de biomas incompatível: gravação bloqueada."
	if not lan_mode and not solo_save_notice.is_empty(): hud.text+="\n"+solo_save_notice
	if armor_protection()>0: hud.text+="\nArmadura: %d%% de proteção" % armor_protection()
	if not creative_mode:
		if selected_material()==ITEM_SHIELD and stock(ITEM_SHIELD)>0: hud.text+="\nEscudo: segure botão direito para defender"
		if selected_material()==ITEM_BOW and stock(ITEM_BOW)>0: hud.text+="\nArco: clique esquerdo · %d flechas" % arrow_count
		if selected_material()==ITEM_CLUB and not club_durability.is_empty(): hud.text+="\nPorrete: %d/%d" % [tool_remaining(ITEM_CLUB),CLUB_MAX_DURABILITY]
		if selected_material()==ITEM_WOOD_SWORD and not sword_durability.is_empty(): hud.text+="\nEspada: %d/30" % tool_remaining(ITEM_WOOD_SWORD)
		if (selected_material() in NEW_TOOLS or selected_material() in BUCKET_ITEMS) and tool_remaining(selected_material())>0: hud.text+="\n%s: %d/%d" % [item_name(selected_material()),tool_remaining(selected_material()),tool_max(selected_material())]
	if is_instance_valid(hotbar):
		hotbar.call("set_creative_display",creative_mode)
		if creative_mode:
			var counts:=PackedInt32Array()
			for kind:int in creative_slots:counts.append(1 if kind!=AIR else 0)
			hotbar.call("refresh",creative_selected,counts,PackedInt32Array(creative_slots))
			hotbar.call("set_durability",PackedFloat32Array([-1,-1,-1,-1,-1,-1]))
			return
		_reconcile_hotbar()
		var slot_counts:=PackedInt32Array(slot_amounts)
		if inventory_open and active_storage_kind==AIR:
			for slot:int in craft_hotbar_reserved:
				if slot>=1 and slot<=6:slot_counts[slot-1]=maxi(0,slot_counts[slot-1]-int(craft_hotbar_reserved[slot][1]))
		hotbar.call("refresh",selected,slot_counts,PackedInt32Array(slot_items))
		hotbar.call("set_survival",ceili(hunger),ceili(oxygen))
		var fractions:=PackedFloat32Array()
		for i in range(slot_items.size()):
			var item:=slot_items[i]
			var f:float=-1.0
			if item!=AIR and durable_item(item) and slot_amounts[i]>0:
				var offset:=LAN_SESSION.STORE.hotbar_tool_index(slot_items,i+1,item)
				var uses:=equipment_items(item)
				if offset>=0 and offset<uses.size():f=float(uses[offset])/float(CLUB_MAX_DURABILITY if item==ITEM_CLUB else tool_max(item))
			fractions.append(f)
		hotbar.call("set_durability",fractions)

# 0.1.65: LAN persistente privada, biomas opcionais e equipamento solo.


# Local opt-in performance diagnostics; the CSV never captures player details.
func performance_diagnostics()->RefCounted:
	return performance_logger

func _update_performance_button()->void:
	if not is_instance_valid(performance_button):return
	performance_button.text=("Diagnóstico: ligado" if performance_logger.enabled else "Diagnóstico: desligado")+" • "+performance_logger.identity_display()
	performance_button.tooltip_text="Registra FPS e travadas a cada segundo, só neste computador. Nenhum envio automático.\n"+performance_logger.location_text()

func _open_performance_folder()->void:
	# Only an explicit local button click opens the data folder or copies text.
	performance_logger.ensure_identity()
	var location:String=performance_logger.location_text()
	if DisplayServer.get_name()=="headless":
		hit_text=location
		return
	DisplayServer.clipboard_set(location)
	var opened:=OS.shell_open(ProjectSettings.globalize_path("user://"))
	hit_text="ID e caminho dos CSVs copiados. Pasta de diagnóstico aberta." if opened==OK else "ID e caminho dos CSVs copiados. Abra a pasta pelo endereço."
	_update_performance_button()

func _toggle_performance_log()->void:
	if performance_logger.enabled:
		performance_logger.emit_sample(Time.get_ticks_usec(),_performance_metrics(),true)
		performance_logger.stop()
		if get_tree().root.has_meta("reino_perf_enabled"):get_tree().root.remove_meta("reino_perf_enabled")
		hit_text="Diagnóstico parado. CSV preservado."
	elif performance_logger.start():
		get_tree().root.set_meta("reino_perf_enabled",true)
		hit_text="Diagnóstico ligado. Jogue normalmente."
	else:hit_text="Não foi possível abrir o CSV ou gravar o ID de diagnóstico."
	_update_performance_button()

func _performance_mode()->String:
	if front_menu_only:return "main_menu"
	if not lan_mode:return "solo"
	if not is_instance_valid(lan) or not bool(lan.get("ready_for_play")):return "connecting"
	return "host" if bool(lan.get("hosting")) else "guest"

func _performance_ui()->String:
	if sleep_phase!=0:return "sleep"
	if menu_open:return "menu"
	if command_open:return "command"
	if inventory_open:
		if active_storage_kind==CHEST:return "chest"
		if active_storage_kind==FURNACE:return "furnace"
		if is_instance_valid(recipe_book_panel) and recipe_book_panel.visible:return "recipe"
		return "inventory"
	return "closed"

func _performance_metrics()->Dictionary:
	var peers:=0 if front_menu_only else 1
	if lan_mode and is_instance_valid(lan):
		if bool(lan.get("hosting")):peers=lan.participants.size()
		else:peers=1+lan.avatars.size()
	var mobs:int=mob_manager.creatures.size() if is_instance_valid(mob_manager) else 0
	if is_instance_valid(goblin) and goblin.visible:mobs+=1
	return {"fps":Engine.get_frames_per_second(),"draw_calls":Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),"rendered_objects":Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),"primitives":Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),"chunks":chunks.size(),"queue":stream_queue.size()+(0 if stream_job.is_empty() else 1),"drops":apple_drops.size(),"visible_drops":apple_nodes.size(),"mobs":mobs,"players":peers,"water_cells":water_target.size(),"crops":crop_growth.size(),"chest_lids":chest_lids.size(),"furnaces":furnace_states.size(),"focused":int(get_window().has_focus()),"engine_process_ms":Performance.get_monitor(Performance.TIME_PROCESS)*1000.0,"engine_physics_ms":Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)*1000.0}

func _performance_advance_animals(dt:float)->void:
	if not performance_logger.enabled:
		mob_manager.call("advance",dt)
		return
	var started:=Time.get_ticks_usec()
	mob_manager.call("advance",dt)
	performance_logger.record_work("mobs",Time.get_ticks_usec()-started)

func _exit_tree()->void:
	if performance_logger.enabled:
		performance_logger.emit_sample(Time.get_ticks_usec(),{},true)
	performance_logger.stop()
