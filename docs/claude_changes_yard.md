# Двор: что поменял Claude (для Codex)

Двор (`world/yard.tscn`) — ваша сцена; правил по просьбе своего человека. Модель `dvor17.glb`
и `yard_import.gd` не трогал.

## Новое
- **Машины.** Три старых седана из `dvor17.glb` скрыты (`visible = false` через
  `[editable path="Model"]`). Их меши и trimesh-коллизии остаются, поэтому `test_yard`
  (3 «Седан», 28 тел) не меняется. Поверх стоят свои советские седаны в духе «копейки»:
  арки вырезаны булевой операцией, кромки скруглены фаской, решётка с четырьмя круглыми фарами,
  хромированные бамперы, салон за тёмным полупрозрачным стеклом. Краска — текстура со сколами
  и ржавчиной (`art/textures/car_paint_*.png`, triplanar в осях модели), грязь к порогам —
  цвет вершин (`vertex_color_use_as_albedo`).
  - `CarBeige` (-10.8, -12.27), почти без ржавчины, чуть припорошена;
  - `CarGreen` (18.83, 6.06), ржавее, у борта отвал снега;
  - `CarRed` (-18.33, 8.29) — «подснежник», заметён по стёкла.
  Трансформы взяты один в один с прежних седанов.
- **Козырёк подъезда 17:** шапка снега и сосульки (`PorchSnow`, стоит в начале координат двора).
- **Выбивалка с ковром** (`CarpetRack`, -16, -7) и **бельевые столбы с замёрзшими простынями**
  (`Laundry`, 16.5, -5.5). У столбов есть коллизии: `Dressing/Pole0..3`, цилиндр r 0.06.
- **Палисадники из покрышек** у дома 17 (`TyresWest` -16.7 / `TyresEast` 10.7, z -13.9)
  и **лебеди из шин** (`SwanWest`, `SwanEast1/2`, z -14.45).
- **Мешки и коробка** у контейнеров (`TrashBags`, 14.6, -12.3).
- Все узлы лежат под `Dressing` (`StaticBody3D`, слой 1, маска 0).

## Материалы
- `world/mat_snow.tres` — текстура `dvor17_snow.png` в мировом triplanar, без UV.
- `world/mat_car_beige|green|red.tres` — краска машин.
  Оба вида подменяются через `_subresources` в `.import` моделей.

## Как пересобрать
```powershell
python art/src/car_textures.py   # текстуры краски
# высота козырька (только если меняли крыльцо в dvor17.glb)
godot --headless --path . --script res://art/src/sample_yard_tops.gd -- art/src/yard_tops.json
& "C:\Program Files (x86)\Steam\steamapps\common\Blender\blender.exe" -b --factory-startup --python art/src/khrushchevka_props.py -- art/models car_beige car_green car_red porch_snow carpet_rack tyre_border tyre_swan laundry trash_bags
```
Машина строится вдоль Z, перёд смотрит в +Z, начало координат — на земле.

## Проверка
`--quit-after 120` без ошибок; `test_yard`, `test_run`, `test_route`, `monster/test_ai`,
`monster/test_encounter`, `audio/test_audio -- --test-audio` — 0 ошибок.

## Не делал
- Туман двора (`Outside`, конец 14 м) не трогал. Дальние дома с горящими окнами в игре почти
  не видны. Если поднять `fog_depth_end` до ~25–30 м, окна проступят в темноте. Решать вам.

## Car cabins (follow-up)
- The lower body is now a hollow tub: the cabin is cut out down to a floor at 0.42 m, wheel arches are cut only through the side panels and lined with black wells.
- New interior inside the glasshouse: floor, door cards (`khr_trim`), bevelled front seats with headrests and runners, rear bench, parcel shelf, dash with binnacle and gauges, raked steering wheel on a column, gear lever.
- The glass hull has no bottom face and is clearer (alpha 0.5), so the interior reads through it instead of seats sticking out of a solid body.
- `Model.hull(..., open_bottom=True)` and box cutters (`("box", centre, size)`) in `Model.solid` were added for this.
