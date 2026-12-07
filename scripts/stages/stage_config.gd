class_name StageConfig
extends RefCounted

const STAGE_COUNT := 3


static func get_stage(index: int) -> Dictionary:
	match clampi(index, 1, STAGE_COUNT):
		1:
			return _stage_1()
		2:
			return _stage_2()
		_:
			return _stage_3()


static func stage_count() -> int:
	return STAGE_COUNT


static func _food_growth() -> Dictionary:
	return {
		"nyamuk": 3.0,
		"semut": 4.0,
		"ngengat": 5.0,
		"laba-laba": 7.0,
		"ulat": 6.0,
	}


static func _stage_1() -> Dictionary:
	return {
		"index": 1,
		"name": "Hatchling",
		"subtitle": "Belajar bergerak, makan, dan bertahan.",
		"growth_target": 70.0,
		"rig_scale": 0.5,
		"tutorial_steps": [
			["Cibun bergerak maju otomatis"],
			["W / S atau Panah: naik & turun", ["w", "s"]],
			["A / Panah Kiri: mundur saat tersangkut", ["a"]],
			["Shift: dash 2x kecepatan (cooldown 4 detik)", ["shift"]],
			["E: ambil makanan", ["e"]],
			["Esc: pause", ["esc"]],
		],
		"tutorial_step_time": 3.0,
		"food_species": ["nyamuk", "semut", "ulat"],
		"food_weights": [45.0, 35.0, 20.0],
		"food_growth": _food_growth(),
		"restorative_chance": 0.0,
		"web_spider_chance": 0.0,
		"obstacle_min": 1,
		"obstacle_max": 1,
		"obstacle_none_chance": 0.25,
		"web_chance": 0.0,
		"bush_chance": 0.55,
		"snake_bush_chance": 0.0,
		"snake_from_x": 3500.0,
		"snake_telegraph": 0.9,
		"cats_enabled": true,
		"cat_first_x": 5200.0,
		"cat_spacing_min": 3500.0,
		"cat_spacing_max": 5000.0,
		"cat_speed_mult": 1.0,
		"birds_enabled": false,
		"bird_first_x": 7000.0,
		"bird_spacing_min": 6000.0,
		"bird_spacing_max": 8000.0,
		"bird_telegraph": 1.5,
		"log_modulate": Color(1.0, 1.0, 1.0, 1.0),
		"background_modulate": Color(1.0, 1.0, 1.0, 1.0),
	}


static func _stage_2() -> Dictionary:
	return {
		"index": 2,
		"name": "Juvenile",
		"subtitle": "Predator mulai berburu. Pelajari pengorbanan.",
		"growth_target": 100.0,
		"rig_scale": 0.65,
		"tutorial_steps": [],
		"tutorial_step_time": 3.0,
		"food_species": ["nyamuk", "semut", "ngengat", "ulat"],
		"food_weights": [30.0, 25.0, 25.0, 20.0],
		"food_growth": _food_growth(),
		"restorative_chance": 0.2,
		"web_spider_chance": 0.55,
		"obstacle_min": 1,
		"obstacle_max": 2,
		"obstacle_none_chance": 0.18,
		"web_chance": 0.3,
		"bush_chance": 0.5,
		"snake_bush_chance": 0.0,
		"snake_from_x": 3500.0,
		"snake_telegraph": 0.9,
		"cats_enabled": true,
		"cat_first_x": 5200.0,
		"cat_spacing_min": 3500.0,
		"cat_spacing_max": 5000.0,
		"cat_speed_mult": 1.0,
		"birds_enabled": true,
		"bird_first_x": 7000.0,
		"bird_spacing_min": 6000.0,
		"bird_spacing_max": 8000.0,
		"bird_telegraph": 1.5,
		"log_modulate": Color(0.98, 0.95, 0.88, 1.0),
		"background_modulate": Color(0.92, 0.95, 0.85, 1.0),
	}


static func _stage_3() -> Dictionary:
	return {
		"index": 3,
		"name": "Adult",
		"subtitle": "Bertahan dari semua predator hingga dewasa.",
		"growth_target": 120.0,
		"rig_scale": 0.85,
		"tutorial_steps": [],
		"tutorial_step_time": 3.0,
		"food_species": ["nyamuk", "semut", "ngengat", "laba-laba", "ulat"],
		"food_weights": [24.0, 22.0, 20.0, 18.0, 16.0],
		"food_growth": _food_growth(),
		"restorative_chance": 0.25,
		"web_spider_chance": 0.65,
		"obstacle_min": 2,
		"obstacle_max": 3,
		"obstacle_none_chance": 0.08,
		"web_chance": 0.35,
		"bush_chance": 0.5,
		"snake_bush_chance": 0.35,
		"snake_from_x": 3500.0,
		"snake_telegraph": 0.78,
		"cats_enabled": true,
		"cat_first_x": 4200.0,
		"cat_spacing_min": 2800.0,
		"cat_spacing_max": 4000.0,
		"cat_speed_mult": 1.1,
		"birds_enabled": true,
		"bird_first_x": 5000.0,
		"bird_spacing_min": 4000.0,
		"bird_spacing_max": 6000.0,
		"bird_telegraph": 1.5,
		"log_modulate": Color(0.9, 0.92, 0.95, 1.0),
		"background_modulate": Color(0.8, 0.85, 0.9, 1.0),
	}
