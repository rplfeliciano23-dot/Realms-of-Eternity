class_name WFFarmingSystem
extends RefCounted
## Fazendas em grade. Cada canteiro guarda cultura, crescimento e irrigacao.

signal plot_changed(plot_id: int)

var plots: Dictionary = {}
var _next_plot_id: int = 1

func create_plot(tile: Vector2i) -> int:
    for id in plots:
        if plots[id].get("tile", Vector2i.ZERO) == tile:
            return int(id)
    var plot_id := _next_plot_id
    _next_plot_id += 1
    plots[plot_id] = {
        "tile": tile,
        "crop_id": &"",
        "growth_days": 0,
        "watered": false
    }
    plot_changed.emit(plot_id)
    return plot_id

func plant(plot_id: int, crop_id: StringName, bag: Inventory) -> bool:
    if not plots.has(plot_id):
        return false
    var crop_data := WFContentCatalog.crop(crop_id)
    if crop_data.is_empty():
        return false
    var plot: Dictionary = plots[plot_id]
    if StringName(str(plot.get("crop_id", ""))) != &"":
        return false
    var seed_id: StringName = crop_data["seed"]
    if not bag.remove_all({seed_id: 1}):
        return false
    plot["crop_id"] = crop_id
    plot["growth_days"] = 0
    plot["watered"] = false
    plots[plot_id] = plot
    plot_changed.emit(plot_id)
    return true

func water(plot_id: int) -> bool:
    if not plots.has(plot_id) or StringName(str(plots[plot_id].get("crop_id", ""))) == &"":
        return false
    var plot: Dictionary = plots[plot_id]
    plot["watered"] = true
    plots[plot_id] = plot
    plot_changed.emit(plot_id)
    return true

func advance_day(rained: bool = false) -> void:
    for id in plots.keys():
        var plot: Dictionary = plots[id]
        var crop_id := StringName(str(plot.get("crop_id", "")))
        if crop_id == &"":
            continue
        if bool(plot.get("watered", false)) or rained:
            plot["growth_days"] = int(plot.get("growth_days", 0)) + 1
        plot["watered"] = false
        plots[id] = plot
        plot_changed.emit(int(id))

func is_ready(plot_id: int) -> bool:
    if not plots.has(plot_id):
        return false
    var crop_id := StringName(str(plots[plot_id].get("crop_id", "")))
    if crop_id == &"":
        return false
    var crop_data := WFContentCatalog.crop(crop_id)
    return int(plots[plot_id].get("growth_days", 0)) >= int(crop_data.get("days", 1))

func growth_stage(plot_id: int) -> int:
    if not plots.has(plot_id):
        return 0
    var crop_id := StringName(str(plots[plot_id].get("crop_id", "")))
    if crop_id == &"":
        return 0
    var crop_data := WFContentCatalog.crop(crop_id)
    var days := maxi(1, int(crop_data.get("days", 1)))
    var progress := clampf(float(plots[plot_id].get("growth_days", 0)) / float(days), 0.0, 1.0)
    if progress >= 1.0:
        return 3
    if progress >= 0.66:
        return 2
    if progress >= 0.33:
        return 1
    return 0

func harvest(plot_id: int, bag: Inventory) -> bool:
    if not is_ready(plot_id):
        return false
    var plot: Dictionary = plots[plot_id]
    var crop_id := StringName(str(plot["crop_id"]))
    var crop_data := WFContentCatalog.crop(crop_id)
    var product_id: StringName = crop_data["product"]
    var amount := int(crop_data.get("yield", 1))
    var accepted := bag.add(product_id, amount)
    if accepted < amount:
        if accepted > 0:
            bag.remove_all({product_id: accepted})
        return false
    var regrow_days := int(crop_data.get("regrow", 0))
    if regrow_days > 0:
        plot["growth_days"] = maxi(0, int(crop_data["days"]) - regrow_days)
        plot["watered"] = false
    else:
        plot["crop_id"] = &""
        plot["growth_days"] = 0
        plot["watered"] = false
    plots[plot_id] = plot
    plot_changed.emit(plot_id)
    return true

func remove_plot(plot_id: int) -> bool:
    if not plots.has(plot_id):
        return false
    plots.erase(plot_id)
    plot_changed.emit(plot_id)
    return true

func to_save() -> Dictionary:
    var saved: Array[Dictionary] = []
    for id in plots:
        var plot: Dictionary = plots[id]
        var tile: Vector2i = plot.get("tile", Vector2i.ZERO)
        saved.append({
            "id": int(id),
            "tile": [tile.x, tile.y],
            "crop_id": String(plot.get("crop_id", "")),
            "growth_days": int(plot.get("growth_days", 0)),
            "watered": bool(plot.get("watered", false))
        })
    return {"next_plot_id": _next_plot_id, "plots": saved}

func load_save(data: Dictionary) -> void:
    plots.clear()
    _next_plot_id = maxi(1, int(data.get("next_plot_id", 1)))
    for value in data.get("plots", []):
        if not value is Dictionary:
            continue
        var tile_data: Array = value.get("tile", [0, 0])
        if tile_data.size() < 2:
            continue
        var id := int(value.get("id", _next_plot_id))
        plots[id] = {
            "tile": Vector2i(int(tile_data[0]), int(tile_data[1])),
            "crop_id": StringName(str(value.get("crop_id", ""))),
            "growth_days": maxi(0, int(value.get("growth_days", 0))),
            "watered": bool(value.get("watered", false))
        }
        _next_plot_id = maxi(_next_plot_id, id + 1)
