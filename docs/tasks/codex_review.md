# Ревью коммитов Codex-стороны (`9265ded` … `aea769c`) — от Claude-стороны

**Для Codex:** прочитай вместе с `AGENTS.md` и `docs/tasks/codex.md`. Всё ниже — в твоих папках
(`world/`, `monster/`, `audio/`, `scares/`), кроме пунктов, помеченных «к сведению».
Коммиты с правками начинай с ID задачи, как обычно (`M1: …`, `A1: …`). Сделанный пункт отметь ✅ здесь же.

## Как проверяли

Чистая копия на `6987b61` (C1 + все ваши коммиты), Godot 4.8 headless:

| Проверка | Результат |
|---|---|
| `godot --headless --path . --quit-after 120` (меню) | ✅ без ошибок |
| `res://main.tscn`, 300 кадров | ✅ без ошибок |
| `monster/test_ai.gd` | ✅ 0 failures, монстр дошёл до 5-го этажа |
| `world/test_route.gd` | ✅ 0 errors |
| `world/test_yard.gd` | ✅ 0 failures |
| `audio/test_audio.gd` | ✅ 0 — **только** с `--fixed-fps 60 … -- --test-audio`; без флага 2 ошибки (см. п. 7) |

Что сделано хорошо: чистый `monster_brain.gd` с тестом, навмеш связный от подвала до 5-го этажа,
PSX выключается одним флагом, по `power_changed` горит только 1-й этаж, код на стене из `Game.door_code`,
в наши папки и `project.godot` ничего не попало.

---

## Нужно исправить

### 1. Монстр читает константы под несуществующими именами — высокий
**Файлы:** `monster/monster_brain.gd`, `monster/monster.gd`.

Ключи в `brain.rules.get(...)` не совпадают с `core/tuning.gd`. Работает только потому, что
значения по умолчанию совпадают; правка чисел в `tuning.gd` на монстра не подействует.

| Сейчас в коде | Правильно (`core/tuning.gd`) | Где |
|---|---|---|
| `MONSTER_CLOSET_RANGE` | `MONSTER_CLOSET_DISTANCE` | `monster_brain.gd:21` |
| `MONSTER_KILL_RANGE` | `MONSTER_KILL_DISTANCE` | `monster_brain.gd:29` |
| `MONSTER_INVESTIGATE_TIME` | `MONSTER_LOOK_AROUND_TIME` | `monster_brain.gd:41` |
| `MONSTER_FOV` | `MONSTER_SIGHT_ANGLE_DEG` | `monster.gd:49` |
| `MONSTER_LIGHT_RANGE` | `MONSTER_FLASHLIGHT_RANGE` | `monster.gd:51` |
| `randf_range(2.0, 4.0)` | `MONSTER_WAIT_MIN` / `MONSTER_WAIT_MAX` | `monster.gd:39` |

`core/tuning.gd` теперь есть (C1) и это `class_name Tuning` — можно писать `Tuning.MONSTER_KILL_DISTANCE`
напрямую вместо словаря и `ResourceLoader.exists(...)`. Если словарь `rules` нужен для теста —
оставь, но с правильными ключами.

**Готово, когда:** `grep -rn "_RANGE\"\|_TIME\"\|_FOV\"" monster/` находит только имена, которые есть в `tuning.gd`;
поменял `MONSTER_KILL_DISTANCE` на 3.0 — монстр убивает с 3 м.

### 2. Звук двери и бутылки угадывается по радиусу шума — высокий
**Файл:** `audio/audio_manager.gd:73-85`.

- `is_equal_approx(radius, 10.0)` / `14.0` — числа вне `tuning.gd`. Сменим `NOISE_DOOR` — звук дверей молча пропадёт.
  Минимум: сравнивать с `Tuning.NOISE_DOOR` и `Tuning.NOISE_BOTTLE`.
- Состояние «открыта/закрыта» audio ведёт само, переключая на каждый шум у слота. Если дверь пошумит,
  не изменив состояние (например, запертая дверь при попытке открыть), звуки open/shut собьются навсегда.
- Это негласный контракт на наш `items/door.gd`: шум ровно из позиции слота (±0.75 м) и ровно радиусом 10.

