# Структура БД BOM (кратко)

Источник схемы: `sql/01_schema_bom.sql`. Функции: `sql/02_functions_bom_core.sql`, `sql/03_functions_bom_route.sql`.

## Таблицы (технология)

| Таблица | Назначение |
|--------|------------|
| **UNIT_MEAS** | Единицы измерения (`um_id`, краткое и полное имя). |
| **PRODUCT_CLASS** | Классификатор изделий, дерево по `parent_id`. |
| **PRODUCT** | Изделие: наименование, тип, параметры, ссылка на единицу и класс, служебные `flag`/`u`, опционально **base_product_id** (базовое изделие для модификации). |
| **PRODUCT_SPEC** | Позиции спецификации: изделие → компонент, количество, `flag`, период **valid_from/valid_to**, **is_base**. |
| **SHD** | Субъекты хозяйственной деятельности, иерархия `parent_shd`, привязка к классу. |
| **GRC** | Групповые рабочие центры: класс + СХД. |
| **ENUM** / **ENUM_VAL** | Справочники перечислений и их значения (например, квалификация). |
| **PRODUCT_OPERATION** | Строка техмаршрута по изделию: номер, класс операции, класс профессии, квалификация, ГРЦ, времена **t_pz** / **t_st**. |
| **INPUT_RES_POS** | Связь «выход операции → вход операции»: расход **q** на **for_q** выхода (составной PK). |

Отдельно в приложении Django: **`bom_user_profile`** — пользователи/роли, к технологии не относится.

## Процедуры / функции (PostgreSQL)

### `sql/02_functions_bom_core.sql` — справочники, изделия, спецификация

- **Единицы:** `add_unit`, `get_unit`, `list_units`, `update_unit`, `delete_unit`.
- **Классы:** `add_class`, `get_class`, `list_classes`, `update_class`, `change_parent_class`, `delete_class`.
- **Изделия:** `add_product`, `get_product`, `list_products`, `update_product`, `change_product_class`, `delete_product`.
- **Спецификация:** `check_cycle`, `add_spec_position`, `update_spec_position`, `get_spec_positions`, `replace_component`, `show_spec`, `calc_norms`, `show_tree`, `update_levels`, `show_spec_on_date`.
- **Модификации:** `create_modification`, `update_base_part`, `show_full_spec`.

### `sql/03_functions_bom_route.sql` — маршрут, СХД/ГРЦ, перечисления, нормы/стоимость

- **СХД/ГРЦ:** `add_shd`, `add_grc`.
- **Перечисления:** `add_enum`, `add_enum_val`.
- **Маршрут:** `add_product_operation`, `add_input_res`, `root_to`, `product_tech_route`.
- **Расчёты:** `count_norms`, `count_cost`.

## Смысл разделения

- **Ядро** — номенклатура и многоуровневая спецификация с контролем циклов и датами.
- **Маршрут** — операции по изделию, связи ресурсов между операциями, обход/представление маршрута и вспомогательные расчёты.

См. также [DATABASE.md](DATABASE.md) — порядок развёртывания и правки относительно исходных скриптов mispris; [BOM_TECHNOLOGY.md](BOM_TECHNOLOGY.md) — как работает технология BOM в целом.
