# Задачи Claude-стороны (ты + Claude)

Читать вместе с `AGENTS.md`. Твои папки: `project.godot`, `core/`, `player/`, `items/`, `ui/`, `data/strings.json`.
Формат задачи: **файлы → что сделать → готово, когда → зависит от**.
Берёшь задачу — пишешь напарнику «беру P3». Коммит начинается с ID.
Порядок и время по минутам — в `claude_steps.md`.

---

## C1 — ядро проекта (0:00–0:30)
**Файлы:** `core/game.gd`, `core/noise.gd`, `core/strings.gd`, `core/tuning.gd`, `data/strings.json`, `project.godot`.
1. Автозагрузки `Game`, `Noise`, `Strings` строго по сигнатурам из §6.
2. `Game.reset()`: чистит инвентарь, `power_on = false`, `input_locked = false`, новый `door_code` (`"%03d" % randi_range(0, 999)`), `objective_changed`.
3. `Game.start_run()` / `go_to_menu()` через `get_tree().change_scene_to_file`. Пока `main.tscn` нет — `push_warning`.
4. `tuning.gd` — `class_name Tuning`, все числа из §3 как `const`.
5. `Strings`: грузит JSON, `t()` возвращает ключ, если перевода нет (чтобы сразу видеть пропуски).
6. Имена слоёв уже в `project.godot`; Input Map (§6) дописать туда же текстом и проверить в редакторе.
7. Главная сцена — временная `ui/main_menu.tscn` с одной кнопкой «Играть».

**Готово, когда:** проект запускается без ошибок; из консоли `Game.add_item(&"fuse")` → `Game.has_item(&"fuse") == true`.

## C2 — заглушки для соседа (0:30–1:00) ⚠️ до 1:00
**Файлы:** `player/player.tscn`, `items/*.tscn`.
1. `player.tscn`: `CharacterBody3D` (слой 2, маска 1+4+5) + `CollisionShape3D` (капсула 0.4×1.8) + `Camera3D` на высоте 1.6. Все методы контракта — заглушки (`play_death` печатает и вызывает `Game.player_died.emit()`).
2. Сцены предметов с правильной группой, слоем 4 и кубом-заглушкой: `pickup.tscn` (`@export var item_id: StringName`), `fuse_box.tscn`, `intercom.tscn`, `door.tscn` (+ `@export var is_exit := false`), `hide_closet.tscn` (группа `hide_spot`).
3. Корни сцен потом **не переименовывать и не менять тип** — друг их уже расставил.

**Готово, когда:** закоммичено и запушено; друг может перетащить любую сцену в уровень.

## P1 — FPS-контроллер (1:00–2:00)
**Файлы:** `player/player.gd`, `player/stamina.gd` (чистый класс), `player/test_player.tscn`.
- Ходьба, бег (с выносливостью), присед (высота капсулы 1.8 → 1.1, плавно, нельзя встать под потолком), гравитация, мышь (захват курсора, `Esc` отпускает).
- Ничего не делать при `Game.input_locked` или `not is_alive`.
- `test_player.tscn`: пол, пандус-лестница на 2 этажа, коробки.

**Готово, когда:** в тестовой сцене можно забежать на 2-й этаж по пандусу; выносливость кончается за 6 с.

## P2 — шум шагов
**Файлы:** `player/player.gd`.
- Каждые 0.5 м пройденного пути — `Noise.emit(position, radius)`: 3 ходьба / 10 бег / 0 присед.
- Сигнал `footstep(surface: StringName)` для звука (звук делает друг в A1).

**Готово, когда:** при беге в выводе видно `Noise` с радиусом 10.

## P3 — фонарик и батарейка
**Файлы:** `player/flashlight.gd`, `player/battery.gd` (чистый класс).
- `SpotLight3D` на камере: дальность ~12 м, угол ~25°, тени включены.
- `flashlight_on` true только когда свет реально горит (заряд > 0).
- < 20 % — случайное мигание; 0 — гаснет. `Game.item_picked(&"battery")` → +60 с.

**Готово, когда:** через 120 с свет гаснет; батарейка его оживляет.

## P4 — взаимодействие
**Файлы:** `player/interactor.gd`.
- `RayCast3D` из камеры, 2 м, маска слоя 4. Если найден узел группы `interactable` и `get_prompt() != &""` → сигнал `prompt_changed(key)` для HUD.
- `E` → `interact(player)`.

