-- BOM core functions (из mispris_2_1_создание процедур.sql + правки um_id, update_product, цикл в add_spec_position)

-- 1. Добавление единицы измерения
CREATE OR REPLACE FUNCTION add_unit(short_name text, full_name text)
RETURNS VOID AS $$
BEGIN
  INSERT INTO public."UNIT_MEAS"(short_name_um, name_um) 
  VALUES ($1, $2);
END;
$$ LANGUAGE plpgsql;

-- Чтение ЕИ
CREATE OR REPLACE FUNCTION get_unit(p_id integer)
RETURNS TABLE(id integer, short_name text, full_name text) AS $$
BEGIN
  RETURN QUERY 
  SELECT um_id, short_name_um, name_um 
  FROM public."UNIT_MEAS" 
  WHERE um_id = p_id;
END;
$$ LANGUAGE plpgsql;

-- вывести весь справочник единиц измерения
CREATE OR REPLACE FUNCTION list_units()
RETURNS TABLE(id integer, short_name text, full_name text) AS $$
BEGIN
  RETURN QUERY 
  SELECT um_id, short_name_um, name_um 
  FROM public."UNIT_MEAS";
END;
$$ LANGUAGE plpgsql;

-- Обновление ЕИ
CREATE OR REPLACE FUNCTION update_unit(id integer, short_name text, full_name text)
RETURNS VOID AS $$
BEGIN
  UPDATE public."UNIT_MEAS"
  SET short_name_um = $2, name_um = $3
  WHERE um_id = $1;
END;
$$ LANGUAGE plpgsql;

-- Удаление с проверкой ЕИ
CREATE OR REPLACE FUNCTION delete_unit(id integer)
RETURNS TEXT AS $$
BEGIN
  IF EXISTS (SELECT 1 FROM public."PRODUCT" WHERE unit_id = id) THEN
    RETURN 'Ошибка: есть изделия с этой единицей!';
  END IF;

  DELETE FROM public."UNIT_MEAS" WHERE um_id = id;
  RETURN 'Удалено успешно';
END;
$$ LANGUAGE plpgsql;

-- 2. Добавление класса изделия
CREATE OR REPLACE FUNCTION add_class(class_short_name text, full_name text, parent integer)
RETURNS VOID AS $$
BEGIN
  INSERT INTO public."PRODUCT_CLASS"(short_name, name, parent_id)
  VALUES ($1, $2, $3);
END;
$$ LANGUAGE plpgsql;

-- Чтение КИ
CREATE OR REPLACE FUNCTION get_class(p_id integer)
RETURNS TABLE(id integer, short_name text, full_name text, parent_id integer) AS $$
BEGIN
  RETURN QUERY 
  SELECT class_id, short_name, name, parent_id 
  FROM public."PRODUCT_CLASS" 
  WHERE class_id = p_id;
END;
$$ LANGUAGE plpgsql;


-- вывести весь справочник КИ
CREATE OR REPLACE FUNCTION list_classes()
RETURNS TABLE(id integer, short_name text, full_name text, parent_id integer) AS $$
BEGIN
  RETURN QUERY 
  SELECT pc.class_id, pc.short_name, pc.name, pc.parent_id
  FROM public."PRODUCT_CLASS" pc;
END;
$$ LANGUAGE plpgsql;

-- Обновление КИ
CREATE OR REPLACE FUNCTION update_class(id integer, new_name text, new_short text)
RETURNS VOID AS $$
BEGIN
  UPDATE public."PRODUCT_CLASS" SET name = new_name, short_name = new_short WHERE class_id = id;
END;
$$ LANGUAGE plpgsql;


-- смена родителя КИ
CREATE OR REPLACE FUNCTION change_parent_class(id integer, new_parent integer)
RETURNS TEXT AS $$
BEGIN
  IF id = new_parent THEN
    RETURN 'Ошибка: класс не может быть своим родителем';
  END IF;
  UPDATE public."PRODUCT_CLASS" SET parent_id = new_parent WHERE class_id = id;
  RETURN 'Родитель изменён';
