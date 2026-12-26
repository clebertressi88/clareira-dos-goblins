extends SceneTree
const UPDATER = preload("res://updater.gd")
const LAB = preload("res://lab.gd")
class FixtureUpdater extends "res://updater.gd":
	var fixture_local := ""
	var authenticated_data: Dictionary = {}
	var download_started := false
	func _try_authenticated_release() -> bool:
		if not _parse_release(authenticated_data):
			return false
		download_method = "gh"
		_complete_release_check()
		return true
	func _start_gh_download() -> void:
		download_started = true
	func _local_version() -> String:
		return fixture_local
var errors := 0
func check(condition: bool, label: String) -> void:
	if not condition:
		errors += 1
		push_error("UPDATER TARGET FAIL: " + label)
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var upd := FixtureUpdater.new()
	upd.fixture_local = "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
	root.add_child(upd)
	upd.local_version_name = "0.1.88"
	var lab := LAB.new()
	lab.update_label = Label.new()
	lab.install_button = Button.new()
	upd.status_changed.connect(lab.on_update_state)
	var target_commit := "e55b58015b85ed96a68537cb4e8d37ae9b3a89a6"
	var immutable_name := UPDATER.ZIP_PREFIX + target_commit + ".zip"
	var target_url := UPDATER.RELEASE_ZIP.get_base_dir() + "/" + immutable_name
	var data := {"tag_name": UPDATER.RELEASE_TAG, "name": "Reino Goblin 0.1.89", "body": "Reino Goblin commit "+target_commit+"; asset "+immutable_name+". Sem alterar os mundos do jogo.", "assets": [{"name":immutable_name, "browser_download_url":target_url, "size":39333606, "digest":"sha256:fc39919c046cc0ab2a2239eb81d456a20db77ea8dc30a97ae11827a9c91417f6"}]}
	upd._set_phase("checking", "Consultando")
	upd._on_api_finished(HTTPRequest.RESULT_SUCCESS,200,PackedStringArray(),JSON.stringify(data).to_utf8_buffer())
	check(upd.state.phase=="ready" and upd.release_version=="0.1.89", "mock release parsed")
	check(lab.install_button.text=="Baixar e atualizar para 0.1.89" and not lab.install_button.disabled, "real menu button shows selected target")
	check(lab.update_label.text.contains("Instalada: 0.1.88") and lab.update_label.text.contains("Disponível: 0.1.89"), "both versions")
	check(upd.asset_download_url==target_url and upd.release_commit==target_commit, "same verified immutable asset")
	upd.fixture_local=target_commit
	upd.local_version_name="0.1.89"
	upd._complete_release_check()
	check(upd.state.phase=="current" and lab.install_button.disabled and lab.install_button.text=="Instalar atualização", "already installed no download")
	upd.fixture_local="aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
	upd.local_version_name="0.1.88"
	data.erase("name")
	upd._set_phase("checking", "Consultando")
	upd._on_api_finished(HTTPRequest.RESULT_SUCCESS,200,PackedStringArray(),JSON.stringify(data).to_utf8_buffer())
	check(upd.release_version=="" and lab.install_button.text=="Baixar e atualizar para versão não identificada", "no fabricated target")
	data.name="Clareira dos Goblins 9.8.7"
	upd._set_phase("checking", "Consultando")
	upd._on_api_finished(HTTPRequest.RESULT_SUCCESS,200,PackedStringArray(),JSON.stringify(data).to_utf8_buffer())
	check(upd.release_version=="" and not lab.update_label.text.contains("9.8.7"), "wrong game title ignored")
	data.name="Reino Goblin 0.1.89"
	data.tag_name="different-release"
	upd._set_phase("checking","Consultando")
	upd._on_api_finished(HTTPRequest.RESULT_SUCCESS,200,PackedStringArray(),JSON.stringify(data).to_utf8_buffer())
	check(upd.state.phase=="error" and lab.install_button.disabled and not lab.update_label.text.contains("Disponível"), "wrong release blocked")
	upd._set_phase("checking","Consultando")
	upd._on_api_finished(HTTPRequest.RESULT_CANT_CONNECT,503,PackedStringArray(),PackedByteArray())
	check(upd.state.phase=="error" and lab.install_button.disabled and lab.install_button.text=="Instalar atualização", "connection error")
	# Authentication retry must not silently switch versions after approval.
	data.tag_name=UPDATER.RELEASE_TAG
	upd._parse_release(data)
	upd._set_phase("downloading","Baixando")
	upd.authenticated_data=data.duplicate(true)
	upd.authenticated_data.name="Reino Goblin 0.1.90"
	upd._on_zip_finished(HTTPRequest.RESULT_SUCCESS,403,PackedStringArray(),PackedByteArray())
	check(not upd.download_started and upd.state.phase=="ready" and lab.install_button.text=="Baixar e atualizar para 0.1.90", "new authenticated target needs another click")
	upd.authenticated_data=data.duplicate(true)
	upd._parse_release(data)
	upd._set_phase("downloading","Baixando")
	upd._on_zip_finished(HTTPRequest.RESULT_SUCCESS,403,PackedStringArray(),PackedByteArray())
	check(upd.download_started, "unchanged authenticated target continues")
	# Exact production API response is captured separately for local testing.
	if FileAccess.file_exists("res://updater_release_fixture.json"):
		var real: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://updater_release_fixture.json"))
		upd._set_phase("checking","Consultando")
		upd._on_api_finished(HTTPRequest.RESULT_SUCCESS,200,PackedStringArray(),JSON.stringify(real).to_utf8_buffer())
		check(upd.state.phase=="ready" and upd.release_version=="0.1.89" and upd.release_commit==target_commit, "real official .89 release")
	upd.queue_free()
	lab.update_label.free()
	lab.install_button.free()
	lab.free()
	await process_frame
	print("UPDATER TARGET TEST errors=",errors)
	quit(errors)
