extends SceneTree
## The effect warm-up at start (main.gd _warm_up, water_view.gd warm_up), headless, --fixed-fps 60:
## 1. While it runs: a loading cover is up, the game clock holds still, one of every effect is drawn.
## 2. Once it ends: the cover is gone, the game runs, every warm-up effect is freed, the overlay idles.

var ok := true


func _initialize() -> void:
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame # main's _ready runs on the first frame
	var view = main.water_view
	var during: int = view.viewport.get_child_count()
	_expect(view.warming or during > view.WARM_UP.size(), "the warm-up has started")
	_expect(_cover(main) != null, "a loading cover is up")
	var tick0: int = main.sim.tick()
	await process_frame
	await process_frame
	_expect(main.sim.tick() == tick0, "the game holds still meanwhile (%d -> %d)" % [tick0, main.sim.tick()])
	_expect(view.rect.visible, "the effects draw meanwhile")
	var fl = view.fire.flame # the Fire ultimate stalled ~1 s on its first smoke, embers and marks
	_expect(not (fl.flames.is_empty() or fl.smokes.is_empty() or fl.embers.is_empty() or fl.marks.is_empty()), "every part of the flame system draws meanwhile")
	for i in 10:
		await process_frame
	_expect(not view.warming and _cover(main) == null, "the cover is gone")
	var left: Array = view.viewport.get_children().filter(func(c) -> bool: return c.get_script() in view.WARM_UP and c != view.water_shots) # water_shots: the overlay's own ranged driver
	_expect(left.is_empty(), "every warm-up effect is freed (%d left)" % left.size())
	_expect(not view.rect.visible and view.fire.flame.flames.is_empty(), "the overlay idles")
	var tick1: int = main.sim.tick()
	for i in 5:
		await process_frame
	_expect(main.sim.tick() > tick1, "the game runs")
	print("WARM UP %s" % ("OK" if ok else "FAIL"))
	quit(0 if ok else 1)


func _cover(main) -> Node:
	for c in main.get_node("UI").get_children():
		if c is ColorRect and c.get_child_count() > 0 and c.get_child(0) is Label and c.get_child(0).text == "Loading…":
			return c
	return null


func _expect(cond: bool, what: String) -> void:
	if not cond:
		printerr("WARM UP FAIL: ", what)
		ok = false
