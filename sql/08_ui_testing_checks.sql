-- =============================================================================
-- Проверки после 06 / 07 (ручный смоук-тест)
-- =============================================================================

-- Справочники
SELECT * FROM list_units();
SELECT * FROM list_classes();

-- Изделия
SELECT product_id, short_name_product, name_product, unit_id, class_id, base_product_id
FROM public."PRODUCT"
ORDER BY product_id;

-- Спецификация (сырые строки)
SELECT spec_id, product_id, component_id, quantity, valid_from, valid_to, is_base, flag
FROM public."PRODUCT_SPEC"
ORDER BY product_id, component_id, valid_from;

-- Развёртка для тестового узла UI-TEST-ASM (пустой результат, если изделия нет)
SELECT s.*
FROM public."PRODUCT" p
CROSS JOIN LATERAL show_spec(p.product_id) AS s
WHERE p.short_name_product = 'UI-TEST-ASM';

-- Сводные нормы на партию 10 шт. узла UI-TEST-ASM
SELECT n.*
FROM public."PRODUCT" p
CROSS JOIN LATERAL calc_norms(p.product_id, 10::numeric) AS n
WHERE p.short_name_product = 'UI-TEST-ASM';

-- Маршрут: раскомментируйте, если в БД выполнены 03 и есть операции для этого изделия
-- SELECT r.*
-- FROM public."PRODUCT" p
-- CROSS JOIN LATERAL product_tech_route(p.product_id) AS r
-- WHERE p.short_name_product = 'UI-TEST-ASM';