END;
$$ LANGUAGE plpgsql;

-- Удаление КИ с проверкой
CREATE OR REPLACE FUNCTION delete_class(id integer)
RETURNS TEXT AS $$
BEGIN
  IF EXISTS (SELECT 1 FROM public."PRODUCT_CLASS" WHERE parent_id = id) THEN
    RETURN 'Ошибка: есть дочерние классы!';
  ELSIF EXISTS (SELECT 1 FROM public."PRODUCT" WHERE class_id = id) THEN
    RETURN 'Ошибка: есть изделия в этом классе!';
  END IF;

  DELETE FROM public."PRODUCT_CLASS" WHERE class_id = id;
  RETURN 'Удалено успешно';
END;
$$ LANGUAGE plpgsql;

-- 3. Добавление изделия
CREATE OR REPLACE FUNCTION add_product(short_name text, full_name text, type text, parameters text, id_unit integer, id_class integer)
RETURNS VOID AS $$
BEGIN
  INSERT INTO public."PRODUCT"(short_name_product, name_product, type_product, parameters, unit_id, class_id)
  VALUES ($1, $2, $3, $4, $5, $6);
END;
$$ LANGUAGE plpgsql;


-- Чтение ИЗД
CREATE OR REPLACE FUNCTION get_product(p_id integer)
RETURNS TABLE(id integer, short_name text, full_name text, type_product text, parameters text, unit_id integer, class_id integer) AS $$
BEGIN
  RETURN QUERY SELECT product_id, short_name_product, name_product, type_product, parameters, unit_id, class_id
  FROM public."PRODUCT"
  WHERE product_id = p_id;
END;
$$ LANGUAGE plpgsql;


-- вывод всех изделий
CREATE OR REPLACE FUNCTION list_products()
RETURNS TABLE(id integer, short_name text, full_name text, type_product text, parameters text, unit_id integer, class_id integer) AS $$
BEGIN
  RETURN QUERY SELECT product_id, short_name_product, name_product, type_product, parameters, unit_id, class_id
  FROM public."PRODUCT";
END;
$$ LANGUAGE plpgsql;

-- Обновление ИЗД (параметры p_*, чтобы не затенять имена колонок в UPDATE)
CREATE OR REPLACE FUNCTION update_product(p_id integer, p_short text, p_full text, p_type text, p_params text, p_unit integer, p_class integer)
RETURNS VOID AS $$
BEGIN
  UPDATE public."PRODUCT"
  SET short_name_product = p_short,
      name_product = p_full,
      type_product = p_type,
      parameters = p_params,
      unit_id = p_unit,
      class_id = p_class
  WHERE product_id = p_id;
END;
$$ LANGUAGE plpgsql;

-- смена класса ИЗД
CREATE OR REPLACE FUNCTION change_product_class(id integer, new_class integer)
RETURNS VOID AS $$
BEGIN
  UPDATE public."PRODUCT" SET class_id = new_class WHERE product_id = id;
END;
$$ LANGUAGE plpgsql;

-- Удаление ИЗД с проверкой
CREATE OR REPLACE FUNCTION delete_product(id integer)
RETURNS TEXT AS $$
BEGIN
  IF EXISTS (SELECT 1 FROM public."PRODUCT_SPEC" WHERE product_id = id OR component_id = id) THEN
    RETURN 'Ошибка: изделие используется в спецификации!';
  END IF;

  DELETE FROM public."PRODUCT" WHERE product_id = id;
  RETURN 'Удалено успешно';
END;
$$ LANGUAGE plpgsql;

-- 8. Проверка, вызовет ли добавление позиции цикл
CREATE OR REPLACE FUNCTION check_cycle(id_product INTEGER, id_component INTEGER)
RETURNS BOOLEAN AS $$
DECLARE
    cycle_found BOOLEAN := FALSE;
