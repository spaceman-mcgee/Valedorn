extends Node2D
## Two fully authored procedural maps, blocking terrain, doors and quest props.
## Tile graphics are local PNGs. To make future maps, edit setup_zone() below.

const TILE_SIZE := 32
const TILES := {
    "grass": preload("res://assets/tiles/grass.png"),
    "grass2": preload("res://assets/tiles/grass2.png"),
    "path": preload("res://assets/tiles/path.png"),
    "path2": preload("res://assets/tiles/path2.png"),
    "forest_floor": preload("res://assets/tiles/forest_floor.png"),
    "forest_floor2": preload("res://assets/tiles/forest_floor2.png"),
    "water": preload("res://assets/tiles/water.png"),
    "shore": preload("res://assets/tiles/shore.png"),
    "stone": preload("res://assets/tiles/stone.png"),
}
const PROPS := {
    "tree": preload("res://assets/props/tree.png"),
    "pine": preload("res://assets/props/tree1.png"),
    "rock": preload("res://assets/props/rock.png"),
    "flowers": preload("res://assets/props/flowers.png"),
    "sign": preload("res://assets/props/sign.png"),
    "rune": preload("res://assets/props/rune.png"),
    "lantern": preload("res://assets/props/lantern.png"),
    "tracks": preload("res://assets/props/tracks.png"),
    "house_ochre": preload("res://assets/props/house_ochre.png"),
    "house_blue": preload("res://assets/props/house_blue.png"),
    "house_red": preload("res://assets/props/house_red.png"),
}

var zone := "greenmere"
var map_width := 50
var map_height := 34
var scenery: Array[Dictionary] = []
var objects: Array[Dictionary] = []
var solid_bodies: Array[StaticBody2D] = []
var collected: Array[String] = []
var player_quest_step := 0
var forest_areas := [Vector2(14, 8), Vector2(27, 23), Vector2(40, 10)]

func setup_zone(next_zone: String, discovered: Array[String], quest_step: int) -> void:
    zone = next_zone
    map_width = 50 if zone == "greenmere" else 52
    map_height = 34
    collected = discovered.duplicate()
    player_quest_step = quest_step
    for body in solid_bodies:
        if is_instance_valid(body):
            body.queue_free()
    solid_bodies.clear()
    scenery.clear()
    objects.clear()
    if zone == "greenmere":
        _make_greenmere()
    else:
        _make_woods()
    queue_redraw()

func point(x: int, y: int) -> Vector2:
    return Vector2(x * TILE_SIZE + 16, y * TILE_SIZE + 16)

func _add_object(id: String, name: String, at: Vector2, kind: String, image_name: String = "", actor: String = "") -> void:
    objects.append({"id": id, "name": name, "pos": at, "kind": kind, "image": image_name, "actor": actor})

func _add_prop(image_name: String, at: Vector2, blocks: bool = false) -> void:
    scenery.append({"image": image_name, "pos": at})
    if blocks:
        if image_name.begins_with("house"):
            _block(at + Vector2(0, -53), Vector2(94, 72))
        elif image_name == "rock":
            _block(at + Vector2(0, -12), Vector2(29, 20))
        else:
            _block(at + Vector2(0, -12), Vector2(21, 18))

func _block(center: Vector2, size: Vector2) -> void:
    var body := StaticBody2D.new()
    body.collision_layer = 1
    body.collision_mask = 1
    body.position = center
    var collision := CollisionShape2D.new()
    var rectangle := RectangleShape2D.new()
    rectangle.size = size
    collision.shape = rectangle
    body.add_child(collision)
    add_child(body)
    solid_bodies.append(body)

func _near_important(x: int, y: int, anchors: Array[Vector2], radius: float) -> bool:
    for at in anchors:
        if Vector2(x, y).distance_to(at) < radius:
            return true
    return false

func _make_greenmere() -> void:
    var houses: Array[Vector2] = [point(10, 12), point(31, 12), point(12, 29), point(35, 28)]
    _add_prop("house_ochre", houses[0], true)
    _add_prop("house_blue", houses[1], true)
    _add_prop("house_red", houses[2], true)
    _add_prop("house_ochre", houses[3], true)
    var rng := RandomNumberGenerator.new()
    rng.seed = 14501
    var anchors: Array[Vector2] = [Vector2(22, 17), Vector2(19, 16), Vector2(10, 12), Vector2(31, 12), Vector2(12, 29), Vector2(35, 28), Vector2(6, 26), Vector2(47, 17)]
    for y in range(1, map_height - 1):
        for x in range(1, map_width - 1):
            if _is_town_path(x, y) or _near_important(x, y, anchors, 5.3):
                continue
            if x > 43 and y > 12 and y < 23:
                continue
            if _is_pond(x, y):
                continue
            if (x < 4 or y < 4 or x > 45 or y > 31) and rng.randf() < 0.72:
                _add_prop("tree" if rng.randf() < 0.4 else "pine", point(x, y), true)
            elif rng.randf() < 0.078:
                _add_prop("tree", point(x, y), true)
            elif rng.randf() < 0.035:
                _add_prop("flowers", point(x, y))
    for py in range(22, 32):
        for px in range(2, 11):
            if _is_pond(px, py):
                _block(point(px, py), Vector2(31, 31))
    _add_object("tamsin", "Tamsin Alder", point(22, 18), "npc", "", "tamsin")
    _add_object("reeve", "Guild Scout Reeve", point(34, 18), "npc", "", "reeve")
    _add_object("edda", "Edda the Herbalist", point(14, 22), "npc", "", "edda")
    _add_object("woods_gate", "Path to the Twilight Woods", point(47, 17), "exit", "sign")
    _add_object("notice", "Adventurers' Noticeboard", point(23, 14), "notice", "sign")

