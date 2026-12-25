# Offers a newer GitHub release on the home screen, checks its SHA-256 and opens Android's installer.
# Only the side-loaded APK has the "selfupdate" feature: Google Play forbids an app that updates itself.
extends Node

const REPO := "krafterlabs/game-gully-getaway"
const LATEST := "https://api.github.com/repos/%s/releases/latest" % REPO
const PAGES := "https://github.com/%s/releases/" % REPO
const FILE := "user://update.apk"
# Godot's own User-Agent names the engine and the system; send neither
const AGENT := ["User-Agent: GullyGetaway"]

var release := {}
# "", "downloading", "checking", "ready", "failed" or "mismatch"
var status := ""
var _button: Button
var _http := HTTPRequest.new()

func _ready() -> void:
	_http.use_threads = true
	add_child(_http)
	if not OS.has_feature("selfupdate"):
		return
	var reply := await _fetch(LATEST, 10.0)
	if reply[0] != HTTPRequest.RESULT_SUCCESS or reply[1] != 200:
		return
	release = parse(reply[3].get_string_from_utf8(), ProjectSettings.get_setting("application/config/version"))
	# the download from last time is no use once it is installed
	if release.is_empty():
		DirAccess.remove_absolute(FILE)
	_show()

func _process(_delta: float) -> void:
	if status == "downloading":
		_show()

# Both are "1.2.3", a leading "v" allowed. Anything else is never newer.
static func is_newer(latest: String, current: String) -> bool:
	var numbers := func(version: String) -> Array:
		var parts := Array(version.trim_prefix("v").split("."))
		if parts.size() != 3 or not parts.all(func(p: String) -> bool: return p.is_valid_int()):
			return []
		return parts.map(func(p: String) -> int: return p.to_int())
	var a: Array = numbers.call(latest)
	var b: Array = numbers.call(current)
	return not a.is_empty() and not b.is_empty() and a > b

# What to offer from GitHub's "latest release" reply, or {} for nothing.
static func parse(body: String, current: String) -> Dictionary:
	var json := JSON.new()
	if json.parse(body) != OK or not json.data is Dictionary:
		return {}
	var data: Dictionary = json.data
	var tag := str(data.get("tag_name"))
	var page := str(data.get("html_url"))
	var assets: Variant = data.get("assets")
	if not is_newer(tag, current) or not page.begins_with(PAGES) or not assets is Array:
		return {}
	for asset: Variant in assets:
		if not asset is Dictionary or not str(asset.get("name")).ends_with(".apk"):
			continue
		var url := str(asset.get("browser_download_url"))
		var digest := str(asset.get("digest"))
		var size := int(str(asset.get("size")).to_float())
		if url.begins_with(PAGES) and digest.begins_with("sha256:") and digest.length() == 71 and size > 0:
			return {"version": tag.trim_prefix("v"), "url": url, "sha256": digest.substr(7).to_lower(), "size": size, "page": page}
	return {}

# True when the file is the released one; a file that is not is deleted.
static func verify(path: String, sha256: String) -> bool:
	if not FileAccess.file_exists(path):
		return false
	if FileAccess.get_sha256(path) == sha256:
		return true
	DirAccess.remove_absolute(path)
	return false

# The home screen hands over its new button each time it is built.
func place(button: Button) -> void:
	_button = button
	_show()

func label() -> String:
	if release.is_empty():
		return ""
	match status:
		"downloading": return tr("Downloading %d%%") % clampi(100 * _http.get_downloaded_bytes() / release["size"], 0, 100)
		"checking": return tr("Checking file…")
		"ready": return tr("Install update")
		"failed": return tr("Download failed. Retry")
		"mismatch": return tr("Wrong file, deleted. Retry")
	return tr("Update to %s") % release["version"]

func tap() -> void:
	if release.is_empty() or status in ["downloading", "checking"]:
		return
	# kept from an earlier tap or launch
	_set_status("checking")
	if await _verify_aside():
		_set_status("ready")
		_install()
		return
	_set_status("downloading")
	_http.download_file = FILE
	_http.body_size_limit = release["size"]
	# shortcut: a stalled download gives up only after 10 minutes; add a no-progress timer if players hit it
	var reply := await _fetch(release["url"], 600.0)
	if reply[0] != HTTPRequest.RESULT_SUCCESS or reply[1] != 200:
		DirAccess.remove_absolute(FILE)
		_set_status("failed")
		return
	_set_status("checking")
	if not await _verify_aside():
		_set_status("mismatch")
		return
	_set_status("ready")
	# never over a run: if the home screen is gone, the button waits there
	if is_instance_valid(_button) and _button.is_visible_in_tree():
		_install()

func _install() -> void:
	if OS.shell_open(ProjectSettings.globalize_path(FILE)) != OK:
		OS.shell_open(release["page"])

# Hashing the whole APK on the main thread would freeze a run.
func _verify_aside() -> bool:
	var thread := Thread.new()
	thread.start(verify.bind(FILE, release["sha256"]))
	while thread.is_alive():
		await get_tree().process_frame
	return thread.wait_to_finish()

# [result, http code, headers, body]
func _fetch(url: String, timeout: float) -> Array:
	_http.timeout = timeout
	if _http.request(url, AGENT) != OK:
		return [HTTPRequest.RESULT_CANT_CONNECT, 0, [], PackedByteArray()]
	return await _http.request_completed

func _set_status(to: String) -> void:
	status = to
	_show()

func _show() -> void:
	if not is_instance_valid(_button):
		return
	_button.visible = not release.is_empty()
	_button.text = label()
	_button.disabled = status in ["downloading", "checking"]
