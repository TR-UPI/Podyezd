# W1y — двор из модели `Dvor-17`: всё в одном файле

**Для друга:** положи этот файл в репозиторий как `docs/tasks/codex_yard.md` (папка `docs/` общая,
добавлять можно) и дай Codex прочитать его вместе с `AGENTS.md` и `docs/tasks/codex.md`.

## Что уже сделала Claude-сторона (придёт с `git pull`)

| Что | Где | Статус |
|---|---|---|
| Модель двора | `art/models/dvor17.glb` (5.2 МБ, байт в байт исходник `Dvor-17.glb`) | ✅ |
| Строка подсказки входа | `data/strings.json` → `prompt_enter`: «Войти» / «Enter» | ✅ |
| Строка в `art/CREDITS.md` | автор / источник / лицензия модели | ⏳ заполнят люди |

Тебе остаётся всё ниже: настройки импорта, скрипты в `world/`, сцена двора, вход.
`data/strings.json` и `art/models/dvor17.glb` **не трогать** — нужна правка, скажи своему человеку.

---

Это уточнение задачи **W1**: CSG-блокаут двора
(`world/yard.tscn`) заменяется готовой моделью. Контракты §6 не меняются.
Коммиты: `W1: ...`. Время: 40–60 мин. Если не успеваешь к Синку 1 (2:00), делай по порядку шагов:
шаги 1–4 обязательны для беты, 5–6 — по возможности.

---

## Что за модель (проверено рендером в Godot 4.8)

- Файл от людей: `Dvor-17.glb`, 5.2 МБ, экспорт Blender glTF I/O 5.3. Единицы — метры, Y вверх.
- Двор-колодец 62 × 50 м: пятиэтажки **15** (запад), **17** (север), **19** (восток), ряд из 11 гаражей
  на юге, детская площадка с оградой, 6 лавок, 4 фонаря, 3 седана, контейнеры, 8 тополей, провода. Зима, ночь.
- 69 мешей, ~69 тыс. треугольников, 51 материал, 11 текстур 128×128, сэмплер nearest — под PS1 подходит.
- Двор **замкнут** со всех сторон (дома + гаражи) — выйти за карту можно только сквозь геометрию.
- Табличка над подъездом 17: «1 – 20» → 4 квартиры на этаж → кв. 12 на 3-м этаже, как в §1.

### Проблемы, которые нужно закрыть
1. **Свет сломан при импорте.** Интенсивности из Blender в физических единицах: Godot получает
   `light_energy` 2 935…50 547 у точечных и 847 у направленного → кадр полностью белый.
2. **Коллизий нет вообще.**
3. **Дома — сплошные коробки.** Внутри корпуса 17 по всей площади лежат горизонтальные плоскости:
   земля (y = −0.63 и −0.01), дно дома (−0.14), **крышка цоколя (y = 0.92)**, крыша (15.3–16.8).
   Все материалы двусторонние. Строить подъезд *внутри* коробки нельзя: крышка цоколя пройдёт
   через холл на уровне колена, земля — через лестницу в подвал. Резать меш в Blender — долго.
   **Решение для беты: вход в подъезд = перенос игрока во внутреннюю сцену (шаг 5).**
4. Окна горят слишком ярко и уютно — для хоррора приглушаем (шаг 2).
5. Задние фасады домов (`Уличный фасад *`, 8.7 тыс. треугольников) из двора не видны — удаляем.

---

## Координаты (локальные координаты модели, м)

