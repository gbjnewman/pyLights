"""Validate the temporary pole-placement preview diagnostic prototypes."""

import json
import sys
from pathlib import Path

data = json.loads(Path(sys.argv[1]).read_text(encoding="utf-8"))
interfaces = data["electric-energy-interface"]
lamps = data["lamp"]
items = data["item"]

tiers = ("small", "medium", "large", "huge")
interface_modes = {
    "interface-secondary": "secondary-input",
    "interface-dynamic": "dynamic",
}

checked = 0

for tier in tiers:
    for suffix, priority in interface_modes.items():
        entity_name = f"pylights-preview-{suffix}-{tier}"
        item_name = f"{entity_name}-item"
        entity = interfaces[entity_name]
        item = items[item_name]

        assert item["place_result"] == entity_name, (item_name, item["place_result"])
        assert entity["energy_source"]["type"] == "electric", entity_name
        assert entity["energy_source"]["usage_priority"] == priority, entity_name
        assert entity["energy_usage"] == "1W", (entity_name, entity["energy_usage"])
        checked += 1

    entity_name = f"pylights-preview-lamp-{tier}"
    item_name = f"{entity_name}-item"
    entity = lamps[entity_name]
    item = items[item_name]

    assert item["place_result"] == entity_name, (item_name, item["place_result"])
    assert entity["energy_source"]["type"] == "electric", entity_name
    assert entity["energy_source"]["usage_priority"] == "lamp", entity_name
    assert entity["energy_usage_per_tick"] == "1W", (
        entity_name,
        entity["energy_usage_per_tick"],
    )
    checked += 1

assert checked == 12, checked
print("PASS: 8 electric-energy-interface and 4 native-lamp preview test prototypes loaded.")
