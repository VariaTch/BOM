-- Демо маршрутной технологии (сценарий 2.2)
-- Требует: 01–03, и данные из 04_seed_demo_2_1.sql (изделие product_id = 6 «СрСекция»)

-- =======================================================
-- 0. Очистка таблиц маршрута (изделия и спецификация не трогаем)
-- =======================================================

TRUNCATE TABLE
  public."INPUT_RES_POS",
  public."PRODUCT_OPERATION",
  public."GRC",
  public."SHD",
  public."ENUM_VAL",
  public."ENUM"
RESTART IDENTITY CASCADE;

-- =======================================================
-- 1. Перечисления
-- =======================================================
SELECT add_enum('Квалификация');
SELECT add_enum('Профессия');
SELECT add_enum_val('III разряд', 1);
SELECT add_enum_val('IV разряд', 1);
SELECT add_enum_val('V разряд', 1);
SELECT add_enum_val('Токарь', 2);
SELECT add_enum_val('Сварщик', 2);
SELECT add_enum_val('Слесарь', 2);

SELECT * FROM public."ENUM_VAL";
SELECT * FROM public."ENUM";

-- =======================================================
-- 2. СХД
-- =======================================================
SELECT add_shd('Цех № 1', 'Цех № 1 – обработка деталей', NULL, 1);
SELECT add_shd('Цех № 2', 'Цех № 2 – сборочный участок', NULL, 1);
SELECT * FROM public."SHD";

-- =======================================================
-- 3. ГРЦ (class_id 6 = «Детали», 4 = «ДымТрубы» при порядке из 04)
-- =======================================================
SELECT add_grc('ТокГр','Токарная группа', 6, 1);
SELECT add_grc('СварПост','Сварочный пост', 6, 1);
SELECT add_grc('СборУч','Сборочный участок', 4, 1);

SELECT * FROM public."GRC";

-- =======================================================
-- 4. Операции для изделия 6 (СрСекция)
-- =======================================================
SELECT add_product_operation(6, 1, 6, 6, 1, 1, 0.5, 1.2);
SELECT add_product_operation(6, 2, 6, 6, 2, 2, 0.4, 0.8);
SELECT add_product_operation(6, 3, 6, 6, 3, 3, 0.3, 0.5);

SELECT * FROM public."PRODUCT_OPERATION";

-- =======================================================
-- 5. Связи операций (INPUT_RES_POS)
-- =======================================================
SELECT add_input_res(3, 2, 1, 1);
SELECT add_input_res(2, 1, 2, 1);

SELECT * FROM public."INPUT_RES_POS";

SELECT * FROM product_tech_route(6);
SELECT * FROM count_norms(6, 10);
SELECT * FROM count_cost(6, 10);
SELECT root_to(6);