| Объект | X | Y | Z |
|---|---|---|---|
| Дверь подъезда 17 (плоскость) | −0.63 … 0.63 | 0.46 … 2.58 | −15.81 |
| Площадка крыльца 17 (верх) | −1.83 … 1.83 | 0.45 | −16.04 … −14.40 |
| Ступени крыльца 17 (низ → верх) | −1.83 … 1.83 | 0 → 0.45 | −13.70 → −14.40 |
| Стенки крыльца 17 | ±1.56 | 0.38 … 2.81 | −16.05 … −14.50 |
| Фасад корпуса 17 со стороны двора | — | — | −15.9 |
| Фасад корпуса 15 / 19 со стороны двора | −21.9 / +21.9 | — | — |
| Земля двора (асфальт) | −21.9 … 21.9 | 0.0 | −15.9 … 14.8 |
| Гаражи (весь ряд) | −22.0 … 22.5 | 0 … 4.2 | 14.8 … 22.1 |
| Крыльцо 15 | −22.13 … −19.70 | 0 … 3.11 | −2.81 … 2.87 |
| Крыльцо 19 | 19.70 … 22.13 | 0 … 3.11 | −2.87 … 2.81 |

Сугробы у стен поднимаются до 0.77, площадка — до 0.19: игрок в них слегка «утопает», это нормально.

---

## Шаг 1 — положить модель в проект

- Файл **уже лежит** в `art/models/dvor17.glb` (Claude-сторона). Сделай `git pull`.
- Строку в `art/CREDITS.md` заполняют люди — если её ещё нет, напомни своему человеку.
- Godot при импорте извлечёт встроенные текстуры рядом с `.glb` (`dvor17_*.png`) — их и все `*.import`
  коммитим. `.glb` уже помечен `binary` в `.gitattributes`.
- Настройки импорта `dvor17.glb` (Import dock → Reimport):
  - `Meshes → Generate LODs` = **off** (лоу-поли, LOD только портит силуэты);
  - `Meshes → Light Baking` = **Disabled**;
  - `Import Script` = `res://world/yard_import.gd` (шаг 2).

## Шаг 2 — скрипт пост-импорта `world/yard_import.gd`

Работает при каждом реимпорте, поэтому в редакторе двор сразу выглядит правильно.
Делает: свет → нормальные значения; приглушает светящиеся окна; фильтр текстур nearest;
удаляет задние фасады; создаёт trimesh-коллизии для мелких объектов.

Godot заменяет `.` в именах узлов на `_` (`Гаражи.001` → `Гаражи_001`), поэтому сравниваем по префиксу.

```gdscript
@tool
extends EditorScenePostImport
## Post-import for art/models/dvor17.glb.
## Tames Blender light units, dims emissive windows, drops hidden geometry,
## adds trimesh collisions to small props.

# Node-name prefixes. Godot turns "." into "_" in node names.
const DROP_PREFIXES: Array[String] = ["Уличный фасад"]
const COLLIDE_PREFIXES: Array[String] = [
	"Седан", "Контейнеры", "Скамья", "Секции ограды", "Горка", "Карусель",
	"Качели", "Песочница", "Ракета", "Фонарь", "Тополь",
]
# Omni light name prefix -> [energy, range, shadow]. Longest prefixes first.
const OMNI: Array = [
	["Натриевый свет", 1.2, 14.0, false],
	["Гаражи", 0.5, 6.0, false],
	["Плафон 17", 2.0, 7.0, true],
	["Плафон", 0.6, 5.0, false],
	["Подъезд 17", 1.0, 5.0, false],
]
# Material name -> emission energy multiplier.
const EMISSION: Dictionary = {"warm": 0.6, "tv": 0.6, "bulb": 2.0}
const DIR_ENERGY := 0.08


func _post_import(scene: Node) -> Object:
	var to_drop: Array[Node] = []
	for n: Node in scene.find_children("*", "", true, false):
		var node_name := String(n.name)
		if _has_prefix(node_name, DROP_PREFIXES):
			to_drop.append(n)
		elif n is DirectionalLight3D:
			var d := n as DirectionalLight3D
			d.light_energy = DIR_ENERGY
			d.shadow_enabled = false
		elif n is OmniLight3D:
			_setup_omni(n as OmniLight3D, node_name)
		elif n is MeshInstance3D:
			_setup_mesh(n as MeshInstance3D, scene, _has_prefix(node_name, COLLIDE_PREFIXES))
	for n: Node in to_drop:
		n.get_parent().remove_child(n)
		n.free()
	return scene


func _setup_omni(l: OmniLight3D, node_name: String) -> void:
	for row: Array in OMNI:
		if node_name.begins_with(row[0]):
			l.light_energy = row[1]
			l.omni_range = row[2]
			l.shadow_enabled = row[3]
			return
	push_warning("yard_import: unknown light " + node_name)


func _setup_mesh(mi: MeshInstance3D, scene: Node, collide: bool) -> void:
	var mesh := mi.mesh
	for i in mesh.get_surface_count():
		var mat := mesh.surface_get_material(i) as StandardMaterial3D
		if mat == null:
			continue
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
		if EMISSION.has(mat.resource_name):
			mat.emission_energy_multiplier = EMISSION[mat.resource_name]
	if collide:
		mi.create_trimesh_collision()
		for c: Node in mi.get_children():
			if c is StaticBody3D:
				c.owner = scene  # without owner the body is not saved into the imported scene
				for s: Node in c.get_children():
					s.owner = scene


func _has_prefix(s: String, prefixes: Array[String]) -> bool:
	for p in prefixes:
		if s.begins_with(p):
			return true
	return false
```