func _make_woods() -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = 88302
    var anchors: Array[Vector2] = [Vector2(2, 17), Vector2(14, 8), Vector2(27, 23), Vector2(40, 10), Vector2(40, 25)]
    for y in range(1, map_height - 1):
        for x in range(1, map_width - 1):
            if _is_forest_path(x, y) or _near_important(x, y, anchors, 3.7):
                continue
            var chance := 0.14
            if y < 4 or y > 29 or x > 47 or x < 3:
                chance = 0.86
            if rng.randf() < chance:
                _add_prop("pine" if rng.randf() < 0.66 else "tree", point(x, y), true)
            elif rng.randf() < 0.04:
                _add_prop("rock", point(x, y), true)
            elif rng.randf() < 0.05:
                _add_prop("flowers", point(x, y))
    _add_object("town_gate", "Trail back to Greenmere", point(3, 17), "exit", "sign")
    _add_object("rune", "Ancient Boundary Stone", point(14, 8), "clue", "rune")
    _add_object("lantern", "Abandoned Lantern", point(27, 23), "clue", "lantern")
    _add_object("tracks", "Unnatural Tracks", point(40, 10), "clue", "tracks")
    _add_prop("rock", point(44, 28))

func _is_pond(x: int, y: int) -> bool:
    return pow((float(x) - 6.0) / 4.1, 2) + pow((float(y) - 26.0) / 3.7, 2) <= 1.0

func _is_town_path(x: int, y: int) -> bool:
    if x >= 2 and abs(y - 17) <= 1:
        return true
    if abs(x - 22) <= 1 and y >= 10 and y <= 29:
        return true
    if abs(y - 23) <= 1 and x >= 10 and x <= 37:
        return true
    return false

func _is_forest_path(x: int, y: int) -> bool:
    var middle := 17.0 + 2.6 * sin(float(x) * 0.19)
    return abs(float(y) - middle) < 1.8

func _draw() -> void:
    var background := Color("385e4c") if zone == "twilight_woods" else Color("508354")
    draw_rect(Rect2(0, 0, map_width * TILE_SIZE, map_height * TILE_SIZE), background)
    for y in range(map_height):
        for x in range(map_width):
            var tile_name := "grass"
            if zone == "greenmere":
                if _is_pond(x, y):
                    tile_name = "water"
                elif _is_town_path(x, y):
                    tile_name = "path" if (x * 17 + y) % 7 else "path2"
                else:
                    tile_name = "grass" if (x * 13 + y * 19) % 7 else "grass2"
            else:
                if _is_forest_path(x, y):
                    tile_name = "path" if (x * 7 + y) % 6 else "path2"
                else:
                    tile_name = "forest_floor" if (x * 13 + y * 17) % 6 else "forest_floor2"
            draw_texture_rect(TILES[tile_name], Rect2(x * TILE_SIZE, y * TILE_SIZE, TILE_SIZE, TILE_SIZE), false)
    # Texture origins are at their top-left; foot positions are the scene points.
    for prop in scenery:
        var tex: Texture2D = PROPS[prop["image"]]
        var foot: Vector2 = prop["pos"]
        var position_top_left := foot - Vector2(tex.get_width() / 2.0, tex.get_height() - 6)
        draw_texture(tex, position_top_left)
    for object in objects:
        var at: Vector2 = object["pos"]
        if object["kind"] == "npc":
            var actor: Texture2D = load("res://assets/actors/%s.png" % object["actor"])
            draw_texture(actor, at - Vector2(16, 35))
        elif object["image"] != "":
            var tex: Texture2D = PROPS[object["image"]]
            draw_texture(tex, at - Vector2(tex.get_width() / 2.0, tex.get_height() - 7.0))
        if object["kind"] == "clue" and not collected.has(object["id"]):
            draw_arc(at - Vector2(0, 30), 19, 0, TAU, 30, Color(0.65, 0.91, 0.78, 0.5), 2.5)
    # An understated map border to make the bounded prototype legible.
    draw_rect(Rect2(0, 0, map_width * TILE_SIZE, map_height * TILE_SIZE), Color("1d3634"), false, 10.0)

func find_interactable(at: Vector2, max_distance: float = 69.0) -> Dictionary:
    var nearest: Dictionary = {}
    var nearest_distance := max_distance
    for object in objects:
        if object["kind"] == "clue" and collected.has(object["id"]):
            continue
        var distance := at.distance_to(object["pos"])
        if distance < nearest_distance:
            nearest_distance = distance
            nearest = object
    return nearest
