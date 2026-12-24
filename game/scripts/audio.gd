extends Node

const NAMES: Array[String] = ["engine", "music", "city", "rain", "coin", "jump", "land", "swerve", "crash", "splash",
	"horn", "click", "record", "siren", "bark", "moo", "brake", "power", "shield", "bell"]
const LOOPS: Array[String] = ["engine", "music", "city", "rain"]
const VOLUME := {"engine": -15.0, "music": -11.0, "city": -20.0, "rain": -12.0, "horn": -10.0, "swerve": -9.0, "click": -8.0, "siren": -12.0}

var players := {}
var music_on := true
var sound_on := true

func _ready() -> void:
	for bus in ["Music", "Effects"]:
		if AudioServer.get_bus_index(bus) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
	for sound in NAMES:
		var stream: AudioStreamWAV = load("res://audio/%s.wav" % sound)
		if sound in LOOPS:
			stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
			stream.loop_end = int(stream.get_length() * stream.mix_rate)
		var player := AudioStreamPlayer.new()
		player.stream = stream
		player.bus = "Music" if sound == "music" else "Effects"
		player.volume_db = VOLUME.get(sound, -4.0)
		add_child(player)
		players[sound] = player
	play("city")

func play(sound: String) -> void:
	players[sound].play()

func stop(sound: String) -> void:
	players[sound].stop()

# Coins climb in pitch as the combo grows.
func coin(multiplier: int) -> void:
	players["coin"].pitch_scale = 1.0 + 0.12 * (multiplier - 1)
	play("coin")

func engine_pitch(speed: float) -> void:
	players["engine"].pitch_scale = 0.75 + speed / 40.0

# Silences the buses to match music_on and sound_on.
func apply_switches() -> void:
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Music"), not music_on)
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Effects"), not sound_on)