Числа света — стартовые, подогнать на глаз **после** F1 (пост-процесс и туман сильно меняют картинку).
Идея света: ярче всего — плафон над подъездом 17 (маяк, куда идти); остальное тусклое.

## Шаг 3 — сцена `world/yard.tscn`

```
Yard (Node3D)                         — скрипт не нужен
├─ Model (instance art/models/dvor17.glb)
├─ Bounds (StaticBody3D, слой 1, маска 0)   — большие коллизии, BoxShape3D
├─ PlayerSpawn (Marker3D)             — (0, 0.1, 12.0), rotation 0 (смотрит на −Z, на подъезд 17)
└─ Entrance (StaticBody3D)            — шаг 5
```

**`Bounds`** — дочерние `CollisionShape3D` с `BoxShape3D` (центр → размер):

| Имя | Центр (x, y, z) | Размер (x, y, z) | Поворот |
|---|---|---|---|
| `Ground` | (0, −0.25, −0.55) | (43.8, 0.5, 30.7) | — |
| `House17` | (0, 8, −20.55) | (44.4, 16, 9.3) | — |
| `House15` | (−26.55, 8, 0) | (9.3, 16, 32.4) | — |
| `House19` | (26.55, 8, 0) | (9.3, 16, 32.4) | — |
| `Garages` | (0.25, 2.1, 18.45) | (44.5, 4.2, 7.3) | — |
| `Porch15` | (−20.9, 1.55, 0) | (2.43, 3.1, 5.7) | — |
| `Porch19` | (20.9, 1.55, 0) | (2.43, 3.1, 5.7) | — |
| `Porch17Floor` | (0, 0.225, −15.15) | (3.66, 0.45, 1.5) | — |
| `Porch17Ramp` | (0, 0.17, −14.05) | (3.66, 0.1, 0.84) | `rotation_degrees.x = 32.7` |
| `Porch17WallL` | (−1.7, 1.4, −15.2) | (0.25, 2.8, 1.6) | — |
| `Porch17WallR` | (1.7, 1.4, −15.2) | (0.25, 2.8, 1.6) | — |

- Ступени крыльца — только визуал, ходим по пандусу (как с лестницами в §2). Уклон 32.7° < 40°.
- Углы между коробками перекрываются — щелей наружу нет. Прыжка в игре нет, так что высота гаражей не важна.
- **Не** делай trimesh для `Зимний проезд` и корпусов: это лишние тысячи треугольников в физике,
  а коробки выше дают ту же стену.

## Шаг 4 — двор в `world/level.tscn`

- Инстанс `world/yard.tscn` со смещением **`position = (0, 0, 100)`**, чтобы двор не пересекался с
  подъездом, который строится около начала координат. Все координаты из этого файла — локальные для `Yard`.
