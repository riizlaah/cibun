extends Node

signal growth_changed(value: float, max_value: float)
signal parts_changed(lost_parts: Array)
signal part_lost(part_id: String)
signal part_restored(part_id: String)
signal checkpoint_activated(position: Vector2)
signal all_legs_lost
signal stage_completed
signal predator_alerted(kind: String)
signal stage1_cat_caught(cat: Node)
signal sacrifice_blocked

#const StageConfig = preload("res://scripts/stages/stage_config.gd")

enum RunState { RUNNING, GAME_OVER, STAGE_COMPLETE }

const START_POSITION := Vector2(0.0, 360.0)
const STAGE_COUNT := 3

const PART_ORDER := ["tail", "back_left", "back_right", "front_left", "front_right"]
const LEG_PARTS := ["back_left", "back_right", "front_left", "front_right"]
const PART_NAMES := {
	"tail": "Ekor",
	"back_left": "Kaki 1",
	"back_right": "Kaki 2",
	"front_left": "Kaki 3",
	"front_right": "Kaki 4",
}

var run_state: int = RunState.RUNNING
var run_active := false
var current_stage := 1
var growth := 0.0
var growth_target := 70.0
var last_rig_scale := 0.5
var stage_config: Dictionary = {}
var lost_parts: Array[String] = []
var food_collected := 0
var game_over_reason := "Semua kaki Cibun hilang."

var has_checkpoint := false
var checkpoint_position := START_POSITION
var checkpoint_snapshot: Dictionary = {}

var sacrifice_unlocked := false
var stage1_cat_event_done := false
var stage1_cat: Node = null


func start_new_run() -> void:
	lost_parts.clear()
	food_collected = 0
	last_rig_scale = 0.5
	game_over_reason = "Semua kaki Cibun hilang."
	sacrifice_unlocked = false
	stage1_cat_event_done = false
	stage1_cat = null
	enter_stage(1)


func enter_stage(index: int) -> void:
	current_stage = clampi(index, 1, STAGE_COUNT)
	stage_config = StageConfig.get_stage(current_stage)
	growth_target = float(stage_config.get("growth_target", 100.0))
	growth = 0.0
	run_state = RunState.RUNNING
	run_active = true
	has_checkpoint = false
	checkpoint_position = START_POSITION
	checkpoint_snapshot.clear()
	sacrifice_unlocked = current_stage >= 2 or stage1_cat_event_done
	growth_changed.emit(growth, growth_target)
	parts_changed.emit(lost_parts)


func can_sacrifice() -> bool:
	return sacrifice_unlocked and run_state == RunState.RUNNING


func trigger_stage1_catch(cat: Node) -> bool:
	if stage1_cat_event_done:
		return false
	stage1_cat_event_done = true
	stage1_cat = cat
	stage1_cat_caught.emit(cat)
	return true


func notify_sacrifice_blocked() -> void:
	sacrifice_blocked.emit()


func advance_stage() -> bool:
	if current_stage >= STAGE_COUNT:
		return false
	enter_stage(current_stage + 1)
	return true


func legs_lost() -> int:
	var count := 0
	for part in lost_parts:
		if part in LEG_PARTS:
			count += 1
	return count


func speed_multiplier() -> float:
	return maxf(0.0, 1.0 - 0.25 * legs_lost())


func add_growth(amount: float) -> void:
	if run_state != RunState.RUNNING:
		return
	growth = minf(growth_target, growth + amount)
	growth_changed.emit(growth, growth_target)
	if growth >= growth_target:
		run_state = RunState.STAGE_COMPLETE
		stage_completed.emit()


func collect_food(species: String, restorative: bool) -> void:
	if run_state != RunState.RUNNING:
		return
	food_collected += 1
	if restorative:
		restore_last_lost()
		return

	var values: Dictionary = stage_config.get("food_growth", {})
	add_growth(float(values.get(species, 4.0)))


func sacrifice_next() -> String:
	if run_state != RunState.RUNNING:
		return ""
	if lost_parts.size() >= PART_ORDER.size():
		return ""

	var part: String = PART_ORDER[lost_parts.size()]
	lost_parts.append(part)
	parts_changed.emit(lost_parts)
	part_lost.emit(part)

	if legs_lost() >= 4:
		game_over_reason = "Semua kaki Cibun hilang."
		run_state = RunState.GAME_OVER
		all_legs_lost.emit()

	return part


func fail_run(reason: String) -> void:
	if run_state != RunState.RUNNING:
		return
	game_over_reason = reason
	run_state = RunState.GAME_OVER
	all_legs_lost.emit()


func restore_last_lost() -> String:
	if lost_parts.is_empty():
		return ""

	var part: String = lost_parts.pop_back()
	parts_changed.emit(lost_parts)
	part_restored.emit(part)
	return part


func activate_checkpoint(position: Vector2) -> void:
	if run_state != RunState.RUNNING:
		return

	checkpoint_position = position
	has_checkpoint = true
	checkpoint_snapshot = {
		"position": position,
		"growth": growth,
		"lost_parts": lost_parts.duplicate(),
	}
	checkpoint_activated.emit(position)


func restore_checkpoint() -> Vector2:
	if has_checkpoint:
		growth = float(checkpoint_snapshot.get("growth", 0.0))
		lost_parts.clear()
		for part in checkpoint_snapshot.get("lost_parts", []):
			lost_parts.append(String(part))
		checkpoint_position = checkpoint_snapshot.get("position", START_POSITION)
	else:
		growth = 0.0
		lost_parts.clear()
		checkpoint_position = START_POSITION

	run_state = RunState.RUNNING
	growth_changed.emit(growth, growth_target)
	parts_changed.emit(lost_parts)
	return checkpoint_position


func notify_predator(kind: String) -> void:
	predator_alerted.emit(kind)
