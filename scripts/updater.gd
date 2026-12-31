extends ColorRect
## Looks for a newer release on GitHub when the game starts, gets it and restarts the game.
## Only in the built Windows game. Started from source ("dev") it does nothing.
## A running program cannot replace itself, so a small PowerShell script swaps the files after the game has closed.

const FILE := "InfinitePath-windows.zip"
const NEEDED := ["InfinitePath.exe", "InfinitePath.pck", "version.txt"]
const SWAP := """param([int]$Id, [string]$Dir)
# Written by the game. Waits until it has closed, puts the new files in place and starts it again.
$ErrorActionPreference = "Stop"
$New = Join-Path $Dir "update_new"
$Old = Join-Path $Dir "update_old"
try { Wait-Process -Id $Id -Timeout 30 -ErrorAction SilentlyContinue } catch { }
for ($Try = 0; $Try -lt 10; $Try++) {
    Start-Sleep -Milliseconds 500
    try {
        if (-not (Test-Path $Old)) { New-Item $Old -ItemType Directory | Out-Null }
        foreach ($File in Get-ChildItem $New -File) {
            $Target = Join-Path $Dir $File.Name
            if (Test-Path $Target) { Move-Item $Target $Old -Force }
            Move-Item $File.FullName $Target -Force
        }
        break
    } catch {
        # Something still uses a file: put everything back and try again.
        foreach ($File in Get-ChildItem $Old -File -ErrorAction SilentlyContinue) {
            $Target = Join-Path $Dir $File.Name
            if (Test-Path $Target) { Move-Item $Target $New -Force -ErrorAction SilentlyContinue }
            Move-Item $File.FullName $Target -Force -ErrorAction SilentlyContinue
        }
    }
}
Remove-Item $New, $Old -Recurse -Force -ErrorAction SilentlyContinue
Start-Process (Join-Path $Dir "InfinitePath.exe") -WorkingDirectory $Dir
"""

static var _checked := false     # once each time the game starts
# These are only changed by tests:
static var api := "https://api.github.com/repos/zetbit-com/arpg/releases/latest"
static var folder := ""
static var shell := "powershell.exe"
static var forced := false

var by_hand := false             # made by the button in the menu, waits for ask()
var at_start: Callable           # is the start menu still open?
# Made in _build, only when they are needed:
var _http: HTTPRequest
var _text: Label
var _bar: ProgressBar
var _skip: Button
var _tag := ""
var _size := 1
var _loading := false


func _ready() -> void:
	visible = false
	if folder == "":
		folder = OS.get_executable_path().get_base_dir()
	if by_hand or _checked or not can_update():
		return
	_checked = true
	_build()
	_look()


func _build() -> void:
	_http = HTTPRequest.new()
	_text = Label.new()
	_bar = ProgressBar.new()
	_skip = Button.new()
	color = Color(0.02, 0.02, 0.05, 0.93)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 22)
	center.add_child(list)
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_text.add_theme_font_size_override("font_size", 28)
	_text.add_theme_color_override("font_color", Color(1.0, 0.9, 0.7))
	list.add_child(_text)
	_bar.custom_minimum_size = Vector2(560, 26)
	_bar.max_value = 1.0
	_bar.step = 0.001
	list.add_child(_bar)
	_skip.text = "Play without the update"
	_skip.focus_mode = Control.FOCUS_NONE
	_skip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_skip.add_theme_font_size_override("font_size", 18)
	_skip.pressed.connect(queue_free)
	list.add_child(_skip)
	add_child(_http)
	_http.use_threads = true


func _headers() -> PackedStringArray:
	return PackedStringArray(["User-Agent: arpg-game", "Accept: application/vnd.github+json"])


## At the start. Without internet, or when anything is odd, the game just starts as it is.
func _look() -> void:
	var found: Dictionary = await ask()
	if found.has("asset"):
		_offer(found.asset)


