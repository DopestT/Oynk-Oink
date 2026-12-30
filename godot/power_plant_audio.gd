extends Node
# Small original two-voice synth. Bake the cues once, away from the action.
const RATE := 24000
const CUES := {
	"power": [196, 294, 392, 588],
	"plate": [392, 523, 784],
	"relay": [523, 659, 784, 1047],
	"bonus": [659, 988, 1319, 1568],
	"pickup": [880, 1320],
	"jump": [240, 360],
	"ready": [494, 740],
	"checkpoint": [330, 494, 659],
	"warning": [262, 196],
	"hit": [185, 139, 98],
	"clear": [392, 494, 587, 784, 988, 1175, 1568]
}
static var streams := {}
var voice := AudioStreamPlayer.new()
var accent := AudioStreamPlayer.new()

func _ready():
	add_child(voice)
	add_child(accent)
	if DisplayServer.get_name() != "headless": prepare()

static func prepare():
	if not streams.is_empty(): return
	for key in CUES:
		var step := 0.049 if key in ["jump","pickup"] else (0.109 if key == "clear" else 0.081)
		streams[key] = make_voice(CUES[key], step)

static func make_voice(notes: Array, step: float) -> AudioStreamWAV:
	var pcm := PackedByteArray()
	var count := ceili((notes.size()*step + 0.18) * RATE)
	pcm.resize(count*2)
	for i in range(count):
		var position := float(i)/RATE
		var index := mini(floori(position/step), notes.size()-1)
		var t := position - index*step
		var length := step if index < notes.size()-1 else step+0.18
		var fade := clampf(minf(t, length-t)/0.005,0.0,1.0) * exp(-8.0*t)
		var phase := TAU * t * float(notes[index])
		var sample := (sin(phase) + 0.18*sin(2.01*phase)) * fade
		pcm.encode_s16(i*2, roundi(6800*sample))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = pcm
	return wav

func cue(key: String):
	if not streams.has(key): return
	var channel := accent if key in ["jump","pickup","warning"] else voice
	channel.stream = streams[key]
	channel.play()

func _exit_tree():
	voice.stop()
	accent.stop()
