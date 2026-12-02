"""Validate pyLights recipes/unlocks in a real Factorio data dump.

Usage: python scripts/check_recipe_unlocks.py <data-raw-dump.json> [py|pyhm]
Use 'py' or 'pyhm' for Pyanodon or Hard Mode; otherwise check standalone.
"""

import json
import sys
from pathlib import Path


BASE = {
    "small": ("pylights-floodlighting-1", {"steel-plate": 8, "iron-gear-wheel": 5, "electronic-circuit": 5, "copper-cable": 10}),
    "medium": ("pylights-floodlighting-2", {"steel-plate": 16, "iron-gear-wheel": 10, "electronic-circuit": 10, "copper-cable": 20}),
    "large": ("pylights-floodlighting-3", {"steel-plate": 32, "iron-gear-wheel": 20, "advanced-circuit": 10, "copper-cable": 40}),
    "huge": ("pylights-floodlighting-4", {"steel-plate": 64, "iron-gear-wheel": 40, "advanced-circuit": 20, "copper-cable": 80}),
}
PY = {
    "small": ("pylights-floodlighting-1", {"steel-plate": 8, "small-parts-01": 5, "electronic-circuit": 5, "copper-cable": 10}),
    "medium": ("pylights-floodlighting-2", {"steel-plate": 16, "small-parts-01": 10, "electronic-circuit": 10, "copper-cable": 20}),
    "large": ("pylights-floodlighting-3", {"refined-concrete": 10, "stainless-steel": 8, "nexelit-plate": 5, "electronic-circuit": 15}),
    "huge": ("pylights-floodlighting-4", {"refined-concrete": 20, "stainless-steel": 20, "nexelit-plate": 15, "advanced-circuit": 10}),
}


BASE_RESEARCH = {
    "small": (40, 30, {"automation-science-pack": 1, "logistic-science-pack": 1}),
    "medium": (60, 30, {"automation-science-pack": 1, "logistic-science-pack": 1, "chemical-science-pack": 1}),
    "large": (80, 30, {"automation-science-pack": 1, "logistic-science-pack": 1, "chemical-science-pack": 1}),
    "huge": (100, 45, {"automation-science-pack": 1, "logistic-science-pack": 1, "chemical-science-pack": 1}),
}
PY_RESEARCH = {
    "small": (50, 45, {"automation-science-pack": 2, "py-science-pack-1": 1}),
    "medium": (125, 60, {"automation-science-pack": 3, "py-science-pack-1": 2, "logistic-science-pack": 1}),
    "large": (300, 90, {"automation-science-pack": 6, "py-science-pack-1": 3, "logistic-science-pack": 2, "py-science-pack-2": 1}),
    "huge": (350, 120, {"automation-science-pack": 10, "py-science-pack-1": 6, "logistic-science-pack": 3, "py-science-pack-2": 2, "chemical-science-pack": 1}),
}


def check(data, expected, research):
    recipes, technologies = data["recipe"], data["technology"]
    unlocks = {}
    for name, tech in technologies.items():
        for effect in tech.get("effects", []):
            if effect["type"] == "unlock-recipe":
                unlocks.setdefault(effect["recipe"], []).append(name)

    def prerequisites(name):
        visited = {name}
        todo = [name]
        while todo:
            for prerequisite in technologies[todo.pop()].get("prerequisites", []):
                if prerequisite not in visited:
                    visited.add(prerequisite)
                    todo.append(prerequisite)
        return visited

    def obtainable(ingredient, researched):
        # Direct producer availability, not a complete solver for every upstream
        # dependency, mining route or crafting-machine requirement.
        for name, recipe in recipes.items():
            if recipe.get("hidden") or (not recipe.get("enabled", True) and not researched.intersection(unlocks.get(name, []))):
                continue
            if any(result.get("name") == ingredient and result.get("type", "item") == "item" for result in recipe.get("results", [])):
                return True
        return False

    for index, (tier, (technology, ingredients)) in enumerate(expected.items(), 1):
        name = f"pylights-{tier}"
        recipe = recipes[name]
        assert recipe.get("enabled") is False, f"{name} is enabled before research"
        assert unlocks.get(name) == [technology], (name, unlocks.get(name), technology)
        tech = technologies[technology]
        assert not tech.get("hidden") and tech.get("enabled", True), (name, technology)
        direct = set(tech.get("prerequisites", []))
        assert not any(name.startswith("electric-energy-distribution-") for name in direct), (technology, direct)
        if index == 1:
            assert {"lamp", "steel-processing", "electronics"} <= direct, (technology, direct)
        else:
            assert f"pylights-floodlighting-{index - 1}" in direct, (technology, direct)
        count, time, packs = research[tier]
        unit = tech["unit"]
        assert unit["count"] == count and unit["time"] == time, (technology, unit)
        assert dict(unit["ingredients"]) == packs, (technology, unit)
        assert set(packs) <= prerequisites(technology), (technology, packs)
        actual = {i["name"]: i["amount"] for i in recipe["ingredients"]}
        assert actual == ingredients, (name, actual, ingredients)
        assert all(i["type"] == "item" and i["name"] in data["item"] for i in recipe["ingredients"]), name
        researched = prerequisites(technology)
        unavailable = [item for item in ingredients if not obtainable(item, researched)]
        assert not unavailable, f"{name}: no direct enabled/unlocked producer found for {unavailable}"
        print(f"PASS: {name} unlocks at {technology}, uses {actual}")
        print(f"  Research: {count} x {time}s, {packs}; prerequisite count: {len(researched) - 1}")


if __name__ == "__main__":
    data = json.loads(Path(sys.argv[1]).read_text(encoding="utf-8"))
    py = len(sys.argv) > 2 and sys.argv[2] in ("py", "pyhm")
    check(data, PY if py else BASE, PY_RESEARCH if py else BASE_RESEARCH)