BEGIN
    IF id_product = id_component THEN
        RETURN TRUE;
    END IF;

    WITH RECURSIVE rec(prod_id, comp_id) AS (
        SELECT product_id, component_id
        FROM public."PRODUCT_SPEC"
        WHERE product_id = id_component
        UNION ALL
        SELECT ps.product_id, ps.component_id
        FROM public."PRODUCT_SPEC" ps
        JOIN rec r ON r.comp_id = ps.product_id
    )
    SELECT TRUE INTO cycle_found
    FROM rec
    WHERE comp_id = id_product
    LIMIT 1;

    RETURN COALESCE(cycle_found, FALSE);
END;
$$ LANGUAGE plpgsql;


-- 4. Добавление позиции спецификации
CREATE OR REPLACE FUNCTION add_spec_position(
    id_product INTEGER,
    id_component INTEGER,
    qty NUMERIC(12,3),
    is_base BOOLEAN DEFAULT FALSE
)
RETURNS TEXT LANGUAGE plpgsql AS $$
BEGIN
  IF check_cycle(id_product, id_component) THEN
    RETURN 'Ошибка: добавление вызовет цикл в спецификации!';
  END IF;

  INSERT INTO public."PRODUCT_SPEC"(product_id, component_id, quantity, is_base, valid_from)
  VALUES (id_product, id_component, qty, is_base, CURRENT_DATE);

  UPDATE public."PRODUCT"
  SET flag = 1
  WHERE product_id = id_product;

  RETURN format('Добавлена позиция (%s). Базовая: %s', id_component, is_base);
END;
$$;



-- обновление ПС
CREATE OR REPLACE FUNCTION update_spec_position(
    id_product INTEGER,
    id_component INTEGER,
    new_qty NUMERIC(12,3)
)
RETURNS TEXT AS $$
DECLARE
    old_qty NUMERIC(12,3);
BEGIN
  SELECT quantity INTO old_qty
  FROM public."PRODUCT_SPEC"
  WHERE product_id = id_product
    AND component_id = id_component
    AND valid_to IS NULL;

  IF NOT FOUND THEN
    RETURN 'Ошибка: позиция не найдена или уже устарела.';
  END IF;

  -- Закрываем старую версию
  UPDATE public."PRODUCT_SPEC"
  SET valid_to = CURRENT_DATE
  WHERE product_id = id_product
    AND component_id = id_component
    AND valid_to IS NULL;

  -- Добавляем новую
  INSERT INTO public."PRODUCT_SPEC"(product_id, component_id, quantity, valid_from, valid_to)
  VALUES (id_product, id_component, new_qty, CURRENT_DATE, NULL);

  UPDATE public."PRODUCT"
  SET flag = 1
  WHERE product_id = id_product;

  RETURN format('Количество изменено с %s на %s', old_qty, new_qty);
END;
$$ LANGUAGE plpgsql;




-- Чтение ПС
CREATE OR REPLACE FUNCTION get_spec_positions(p_id_prod integer)
RETURNS TABLE(id integer, component_id integer, quantity numeric) AS $$
BEGIN
  RETURN QUERY SELECT spec_id, component_id, quantity FROM public."PRODUCT_SPEC" 
  WHERE product_id = p_id_prod;
END;
$$ LANGUAGE plpgsql;


-- замена компонента
CREATE OR REPLACE FUNCTION replace_component(id integer, new_component integer)
RETURNS TEXT AS $$
DECLARE
  old_product_id integer;
BEGIN
  SELECT product_id INTO old_product_id FROM public."PRODUCT_SPEC" WHERE spec_id = id;

  IF check_cycle(old_product_id, new_component) THEN
    RETURN 'Ошибка: замена вызовет цикл!';
  END IF;

  UPDATE public."PRODUCT_SPEC" 
  SET component_id = new_component
  WHERE spec_id = id;

  -- Отмечаем изделие как изменённое
  UPDATE public."PRODUCT" SET flag = 1 WHERE product_id = old_product_id;

  RETURN 'Компонент заменён';
