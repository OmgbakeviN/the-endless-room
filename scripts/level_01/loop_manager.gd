extends RefCounted
## Round 0 is a safe reference, with no score awarded.
enum Phase { MEMORY, PLAY, COMPLETE }
const TARGET := 8
var phase: Phase = Phase.MEMORY
var progress: int = 0
var anomaly
var probability: float = 0.5

func _init(anomaly_manager) -> void:
	anomaly = anomaly_manager

func reset() -> void:
	phase = Phase.MEMORY
	progress = 0
	anomaly.apply("")

func submit(choice_anomaly: bool) -> String:
	if phase == Phase.COMPLETE:
		return "ignored"
	if phase == Phase.MEMORY:
		if choice_anomaly:
			reset()
			return "reference"
		phase = Phase.PLAY
		anomaly.next_round(probability)
		return "started"
	anomaly.record(choice_anomaly, choice_anomaly == anomaly.has_anomaly())
	if choice_anomaly != anomaly.has_anomaly():
		reset()
		return "incorrect"
	progress += 1
	if progress >= TARGET:
		progress = TARGET
		phase = Phase.COMPLETE
		anomaly.apply("")
		return "completed"
	anomaly.next_round(probability)
	return "correct"
