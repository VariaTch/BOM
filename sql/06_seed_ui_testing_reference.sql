-- =============================================================================
-- Тестовая база для работы с веб-интерфейсом: только справочники
-- =============================================================================
-- Требует: 01_schema_bom.sql, 02_functions_bom_core.sql
-- Не требует: 03 (маршрут), 04/05 (демо mispris)
--
-- После выполнения:
--   • В интерфейсе доступны единицы и классы в формах «Добавить / Изменить изделие».
--   • Изделия создавайте через UI (роль администратора BOM).
--   • Позиции спецификации в UI пока не редактируются — см. 07 или вызовы add_spec_position.
--
-- Идентификаторы классов (фиксированный порядок add_class ниже):
--   class_id = 1  — корень «Номенклатура»
--   class_id = 2  — «Сборки и узлы»
--   class_id = 3  — «Покупные комплектующие»
--   class_id = 4  — «Материалы и прокат»
-- =============================================================================

-- Очистка технологических таблиц (включая маршрут, чтобы не осталось «висячих» ссылок)
TRUNCATE TABLE
    public."INPUT_RES_POS",
    public."PRODUCT_OPERATION",
    public."PRODUCT_SPEC",
    public."PRODUCT",
    public."GRC",
    public."SHD",
    public."ENUM_VAL",
    public."ENUM",
    public."PRODUCT_CLASS",
    public."UNIT_MEAS"
RESTART IDENTITY CASCADE;

-- Единицы измерения (um_id: 1, 2, 3)
SELECT add_unit('шт', 'Штуки');
SELECT add_unit('кг', 'Килограммы');
SELECT add_unit('м', 'Метры');

-- Классификатор
SELECT add_class('НОМ', 'Номенклатура', NULL);
SELECT add_class('СБОР', 'Сборки и узлы', 1);
SELECT add_class('ПОКУП', 'Покупные комплектующие', 1);
SELECT add_class('МАТ', 'Материалы и прокат', 1);

-- Контроль
SELECT 'UNIT_MEAS' AS tbl, count(*) AS n FROM public."UNIT_MEAS"
UNION ALL
SELECT 'PRODUCT_CLASS', count(*) FROM public."PRODUCT_CLASS";

SELECT * FROM list_units();
SELECT * FROM list_classes();
