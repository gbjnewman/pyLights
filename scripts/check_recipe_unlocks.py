"""Validate pyLights recipes/unlocks in a real Factorio data dump.

Usage: python scripts/check_recipe_unlocks.py <data-raw-dump.json> [py|pyhm]
Use 'py' or 'pyhm' for Pyanodon or Hard Mode; otherwise check base fallback.
"""

import json
import sys
from pathlib import Path


BASE = {
    "small": ("electric-energy-distribution-1", {"steel-plate": 8, "iron-gear-wheel": 5, "electronic-circuit": 5, "copper-cable": 10}),
    "medium": ("electric-energy-distribution-2", {"steel-plate": 16, "iron-gear-wheel": 10, "electronic-circuit": 10, "copper-cable": 20}),
    "large": ("electric-energy-distribution-2", {"steel-plate": 32, "iron-gear-wheel": 20, "advanced-circuit": 10, "copper-cable": 40}),
    "huge": ("electric-energy-distribution-2", {"steel-plate": 64, "iron-gear-wheel": 40, "advanced-circuit": 20, "copper-cable": 80}),
}
PY = {
    "small": ("electric-energy-distribution-1", {"steel-plate": 8, "small-parts-01": 5, "electronic-circuit": 5, "copper-cable": 10}),
    "medium": ("electric-energy-distribution-2", {"steel-plate": 16, "small-parts-01": 10, "electronic-circuit": 10, "copper-cable": 20}),
    "large": ("electric-energy-distribution-3", {"refined-concrete": 10, "stainless-steel": 8, "nexelit-plate": 5, "electronic-circuit": 15}),
    "huge": ("electric-energy-distribution-4", {"refined-concrete": 20, "stainless-steel": 20, "nexelit-plate": 15, "advanced-circuit": 10}),
}


def check(data, expected):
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

    for tier, (technology, ingredients) in expected.items():
        name = f"pylights-{tier}"
        recipe = recipes[name]
        assert recipe.get("enabled") is False, f"{name} is enabled before research"
        assert unlocks.get(name) == [technology], (name, unlocks.get(name), technology)
        tech = technologies[technology]
        assert not tech.get("hidden") and tech.get("enabled", True), (name, technology)
        actual = {i["name"]: i["amount"] for i in recipe["ingredients"]}
        assert actual == ingredients, (name, actual, ingredients)
        assert all(i["type"] == "item" and i["name"] in data["item"] for i in recipe["ingredients"]), name
        researched = prerequisites(technology)
        unavailable = [item for item in ingredients if not obtainable(item, researched)]
        assert not unavailable, f"{name}: no direct enabled/unlocked producer found for {unavailable}"
        print(f"PASS: {name} unlocks at {technology}, uses {actual}")
        packs = [i[0] for i in tech.get("unit", {}).get("ingredients", [])]
        print(f"  Science packs: {packs}; prerequisite count: {len(researched) - 1}")


if __name__ == "__main__":
    data = json.loads(Path(sys.argv[1]).read_text(encoding="utf-8"))
    check(data, PY if len(sys.argv) > 2 and sys.argv[2] in ("py", "pyhm") else BASE)
