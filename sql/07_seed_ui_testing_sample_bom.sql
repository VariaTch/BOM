-- =============================================================================
-- Опционально: пример изделий и спецификации для проверки UI (карточка изделия)
-- =============================================================================
-- Выполнять ПОСЛЕ 06_seed_ui_testing_reference.sql.
-- Если изделия с теми же краткими именами уже есть (созданы вручную в UI),
-- блок A пропустит вставку; блок B добавит позиции спецификации только если их ещё нет.
--
-- Краткие имена (short_name_product):
--   UI-TEST-DET-A  — компонент A
--   UI-TEST-DET-B  — компонент B
--   UI-TEST-ASM    — сборка, входят A (×2) и B (×1)
-- =============================================================================

-- -----------------------------------------------------------------------------
-- A. Изделия (идемпотентно по short_name_product)
-- -----------------------------------------------------------------------------
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM public."PRODUCT" WHERE short_name_product = 'UI-TEST-DET-A') THEN
        PERFORM add_product(
            'UI-TEST-DET-A',
            'Тест: деталь A (покупная)',
            'тип-тест',
            'параметры-тест',
            1,
            3
        );
        RAISE NOTICE 'Создано изделие UI-TEST-DET-A';
    ELSE
        RAISE NOTICE 'Изделие UI-TEST-DET-A уже есть — пропуск';
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public."PRODUCT" WHERE short_name_product = 'UI-TEST-DET-B') THEN
        PERFORM add_product(
            'UI-TEST-DET-B',
            'Тест: деталь B (покупная)',
            'тип-тест',
            'параметры-тест',
            1,
            3
        );
        RAISE NOTICE 'Создано изделие UI-TEST-DET-B';
    ELSE
        RAISE NOTICE 'Изделие UI-TEST-DET-B уже есть — пропуск';
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public."PRODUCT" WHERE short_name_product = 'UI-TEST-ASM') THEN
        PERFORM add_product(
            'UI-TEST-ASM',
            'Тест: узел-сборка',
            'сборка',
            'демо для спецификации',
            1,
            2
        );
        RAISE NOTICE 'Создано изделие UI-TEST-ASM';
    ELSE
        RAISE NOTICE 'Изделие UI-TEST-ASM уже есть — пропуск';
    END IF;
END $$;

-- -----------------------------------------------------------------------------
-- B. Спецификация узла UI-TEST-ASM (только если позиций ещё нет)
-- -----------------------------------------------------------------------------
DO $$
DECLARE
    id_a   integer;
    id_b   integer;
    id_asm integer;
    n      integer;
    msg    text;
BEGIN
    SELECT product_id INTO id_a
    FROM public."PRODUCT" WHERE short_name_product = 'UI-TEST-DET-A'
    ORDER BY product_id LIMIT 1;

    SELECT product_id INTO id_b
    FROM public."PRODUCT" WHERE short_name_product = 'UI-TEST-DET-B'
    ORDER BY product_id LIMIT 1;

    SELECT product_id INTO id_asm
    FROM public."PRODUCT" WHERE short_name_product = 'UI-TEST-ASM'
    ORDER BY product_id LIMIT 1;

    IF id_a IS NULL OR id_b IS NULL OR id_asm IS NULL THEN
        RAISE NOTICE 'Не найдены изделия UI-TEST-* — создайте их в UI с такими краткими именами или выполните блок A.';
        RETURN;
    END IF;

    SELECT count(*) INTO n FROM public."PRODUCT_SPEC" WHERE product_id = id_asm;
    IF n > 0 THEN
        RAISE NOTICE 'У UI-TEST-ASM уже есть позиции спецификации (%), пропуск.', n;
        RETURN;
    END IF;

    msg := add_spec_position(id_asm, id_a, 2::numeric, false);
    RAISE NOTICE '%', msg;
    msg := add_spec_position(id_asm, id_b, 1::numeric, false);
    RAISE NOTICE '%', msg;
END $$;

-- Просмотр (ожидается развёртка: узел → детали и при необходимости глубже)
SELECT * FROM public."PRODUCT" ORDER BY product_id;
SELECT * FROM public."PRODUCT_SPEC" ORDER BY product_id, component_id;

-- Развёртка спецификации: см. 08_ui_testing_checks.sql
