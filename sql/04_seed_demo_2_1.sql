-- Демо-данные: единицы измерения, классы, изделия, спецификация (сценарий 2.1)
-- Требует: 01_schema_bom.sql, 02_functions_bom_core.sql
-- Копия исправленного mispris_2_1_тестирование.sql (class_id для Планка/Сектор)

-- ============================================
-- 0. Очистка таблиц для повторяемости тестов
-- ============================================
TRUNCATE TABLE
  public."PRODUCT_SPEC",
  public."PRODUCT",
  public."PRODUCT_CLASS",
  public."UNIT_MEAS"
RESTART IDENTITY CASCADE;

-- ============================================
-- 1. Добавление единиц измерения
-- ============================================
SELECT add_unit('шт','Штуки');
SELECT add_unit('кг','Килограммы');
SELECT add_unit('м2','Квадратные метры');

SELECT * FROM list_units();

-- ============================================
-- 2. Добавление классов изделий
-- ============================================
SELECT add_class('Изделия','Изделия', NULL);
SELECT * FROM list_classes();

SELECT add_class('СилЭктрОбр','Силовое электрооборудование', 1);
SELECT add_class('Фильтры','Фильтры', 1);
SELECT add_class('ДымТрубы','Дымовые трубы', 1);
SELECT add_class('СостЭл','Составные элементы', 1);
SELECT add_class('Детали','Детали', 1);
SELECT add_class('СтандИзд','Стандартные изделия', 1);

SELECT add_class('СамонесКолонна','Колонная самонесущая', 4);
SELECT add_class('Секции','Секции', 4);
SELECT add_class('УзелМолниеЗащ','Узел молниезащиты', 4);
SELECT add_class('Оголовок','Оголовок', 4);
SELECT add_class('КорзинаАнк','Корзина анкерная', 4);
SELECT add_class('Лестница','Лестница', 4);

SELECT add_class('Планка','Планка', 6);
SELECT add_class('Сектор','Сектор', 6);
SELECT add_class('Болт','Болт М20', 6);

SELECT * FROM list_classes();

-- ============================================
-- 3. Добавление изделий
-- ============================================
SELECT * FROM public."UNIT_MEAS";
SELECT * FROM public."PRODUCT_CLASS";

SELECT add_product('МагистрФильтры','Магистральные фильтры','Тип1','Параметры',1,3);
SELECT add_product('ЛокФильтры','Локальные фильтры','Тип1','Параметры',1,3);
SELECT add_product('ФермДымТрубы','Ферменные дымовые трубы','Тип2','Параметры',1,4);
SELECT add_product('КолонДымТрубы','Колонные дымовые трубы','Тип2','Параметры',1,4);
SELECT add_product('НижСекция','Нижняя секция','Тип3','Параметры',1,9);
SELECT add_product('СрСекция','Средняя секция','Тип3','Параметры',1,9);
SELECT add_product('ВерхСекция','Верхняя секция','Тип3','Параметры',1,9);
SELECT add_product('Планка_1','Планка 70х100','Тип4','Параметры',1,14);
SELECT add_product('Сектор_1','Сектор, S=2,5 м^2','Тип4','Параметры',1,15);
SELECT add_product('Сектор_2','Сектор, S=2,7 м^2','Тип4','Параметры',1,15);

SELECT * FROM public."PRODUCT";

-- =======================================================
-- 4. Позиции спецификации
-- =======================================================
SELECT add_spec_position(6,7,5);
SELECT add_spec_position(7,8,2);
SELECT add_spec_position(8,9,3);
SELECT add_spec_position(8,10,4);

SELECT * FROM public."PRODUCT_SPEC";

SELECT * FROM show_spec(6);
SELECT * FROM show_tree(4);
SELECT * FROM calc_norms(6, 5);

SELECT add_spec_position(7,6,2);

UPDATE public."PRODUCT_SPEC" SET valid_from = '2025-10-20' WHERE product_id = 8 AND component_id = 9;
SELECT update_spec_position(8,9,6);

SELECT * FROM public."PRODUCT_SPEC" ORDER BY product_id, component_id, valid_from;
SELECT * FROM show_spec_on_date(8, '2025-10-21');
SELECT * FROM show_spec_on_date(8, '2025-10-26');