END;
$$ LANGUAGE plpgsql;


-- 5. Просмотр спецификации изделия на всю глубину
CREATE OR REPLACE FUNCTION show_spec(id_prod integer)
RETURNS TABLE(parent_name text, comp_name text, qty numeric(12,3)) AS $$
BEGIN
  RETURN QUERY
  WITH RECURSIVE spec_tree(product_id, component_id, quantity, path) AS (
      SELECT 
          s.product_id, 
          s.component_id, 
          CAST(s.quantity AS numeric(12,3)) AS quantity, 
          CAST(s.component_id AS text) AS path
      FROM public."PRODUCT_SPEC" s
      WHERE s.product_id = id_prod

    UNION ALL

      SELECT 
          s2.product_id, 
          s2.component_id, 
          CAST(s2.quantity * st.quantity AS numeric(12,3)) AS quantity, 
          st.path || '->' || s2.component_id
      FROM public."PRODUCT_SPEC" s2
      JOIN spec_tree st ON st.component_id = s2.product_id
  )
  SELECT 
      p1.name_product AS parent_name, 
      p2.name_product AS comp_name, 
      spec_tree.quantity AS qty
  FROM spec_tree
  JOIN public."PRODUCT" p1 ON p1.product_id = spec_tree.product_id
  JOIN public."PRODUCT" p2 ON p2.product_id = spec_tree.component_id;
END;
$$ LANGUAGE plpgsql;


-- 6. Расчёт сводных норм расхода компонентов изделия
CREATE OR REPLACE FUNCTION calc_norms(id_prod integer, amount numeric)
RETURNS TABLE(comp_name text, total_qty numeric) AS $$
BEGIN
  RETURN QUERY
  WITH RECURSIVE spec_tree(product_id, component_id, quantity) AS (
      SELECT s.product_id, s.component_id, s.quantity * amount
      FROM public."PRODUCT_SPEC" s
      WHERE s.product_id = id_prod
    UNION ALL
      SELECT s2.product_id, s2.component_id, s2.quantity * st.quantity
      FROM public."PRODUCT_SPEC" s2
      JOIN spec_tree st ON st.component_id = s2.product_id
  )
  SELECT p.name_product, SUM(spec_tree.quantity)
  FROM spec_tree
  JOIN public."PRODUCT" p ON p.product_id = spec_tree.component_id
  GROUP BY p.name_product;
END;
$$ LANGUAGE plpgsql;


-- просмотр подграфа
CREATE OR REPLACE FUNCTION show_tree(start_class_id INTEGER)
RETURNS TABLE(id_class integer, name_class text, name_product text) AS $$
BEGIN
  RETURN QUERY
  WITH RECURSIVE class_tree AS (
      -- стартовые данные
      SELECT 
          t1.class_id,
          t1.parent_id,
          t1.name AS name_class,
          CAST(t1.name AS TEXT) AS path
      FROM public."PRODUCT_CLASS" t1
      WHERE t1.class_id = start_class_id

      UNION ALL

      -- рекурсивная часть: добавляем дочерние классы
      SELECT 
          t2.class_id,
          t2.parent_id,
          t2.name AS name_class,
          CAST(ct.path || ' -> ' || t2.name AS TEXT)
      FROM public."PRODUCT_CLASS" t2
      INNER JOIN class_tree ct ON ct.class_id = t2.parent_id
  )
  -- финальный результат: соединяем с продуктами
  SELECT 
      ct.class_id AS id_class,
      ct.path AS name_class,
      p.name_product AS name_product
  FROM class_tree ct
  LEFT JOIN public."PRODUCT" p ON ct.class_id = p.class_id
  ORDER BY ct.path, p.name_product;
END;
$$ LANGUAGE plpgsql;


-- обновление уровней
CREATE OR REPLACE FUNCTION update_levels(p_root INTEGER, p_level INTEGER DEFAULT 0)
RETURNS VOID AS $$
DECLARE
    child RECORD;
