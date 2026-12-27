






class_name Audio
extends RefCounted



const BUSES =  {
	"gunshot": &"Weapons", 
	"suppressed": &"Weapons", 
	"handling": &"Weapons", 
	"explosion": &"Explosions", 
	"debris": &"Explosions", 
	"step": &"World", 
	"impact": &"World", 
	"hit": &"World", 
	"body": &"World", 
	"gore": &"World", 
	"drip": &"World", 
	"ui": &"UI", 
	"ambience": &"Ambience", 
	"tool": &"Weapons", 
	"bow": &"Weapons", 
	"vitals": &"Vitals", 
	"voice": &"Voices", 
	"shout": &"Voices", 
}
const NAMES: Array[StringName] = [&"Hearing", &"Vitals", &"Weapons", &"Explosions", &"World", &"Voices", &"UI", &"Ambience"]
const SENDS =  {
	&"Weapons": &"Hearing", 
	&"Explosions": &"Hearing", 
	&"World": &"Hearing", 
	&"Voices": &"Hearing", 
	&"Ambience": &"Hearing", 
}
const HEARING_FX =  ["low_pass", "distortion", "chorus", "amplify", "reverb"]



const MIN_DB =  -40.0

static var _built =  false




static func bus_of(reach: String) -> StringName:
	_build()
	return BUSES.get(reach, &"World")




static func apply() -> void :
	_build()
	_level(&"Master", GameSettings.volume)
	_level(&"Weapons", GameSettings.volume_weapons)
	_level(&"Explosions", GameSettings.volume_explosions)
	_level(&"World", GameSettings.volume_world)
	_level(&"Voices", GameSettings.volume_voice if GameSettings.npc_voice else 0.0)
	_level(&"UI", GameSettings.volume_ui)
	_level(&"Ambience", GameSettings.volume_ambience)


static func _build() -> void :
	if _built:
		return
	_built = true
	for bus in NAMES:
		if AudioServer.get_bus_index(bus) >= 0:
			continue
		var at =  AudioServer.bus_count
		AudioServer.add_bus(at)
		AudioServer.set_bus_name(at, bus)
	for bus in NAMES:
		AudioServer.set_bus_send(AudioServer.get_bus_index(bus), SENDS.get(bus, &"Master"))
	_hearing_chain()
	_ambience_chain()
	_weapons_chain()
	apply()


static func _hearing_chain() -> void :
	var i =  AudioServer.get_bus_index(&"Hearing")
	if i < 0 or AudioServer.get_bus_effect_count(i) > 0:
		return
	var lp =  AudioEffectLowPassFilter.new()
	lp.cutoff_hz = 20500.0
	lp.resonance = 0.5
	var dist =  AudioEffectDistortion.new()
	dist.mode = AudioEffectDistortion.MODE_OVERDRIVE
	dist.drive = 0.0
	dist.pre_gain = 0.0
	dist.post_gain = 0.0
	dist.keep_hf_hz = 16000.0
	var ch =  AudioEffectChorus.new()
	ch.voice_count = 2
	ch.dry = 1.0
	ch.wet = 0.0
	ch.set_voice_rate_hz(0, 0.8)
	ch.set_voice_depth_ms(0, 4.0)
	ch.set_voice_rate_hz(1, 0.53)
	ch.set_voice_depth_ms(1, 5.5)
	var amp =  AudioEffectAmplify.new()
	amp.volume_db = 0.0
	var rv =  AudioEffectReverb.new()
	rv.room_size = 0.28
	rv.damping = 0.9
	rv.spread = 0.6
	rv.hipass = 0.0
	rv.predelay_msec = 18.0
	rv.predelay_feedback = 0.2
	rv.dry = 1.0
	rv.wet = 0.0
	for e in [lp, dist, ch, amp, rv]:
		AudioServer.add_bus_effect(i, e)
	for k in 5:
		AudioServer.set_bus_effect_enabled(i, k, false)


static func _ambience_chain() -> void :
	var i =  AudioServer.get_bus_index(&"Ambience")
	if i < 0 or AudioServer.get_bus_effect_count(i) > 0:
		return
	var lp =  AudioEffectLowPassFilter.new()
	lp.cutoff_hz = 20000.0
	lp.resonance = 0.5
	AudioServer.add_bus_effect(i, lp)
	AudioServer.set_bus_effect_enabled(i, 0, false)


static func _weapons_chain() -> void :
	var i =  AudioServer.get_bus_index(&"Weapons")
	if i < 0 or AudioServer.get_bus_effect_count(i) > 0:
		return
	var lim =  AudioEffectHardLimiter.new()
	lim.ceiling_db = -0.5
	lim.release = 0.08
	AudioServer.add_bus_effect(i, lim)


static func ambience_filter() -> AudioEffectLowPassFilter:
	_build()
	var i =  AudioServer.get_bus_index(&"Ambience")
	if i < 0 or AudioServer.get_bus_effect_count(i) == 0:
		return null
	return AudioServer.get_bus_effect(i, 0) as AudioEffectLowPassFilter


static func set_ambience_filter(on: bool) -> void :
	var i =  AudioServer.get_bus_index(&"Ambience")
	if i >= 0 and AudioServer.get_bus_effect_count(i) > 0 and AudioServer.is_bus_effect_enabled(i, 0) != on:
		AudioServer.set_bus_effect_enabled(i, 0, on)


static func hearing_effect(name: String) -> AudioEffect:
	_build()
	var i =  AudioServer.get_bus_index(&"Hearing")
	var k =  HEARING_FX.find(name)
	if i < 0 or k < 0 or k >= AudioServer.get_bus_effect_count(i):
		return null
	return AudioServer.get_bus_effect(i, k)


static func set_hearing_effect(name: String, on: bool) -> void :
	var i =  AudioServer.get_bus_index(&"Hearing")
	var k =  HEARING_FX.find(name)
	if i < 0 or k < 0 or k >= AudioServer.get_bus_effect_count(i):
		return
	if AudioServer.is_bus_effect_enabled(i, k) != on:
		AudioServer.set_bus_effect_enabled(i, k, on)


static func _level(bus: StringName, value: float) -> void :
	var i =  AudioServer.get_bus_index(bus)
	if i < 0:
		return
	var off =  value <= 0.001
	AudioServer.set_bus_mute(i, off)
	AudioServer.set_bus_volume_db(i, 0.0 if off else maxf(linear_to_db(value), MIN_DB))