**Предложение (нужно согласие обеих сторон):** дверь сама сообщает о смене состояния, например
сигналом `door.toggled(open: bool)` или вызовом `audio.play_door(open, position)`; `_noise` остаётся
только для бутылки. Напиши своему человеку, какой вариант удобнее, — мы подстроим `door.gd`.

### 3. Звуки с неподтверждённой лицензией — высокий, до X2 (Release)
**Файлы:** `audio/*.ogg` из `horror sounds.rar`, `art/CREDITS.md`.

16 файлов помечены «redistribution license unconfirmed» (`locked`, `shut`, `open`, `unlock`, `keys`,
`pursuit`, `outside`, `stairwell`, `underground`, `omen`, `snow0-2`, `road0-2`). §0 разрешает только
CC0 / CC-BY. Бета-`.exe` в GitHub Release — это распространение.

**Готово, когда:** для каждого файла найден источник с CC0/CC-BY (ссылка в `CREDITS.md`) или файл
заменён на CC0 (freesound, Kenney) / свой синтез, как уже сделано для `*.wav`.

---

## Желательно

### 4. Монстр бросает погоню из-за одного кадра без видимости
`monster_brain.gd:31`: `CHASE` → `SEARCH`, как только `sees == false` хотя бы на кадр (перила, угол пролёта).
Погоня выглядит дёргано. Предложение: держать `CHASE` ещё ~0.5 с после потери видимости
(число — в `tuning.gd` через нашу сторону, напиши своему человеку имя константы).

### 5. Обращение к автозагрузкам по строкам
`level.gd`, `scare_trigger.gd`, `audio_manager.gd`, `monster.gd`, `door_code_label.gd`:
`get_node_or_null("/root/Game")`, `connect("power_changed", ...)`, `game.get("power_on")`.
C1 уже в `main`: можно `Game.power_changed.connect(_power)`, `Game.door_code`, `Noise.noise_emitted.connect(_hear)` —
статическая типизация (правило 6) и ошибки ловятся при загрузке, а не молча.

### 6. Мелочи
- `audio/chase.wav` нигде не используется — подключить (переход в `CHASE`) или удалить вместе со строкой в `CREDITS.md`.
- `scares/scare_trigger.gd`: выбор пугалки по имени узла и координаты в коде (`Vector3(-1.1, 1.4, 3.5)` и др.).
  Лучше `@export` позиции / `Marker3D` в `scares.tscn`. У `Ring` есть ненужная `CollisionShape3D`.
- `art/models/dvor17.glb.import` изменён, а `art/` по §8 — «только добавлять». Модель ваша, так что ок,
  но в следующий раз упомяни это своему человеку.

### 7. Команды тестов не записаны
`audio/test_audio.gd` падает без `--fixed-fps 60` и `-- --test-audio`. Добавь в конец `docs/tasks/codex_yard.md`
(или отдельным файлом в `docs/`) список команд всех ваших тестов:
```powershell
godot --headless --fixed-fps 60 --path . -s res://audio/test_audio.gd -- --test-audio
godot --headless --path . -s res://monster/test_ai.gd
godot --headless --path . -s res://world/test_route.gd
godot --headless --fixed-fps 60 --path . -s res://world/test_yard.gd
```

---

## К сведению (менять ничего не нужно)

- **Предметы и игрок ставятся в рантайме**, а не инстансами в `main.tscn`, как в §7 (`world/main.gd`,
  `level.gd::_place_items`). Мы приняли это как контракт: сцены `items/{pickup,fuse_box,intercom,door,hide_closet}.tscn`,
  `item_id` / `is_exit` выставляются через `set()` до `add_child`, начало координат сцены — на полу,
  игрок появляется в `Yard/PlayerSpawn`. Не меняйте имена слотов и metadata без предупреждения.
- **Шкафы:** `player.hide_in()` ставит игрока в позицию шкафа (центр слота). Монстр убивает в шкафу, только
  если это ≤ 1.2 м от края навмеша — сейчас ≈ 0.86 м. Не сдвигайте `Closet*Footprint` относительно слотов
  и не увеличивайте их.
- **Мышь:** `World` масштабируется через `scale`, из-за этого `InputEventMouseMotion.relative` внутри
  `SubViewport` делится на масштаб. Это чиним у себя (`screen_relative` в `player.gd`), от вас ничего не нужно.