## Asks GitHub for the newest release. Gives {"error"} or {"tag"}, and also {"asset"} when it is another version than this one.
func ask() -> Dictionary:
	if _http == null:
		_build()
	_http.timeout = 10.0
	if _http.request(api, _headers()) != OK:
		return {"error": "Could not look for updates"}
	var answer: Array = await _http.request_completed
	if answer[0] != HTTPRequest.RESULT_SUCCESS:
		return {"error": "GitHub does not answer. Check your internet connection"}
	if answer[1] in [403, 429]:
		return {"error": "Checked too often. Try again in an hour"}
	var release: Variant = JSON.parse_string((answer[3] as PackedByteArray).get_string_from_utf8()) if answer[1] == 200 else null
	if not release is Dictionary or str(release.get("tag_name", "")) == "":
		return {"error": "No release was found on GitHub"}
	_tag = str(release.tag_name)
	var found := {"tag": _tag}
	if _tag != "v" + version():
		for asset: Dictionary in release.get("assets", []):
			if asset.get("name", "") == FILE:
				found.asset = asset
	return found


static func version() -> String:
	return str(ProjectSettings.get_setting("application/config/version", "dev"))


## Only the built Windows game can replace itself.
static func can_update() -> bool:
	return forced or (OS.has_feature("template") and OS.has_feature("windows"))


## The player wants the update now: gets it, and the game starts again by itself.
func install(asset: Dictionary) -> void:
	visible = true
	_load(asset)


func _offer(asset: Dictionary) -> void:
	if not at_start.call():
		Gems.message.emit("Version %s is out. Get it in the menu: Esc, Check for updates" % _tag)
		return
	visible = true
	# If the last try did not work, do not try the same again and again.
	var note := "user://update_tried.txt"
	if FileAccess.get_file_as_string(note) == _tag:
		_fail("The update to %s did not work last time" % _tag)
		var again := Button.new()
		again.text = "Try again"
		again.focus_mode = Control.FOCUS_NONE
		again.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		again.add_theme_font_size_override("font_size", 18)
		again.pressed.connect(func() -> void:
			again.queue_free()
			_load(asset))
		_skip.get_parent().add_child(again)
		return
	_load(asset)


func _load(asset: Dictionary) -> void:
	var note := FileAccess.open("user://update_tried.txt", FileAccess.WRITE)
	note.store_string(_tag)
	note.close()
	var zip := OS.get_user_data_dir().path_join("update.zip")
	_size = maxi(int(asset.get("size", 1)), 1)
	_text.text = "Getting version %s ..." % _tag
	_bar.visible = true
	_http.timeout = 0.0
	_http.download_file = zip
	_loading = true
	if _http.request(str(asset.get("browser_download_url", "")), PackedStringArray(["User-Agent: arpg-game"])) != OK:
		_fail("The download could not start")
		return
	var answer: Array = await _http.request_completed
	_loading = false
	if answer[0] != HTTPRequest.RESULT_SUCCESS or answer[1] != 200:
		_fail("The download stopped. Check your internet connection")
		return
	var digest := str(asset.get("digest", ""))
	if digest.begins_with("sha256:") and FileAccess.get_sha256(zip) != digest.trim_prefix("sha256:"):
		_fail("The download is damaged")
		return
	_text.text = "Installing version %s ..." % _tag
	_bar.value = 1.0
	_skip.visible = false
	await get_tree().process_frame
	await get_tree().process_frame
	if not _unpack(zip):
		_fail("The new files could not be written into the game folder")
		return
	DirAccess.remove_absolute(zip)
	var script := OS.get_user_data_dir().path_join("update.ps1")
	var file := FileAccess.open(script, FileAccess.WRITE)
	file.store_string(SWAP)
	file.close()
	if OS.create_process(shell, ["-NoProfile", "-ExecutionPolicy", "Bypass", "-File", script, "-Id", str(OS.get_process_id()), "-Dir", folder]) < 0:
		_fail("The update could not start")
		return
	get_tree().quit()


func _unpack(zip: String) -> bool:
	var target := folder.path_join("update_new")
	if DirAccess.make_dir_recursive_absolute(target) not in [OK, ERR_ALREADY_EXISTS]:
		return false
	var reader := ZIPReader.new()
	if reader.open(zip) != OK:
		return false
	for wanted: String in NEEDED:
		var bytes := reader.read_file(wanted)
		var file := FileAccess.open(target.path_join(wanted), FileAccess.WRITE)
		if bytes.is_empty() or file == null or not file.store_buffer(bytes):
			reader.close()
			return false
		file.close()
	reader.close()
	return true


func _process(_delta: float) -> void:
	if _loading:
		_bar.value = float(_http.get_downloaded_bytes()) / _size


func _fail(why: String) -> void:
	_loading = false
	_bar.visible = false
	_skip.visible = true
	_text.text = why + ".\nYou can play the version you have."
