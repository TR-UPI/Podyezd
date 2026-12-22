# Правки Claude-стороны в файлах Codex-стороны: пропажа и застревание Жильца (`world/level.gd`, `monster/monster.gd`, 2026-12-17)

Справка для Codex. По жалобе M («локально Жилец на моём ПК появляется один раз на последнем этаже, а после пропадает, а у друга работает») найдены **главная причина в релизном `.exe`** и **три причины зависания навигации**.

Контракты §6, `monster/monster_brain.gd`, `core/tuning.gd`, навмеш и сцены уровня **не менялись**.

## 1. Главная причина (почему в `.exe` был только силуэт на 5-м этаже)

Единственный во всём проекте `.tscn`-коннект сигнала находится в `world/level.tscn:741`:
```text
[connection signal="entered" from="Yard/Entrance" to="." method="_on_entered"]
```
Узел `Yard/Entrance` лежит внутри инстансированной сцены `world/yard.tscn` (без `editable path="Yard"`).
- В редакторе Godot (`F5` у друга) и в тестах с `--path .` текстовый `.tscn` подключает этот сигнал корректно.
- При экспорте в `export/Podyezd.exe` (`--export-release`) бинарный упаковщик Godot 4.8 **тихо терял этот `[connection]`** (`Level direct conns=[]` при проверке через `--main-pack export/Podyezd.exe`, тогда как коннекты из кода в `night.gd:22` и `fx/exposure.gd:29` сохранялись).
- Из-за этого в собранном `.exe` при входе в подъезд `Level._on_entered()` никогда не вызывался: настоящий `Monster` весь забег оставался с `visible = false` и `ai_enabled = false`, а единственным «Жильцом», который появлялся в игре, был одноразовый дубликат пугалки `Scares/Shadow` на 5-м этаже (`scares/scare_trigger.gd`), исчезавший под фонариком.

**Исправление (`world/level.gd`):** в начале `_ready()` добавлено явное подключение (как в `night.gd` и `exposure.gd`):
```gdscript
if not $Yard/Entrance.is_connected(&"entered", _on_entered):
	$Yard/Entrance.connect(&"entered", _on_entered)
```

## 2. Зависания навигации и коллизии (`monster/monster.gd`)

1. **Вечное зависание без `arrived` (`monster/monster.gd:80`, `monster/monster_brain.gd:75`):** `SEARCH`, `INVESTIGATE` и `PATROL` запускали таймер ожидания только при `agent.is_navigation_finished() == true`. Если цель оказывалась у стены, щитка или створки и капсула останавливалась дальше `target_desired_distance = 0.45 м`, Жилец зависал навсегда.
2. **Незапечённые коллайдеры слоя 4:** маска слоя 4 была включена ради дверей, а исключения стояли только для подбираемых предметов (`&"item_id" in item`) — настенные коробки `FuseBox`, `Intercom`, `SlidingPanel` не входили в `stairs_nav.tres` и цепляли капсулу.
3. **Зацепы за открытую/открываемую дверь:** `test_move()` возвращает одно столкновение (часто косяк слоя 1), и при проходе створок Жилец мог упереться в панель.

**Исправление (`monster/monster.gd`):**
- В `_ready()` исключения коллизий добавляются всем `PhysicsBody3D` из `interactable`, кроме дверей и `hide_spot`; двери кэшируются в `doors`.
- Добавлен fallback-словарь для `brain.rules` из `Tuning.MONSTER_*`, если `get_script_constant_map()` пуст.
- В `_perception()` и `_physics_process()` добавлены горизонтальная проверка прибытия и сторож застревания `STUCK_LIMIT = 1.6 с` (вне пауз и погони переводит застрявший `SEARCH`/`INVESTIGATE`/`PATROL` к следующему патрулю).
- В `_try_door()` проверяются кэшированные двери `doors` на том же этаже (`DOOR_REACH = 1.65 м`, `DOOR_OPEN_REACH = 1.15 м`) с немедленным добавлением в `passing_doors`.

## Проверка

- `powershell -ExecutionPolicy Bypass -File .\docs\run_checks.ps1` (все 12 тестов).
- Пересборка `export/Podyezd.exe` и прямой прогон `docs/test_core.gd` (включая проверку `tenant.visible and tenant.ai_enabled` после входа через `Yard/Entrance`) и `monster/test_encounter.gd` через `--main-pack export/Podyezd.exe`.

## Откат

```powershell
git checkout -- world/level.gd monster/monster.gd
```
