extends "res://tests/lib/test_case.gd"
# ART-4: every contract audio file loads, loops where required, WAVs do not clip.

const MUSIC := ["menu", "ch01_explore", "ch01_combat", "ch01_boss", "ch01_ending", "m_tune"]
const MUSIC_LOOPS := ["menu", "ch01_explore", "ch01_combat", "ch01_boss"]
const AMBIENCE := ["lab_hum", "gallery_machinery", "alarm_loop", "rain_city", "wind_high"]
const SFX := ["footstep_01", "footstep_02", "footstep_03", "footstep_04", "land", "pistol_fire", "pistol_reload", "pistol_empty",
	"hit_confirm", "player_hurt", "player_death", "takedown", "pickup", "terminal_beep", "readable_open", "keypad_press", "keypad_ok",
	"keypad_error", "door_open", "blast_door_close", "vault_door_open", "breaker_on", "lift_loop", "lift_stop", "pod_hiss",
	"drone_hum_loop", "drone_alert", "drone_beam_charge", "drone_beam_fire", "drone_destroyed", "guardian_step",
	"guardian_beam_charge", "guardian_beam", "guardian_charge", "guardian_hurt", "guardian_destroyed", "echo_on", "echo_off",
	"flicker_sting", "ui_move", "ui_confirm", "ui_back"]
const SFX_LOOPS := ["lift_loop", "drone_hum_loop"]

func test_music_and_ambience() -> void:
	for n in MUSIC:
		var s := load("res://assets/audio/music/%s.ogg" % n) as AudioStreamOggVorbis
		check(s != null and s.get_length() > 1.0, "music " + n)
		if s: check(s.loop == (n in MUSIC_LOOPS), "music loop flag " + n)
	for n in AMBIENCE:
		var s := load("res://assets/audio/ambience/%s.ogg" % n) as AudioStreamOggVorbis
		check(s != null and s.get_length() > 1.0, "ambience " + n)
		if s: check(s.loop, "ambience loop " + n)

func test_sfx_wavs() -> void:
	for n in SFX:
		var s := load("res://assets/audio/sfx/%s.wav" % n) as AudioStreamWAV
		check(s != null and s.get_length() > 0.0, "sfx " + n)
		if s == null: continue
		check((s.loop_mode != AudioStreamWAV.LOOP_DISABLED) == (n in SFX_LOOPS), "sfx loop mode " + n)
		var d := FileAccess.get_file_as_bytes("res://assets/audio/sfx/%s.wav" % n) # source PCM, 44-byte header
		var peak := 0
		for i in range(44, d.size() - 1, 2):
			peak = maxi(peak, absi(d.decode_s16(i)))
		check(peak > 100 and peak <= 29000, "sfx peak %s = %d (limit -1 dBFS ~ 29204)" % [n, peak])
