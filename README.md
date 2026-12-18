# Good Pizza, Great Pizza (Prototype)

## Game concept
**Genre:** Cozy 2D management simulation game.

The player runs a pizzeria, takes customer orders, prepares pizzas on the kitchen counter, and bakes them to earn money and keep customers happy. The goal is to fulfill orders accurately, earn tips, and expand the shop with new ingredients and upgrades.

## Current progress
- [x] Main scene layout and basic kitchen counter view
- [x] Top status HUD and ingredient icons display
- [x] Basic pizza base and topping placement — *core dough/sauce assembly works; baking and cutting polish are in progress*
- [ ] Tablet (MyPad) shop, recipes, and settings menu interactions
- [ ] Full day/night lighting transitions and customer babble audio

## Prototype screenshots
![First view of the prototype](screenshot-1.png)
*Customer dialogue and order view in the current prototype.*

![Second view of the prototype](screenshot-2.png)
*Kitchen counter view in Godot showing the pizza assembly station and oven.*

## How one feature works
- **Feature:** Scene signal connections and tray setup on start
- **File path:** `scripts/kitchen.gd`
- **Function / Component / Script:** `_ready()`
- **Trigger & Logic:** Triggered when the scene/node enters the scene tree (`_ready()`). If `GameManager` is available, it connects signals (`state_changed`, `dough_restocked`, `customer_served`, `ingredient_unlocked`, `day_started`) to handler functions and calls `_setup_trays()`.
- **What the player sees:** The scene starts with the trays initialized and ready to respond to game events such as state changes, dough restocks, served customers, unlocked ingredients, and new days.
- **Predicted effect of one change:** If `_setup_trays()` is not called or a signal connection like `dough_restocked` is removed, the trays would not be set up at start or the scene would stop reacting to that event.

## Semester 2 roadmap
| Feature | Description | Priority |
| --- | --- | --- |
| Tablet shop & unlocks | Open shop, recipes, and upgrades exclusively by clicking the MyPad tablet at the counter | High |
| Customer reactions & tips | Add dynamic mood expressions for order accuracy and smooth floating tip animations | High |
| Day/night cycle & audio | Smoothly darken exterior lighting toward evening and add Web Audio-style babble sounds | Medium |
| Verbatim order tickets | Show exact customer quotes on kitchen tickets without automated ingredient hints | Medium |
| Subtle dough feedback | Add gentle micro-shake feedback when rolling dough | Low |