**Готово, когда:** наводишься на заглушку предмета — в выводе ключ подсказки; `E` вызывает метод.

## P5 — скример
**Файлы:** `player/player.gd`, `player/death.gd`, `art/sounds/scream.wav`.
- `play_death(monster)`: `is_alive = false`, `input_locked = true`, камера за 0.15 с поворачивается к `monster.get_face_anchor()`, лёгкая тряска, звук 1.5 с, затемнение 1 с, `Game.deaths += 1`, `Game.player_died.emit()`.
- Скример должен работать и с заглушкой монстра (если `get_face_anchor` нет — смотреть на `global_position + Vector3.UP * 1.8`).

**Готово, когда:** в тестовой сцене вызов `play_death` с кубом даёт полный скример.

## I1 — подбираемые предметы
**Файлы:** `items/pickup.gd`. Подсказка `prompt_take_<id>`; `interact` → `Game.add_item(item_id)`, `queue_free()`.
**Готово, когда:** все 4 ID подбираются, `item_picked` вызывается.

## I2 — щиток
**Файлы:** `items/fuse_box.gd`.
- Без ключа: подсказка «Заперто». С ключом: открыть (дверца). С предохранителем: вставить → `Game.power_on = true`, `power_changed(true)`.
- Лампу 1-го этажа включает друг по сигналу `power_changed` (F2).

**Готово, когда:** полный порядок действий даёт `power_on == true`; в обход не работает.

## I3 — домофон и клавиатура
**Файлы:** `items/intercom.gd`, `ui/keypad.tscn`.
- Без света: подсказка «Не работает». Со светом: открывает `keypad`, `Game.input_locked = true`, курсор виден.
- 3 цифры + «Ввод» + «Отмена». Верно → `Game.player_escaped.emit()`. Неверно → короткий писк, сброс.

**Готово, когда:** с правильным кодом победа, с неправильным — нет, `Esc` закрывает.

## I4 — двери квартир и шкафы
**Файлы:** `items/door.gd`, `items/hide_closet.gd`.
- Дверь: поворот на 90° за 0.4 с, `Noise.emit(10)` при открытии и закрытии. Монстр проходит через открытую дверь.
- Шкаф: `interact` → `player.hide_in(self)` (камера в точку внутри шкафа, щель для обзора), повторное `E` → выйти.

**Готово, когда:** в шкафу `is_hidden == true`; дверь шумит.

## I5 — бутылка
**Файлы:** `items/bottle_thrown.tscn`. ЛКМ с бутылкой в инвентаре → `RigidBody3D` вперёд, 8 м/с; при первом ударе — `Noise.emit(14)`, звук, исчезает.
**Готово, когда:** монстр идёт на звук (проверить вместе с M2).

## U1 — HUD
**Файлы:** `ui/hud.tscn`. Цель (по `objective_changed`), полоска батарейки, полоска выносливости (только когда не полная), подсказка, точка прицела. Шрифт пиксельный, крупный: HUD в полном разрешении (§7).
**Готово, когда:** всё обновляется по сигналам, ничего не опрашивается в `_process` без нужды.

## U2 — экраны смерти, победы, пауза
**Файлы:** `ui/death_screen.tscn`, `ui/win_screen.tscn`, `ui/pause.tscn`.
Смерть → «Ты умер» 3 с → `Game.go_to_menu()`. Победа → 4 с → меню. Пауза: `Esc`, `get_tree().paused`, «Продолжить / В меню».

## U3 — главное меню и настройки
**Файлы:** `ui/main_menu.tscn`, `ui/settings.tscn`, `core/settings.gd`.
- Фон — инстанс `world/menu_backdrop.tscn` от друга (W6); пока его нет — чёрный фон.
- Монстр в фоне на `MenuSpot{min(Game.deaths, 3)}`, `ai_enabled = false`.
- Настройки: мышь, громкость (шина `Master`), язык. `ConfigFile` → `user://settings.cfg`.

**Готово, когда:** после 2 смертей Жилец стоит на `MenuSpot2`; язык меняется без перезапуска.

## X2 / X3 — сборка и английский
- X2: пресет экспорта Windows, `export/Podyezd.exe`, архив в GitHub Release (когда люди скажут).
- X3: все ключи `data/strings.json` переведены на `en`.