BEGIN
    UPDATE public."PRODUCT"
    SET u = p_level
    WHERE product_id = p_root;

    FOR child IN SELECT component_id FROM public."PRODUCT_SPEC" WHERE product_id = p_root LOOP
        PERFORM update_levels(child.component_id, p_level + 1);
    END LOOP;
END;
$$ LANGUAGE plpgsql;


-- просмотр спецификации на дату
CREATE OR REPLACE FUNCTION show_spec_on_date(
    id_prod INTEGER,
    check_date DATE
)
RETURNS TABLE(parent_name TEXT, comp_name TEXT, qty NUMERIC) AS $$
BEGIN
  RETURN QUERY
  SELECT
      p1.name_product AS parent_name,
      p2.name_product AS comp_name,
      ps.quantity AS qty
  FROM public."PRODUCT_SPEC" ps
  JOIN public."PRODUCT" p1 ON ps.product_id = p1.product_id
  JOIN public."PRODUCT" p2 ON ps.component_id = p2.product_id
  WHERE ps.product_id = id_prod
    AND ps.valid_from <= check_date
    AND (ps.valid_to IS NULL OR ps.valid_to > check_date);
END;
$$ LANGUAGE plpgsql;

-- Создание модификации
CREATE OR REPLACE FUNCTION create_modification(
    p_base_product INTEGER,
    p_new_name TEXT,
    p_short_name TEXT
)
RETURNS INTEGER AS $$
DECLARE
    new_id INTEGER;
BEGIN
    INSERT INTO public."PRODUCT"(short_name_product, name_product, type_product, parameters, unit_id, class_id, base_product_id)
    SELECT p_short_name, p_new_name, type_product, parameters, unit_id, class_id, product_id
    FROM public."PRODUCT"
    WHERE product_id = p_base_product
    RETURNING product_id INTO new_id;

    -- копируем базовую спецификацию
    INSERT INTO public."PRODUCT_SPEC"(product_id, component_id, quantity, is_base, valid_from)
    SELECT new_id, component_id, quantity, TRUE, CURRENT_DATE
    FROM public."PRODUCT_SPEC"
    WHERE product_id = p_base_product AND is_base = TRUE;

    RETURN new_id;
END;
$$ LANGUAGE plpgsql;


-- Изменение базовой части
CREATE OR REPLACE FUNCTION update_base_part(
    id_product INTEGER,
    id_component INTEGER,
    new_qty NUMERIC(12,3)
)
RETURNS TEXT LANGUAGE plpgsql AS $$
BEGIN
  UPDATE public."PRODUCT_SPEC"
  SET valid_to = CURRENT_DATE
  WHERE product_id = id_product
    AND component_id = id_component
    AND is_base = TRUE
    AND valid_to IS NULL;

  INSERT INTO public."PRODUCT_SPEC"(product_id, component_id, quantity, is_base, valid_from)
  VALUES (id_product, id_component, new_qty, TRUE, CURRENT_DATE);

  UPDATE public."PRODUCT" SET flag = 1 WHERE product_id = id_product;

  RETURN 'Базовая часть изделия изменена.';
END;
$$ LANGUAGE plpgsql;


-- Просмотр полной спецификации с учётом модификации, функция, объединяющая базовые и небазовые позиции
CREATE OR REPLACE FUNCTION show_full_spec(p_product INTEGER)
RETURNS TABLE(product_name TEXT, component_name TEXT, qty NUMERIC, is_base BOOLEAN) AS $$
BEGIN
  RETURN QUERY
  SELECT p1.name_product, p2.name_product, ps.quantity, ps.is_base
  FROM public."PRODUCT_SPEC" ps
  JOIN public."PRODUCT" p1 ON ps.product_id = p1.product_id
  JOIN public."PRODUCT" p2 ON ps.component_id = p2.product_id
  WHERE ps.product_id = p_product
  ORDER BY ps.is_base DESC, ps.component_id;
END;
$$ LANGUAGE plpgsql;