- Игрок стартует на `Yard/PlayerSpawn` (W3: при сборке `main.tscn` ставь игрока туда).
- **Навмеш (W2):** двор в навмеш не входит — монстр туда не ходит.
  `NavigationRegion3D.navigation_mesh.geometry_source_geometry_mode = SOURCE_GEOMETRY_GROUPS_WITH_CHILDREN`,
  группа (например, `navmesh_source`) стоит только на корне подъезда. Группа внутренняя для `world/`.

## Шаг 5 — вход в подъезд: `world/yard_entrance.gd`

Дверь 17 в модели нарисована на стене и не открывается. Вход сделан интерактивным объектом с
переносом игрока внутрь. Это совпадает с завязкой из §1 (вошёл — дверь захлопнулась) и с §2
(«после входа двор недоступен»).

- Узел `Yard/Entrance`: `StaticBody3D`, **слой 4** (значение маски 8), маска 0, группа `interactable`.
  `CollisionShape3D` → `BoxShape3D` центр (0, 1.52, −15.70), размер (1.3, 2.1, 0.2).
- В подъезде (`world/level.tscn`) — `Marker3D` `InteriorEntry` в группе `interior_entry`: в тамбуре 1-го
  этажа, ~1 м от входной двери, смотрит **от** двери в подъезд. Сама входная дверь изнутри — `items/door.tscn`
  с `is_exit = true` (как в W1).

```gdscript
extends StaticBody3D
## Entrance 17 in the yard. One-way: moves the player into the stairwell and hides the yard.

@export var yard_root: Node3D  # the Yard node


func get_prompt() -> StringName:
	return &"prompt_enter"


func interact(player: Node) -> void:
	var entry := get_tree().get_first_node_in_group(&"interior_entry") as Node3D
	if entry == null:
		push_error("yard_entrance: no node in group interior_entry")
		return
	var body := player as CharacterBody3D
	body.global_transform = entry.global_transform
	body.velocity = Vector3.ZERO
	yard_root.visible = false  # also switches off the yard lights, incl. the directional one
	yard_root.process_mode = Node.PROCESS_MODE_DISABLED
	# A1: door slam sound here.
```

- Ключ строки `prompt_enter` («Войти» / «Enter») **уже есть** в `data/strings.json`.
- По желанию: 0.3 с чёрного экрана при переходе (`ColorRect` на своём `CanvasLayer` в `yard.tscn`).

## Шаг 6 — по желанию (если успеваешь до 4:00)

- **Туман во дворе.** Общий туман F1 (~12 м) прячет дома — это тоже атмосферно, менять не обязательно.
  Если хочется видеть пятиэтажки: отдельный `Environment` для двора (видимость ~30 м, ambient
  `Color(0.10, 0.12, 0.18)`, энергия 0.3), а `yard_entrance.gd` при переходе подменяет `environment`
  у `WorldEnvironment` на внутренний.
- **Мигание.** Когда будет готов `fx/flicker_light.gd` (F2) — повесить на натриевый фонарь у западных
  тополей (у которого x ≈ −11.6).

---

## Готово, когда

1. `godot --headless --path . --quit-after 120` — без `SCRIPT ERROR`, `Parse Error`, `Failed to load`.
2. В редакторе двор открывается **не белым**: видны дома, окна, фонари.
3. `F5`: игрок появляется во дворе лицом к подъезду 17. Обойти весь двор: нельзя пройти сквозь дома,
   гаражи, машины, ограду, лавки; нигде не провалиться; поднялся на крыльцо 17 без застревания.
4. У двери 17 появляется подсказка; `E` → игрок в тамбуре подъезда, двор не виден и не светит внутрь.
5. FPS не просел заметно относительно CSG-двора.

## Не делать (после беты)

- Резать модель в Blender, чтобы подъезд был внутри корпуса 17 без переноса.
- Гасить отдельные окна (нужно разделять меш в Blender), звук шагов по снегу, вторая модель двора для меню.
