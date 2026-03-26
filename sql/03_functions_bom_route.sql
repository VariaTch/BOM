-- Функции маршрута и вспомогательные сущности (копия 2_2_создание_функций.sql)
-- Требует таблицы SHD, GRC, ENUM, ENUM_VAL, PRODUCT_OPERATION, INPUT_RES_POS из 01_schema_bom.sql

-- Добавление СХД
CREATE OR REPLACE FUNCTION add_shd(short_name text, full_name text, parent integer, id_class integer)
RETURNS void AS $$
BEGIN
  INSERT INTO public."SHD"(short_name_shd, name_shd, parent_shd, class_id)
  VALUES (short_name, full_name, parent, id_class);
END;
$$ LANGUAGE plpgsql;

-- Добавление ГРЦ
CREATE OR REPLACE FUNCTION add_grc(short_name text, full_name text, id_class integer, id_shd integer)
RETURNS void AS $$
BEGIN
  INSERT INTO public."GRC"(short_name_grc, name_grc, class_id, shd_id)
  VALUES (short_name, full_name, id_class, id_shd);
END;
$$ LANGUAGE plpgsql;

-- Добавление перечисления
CREATE OR REPLACE FUNCTION add_enum(enum_name text)
RETURNS void AS $$
BEGIN
  INSERT INTO public."ENUM"(name_enum) VALUES (enum_name);
END;
$$ LANGUAGE plpgsql;

-- Добавление значения перечисления
CREATE OR REPLACE FUNCTION add_enum_val(val_name text, enum_id integer)
RETURNS void AS $$
BEGIN
  INSERT INTO public."ENUM_VAL"(name_val, enum_id) VALUES (val_name, enum_id);
END;
$$ LANGUAGE plpgsql;

-- Добавление операции технологического маршрута
CREATE OR REPLACE FUNCTION add_product_operation(
    prod_id integer, num integer, class_to integer, class_prof integer,
    kval integer, grc integer, t_pz double precision, t_st double precision)
RETURNS void AS $$
BEGIN
  INSERT INTO public."PRODUCT_OPERATION"(for_product, num, class_to, class_prof, kval, grc_id, t_pz, t_st)
  VALUES (prod_id, num, class_to, class_prof, kval, grc, t_pz, t_st);
END;
$$ LANGUAGE plpgsql;

-- Добавление входного ресурса
CREATE OR REPLACE FUNCTION add_input_res(out_to integer, in_to integer, q double precision, for_q double precision)
RETURNS void AS $$
BEGIN
  INSERT INTO public."INPUT_RES_POS"(out_to, in_to, q, for_q)
  VALUES (out_to, in_to, q, for_q);
END;
$$ LANGUAGE plpgsql;

-- определение корневой операции маршрута для заданного изделия
CREATE OR REPLACE FUNCTION root_to(product_id INTEGER)
RETURNS INTEGER AS $$
DECLARE 
    x INTEGER;
BEGIN
    x := (
        SELECT id_to 
        FROM public."PRODUCT_OPERATION" po
        INNER JOIN (
            SELECT DISTINCT in_to 
            FROM public."INPUT_RES_POS" inp
            WHERE NOT EXISTS (
                SELECT 1 FROM public."INPUT_RES_POS" sub
                WHERE sub.out_to = inp.in_to
            )
        ) roots ON po.id_to = roots.in_to
        WHERE po.for_product = product_id
    );
    RETURN x;
END;
$$ LANGUAGE plpgsql;

--просмотр технологического маршрута изделия
CREATE OR REPLACE FUNCTION product_tech_route(product_id INTEGER)
RETURNS TABLE(
    number INTEGER,
    name_to TEXT,
    grc TEXT,
    shd TEXT,
    profession TEXT,
    qualification TEXT,
    t_pz DOUBLE PRECISION,
    t_st DOUBLE PRECISION,
    res TEXT,
    class_res TEXT,
    need DOUBLE PRECISION,
    get_res DOUBLE PRECISION
) AS $$
DECLARE
    y INTEGER;
BEGIN
    y := root_to(product_id);

    RETURN QUERY
    WITH RECURSIVE cte AS (
        SELECT out_to, in_to, q, for_q
        FROM public."INPUT_RES_POS"
        WHERE in_to = y
        UNION
        SELECT i.out_to, i.in_to, i.q, i.for_q
        FROM public."INPUT_RES_POS" i
        INNER JOIN cte ON i.in_to = cte.out_to
    )
    SELECT DISTINCT
        po.num AS number,
        cl_to.name AS name_to,
        grc.name_grc AS grc,
        shd.name_shd AS shd,
        cl_prof.name AS profession,
        kval.name_val AS qualification,
        po.t_pz,
        po.t_st,
        prod.name_product AS res,
        prod_class.name AS class_res,
        cte.q AS need,
        cte.for_q AS get_res
    FROM cte
        INNER JOIN public."PRODUCT_OPERATION" po ON cte.out_to = po.id_to
        INNER JOIN public."PRODUCT_CLASS" cl_to ON po.class_to = cl_to.class_id
        INNER JOIN public."PRODUCT_CLASS" cl_prof ON po.class_prof = cl_prof.class_id
        INNER JOIN public."GRC" grc ON po.grc_id = grc.grc_id
        INNER JOIN public."SHD" shd ON grc.shd_id = shd.shd_id
        INNER JOIN public."ENUM_VAL" kval ON po.kval = kval.val_id
        INNER JOIN public."PRODUCT" prod ON po.for_product = prod.product_id
        INNER JOIN public."PRODUCT_CLASS" prod_class ON prod.class_id = prod_class.class_id;
END;
$$ LANGUAGE plpgsql;



--расчет норм расхода материалов
CREATE OR REPLACE FUNCTION count_norms(product_id INTEGER, count INTEGER)
RETURNS TABLE(
    prod TEXT,
    product_class TEXT,
    summ DOUBLE PRECISION,
    um TEXT
) AS $$
DECLARE 
    y INTEGER;
BEGIN
    y := root_to(product_id);

    RETURN QUERY
    WITH RECURSIVE cte(out_to, in_to, q, for_q, n) AS (
        SELECT out_to, in_to, q, for_q, q * for_q * count AS n
        FROM public."INPUT_RES_POS"
        WHERE in_to = y
        UNION ALL
        SELECT i.out_to, i.in_to, i.q, i.for_q, n * i.q
        FROM cte
        INNER JOIN public."INPUT_RES_POS" i ON i.in_to = cte.out_to
    )
    SELECT DISTINCT
        p.name_product AS prod,
        c.name AS product_class,
        CAST(SUM(cte.n) AS DOUBLE PRECISION) AS summ,
        u.name_um AS um
    FROM cte
        INNER JOIN public."PRODUCT_OPERATION" po ON po.id_to = cte.out_to
        INNER JOIN public."PRODUCT" p ON po.for_product = p.product_id
        INNER JOIN public."PRODUCT_CLASS" c ON p.class_id = c.class_id
        INNER JOIN public."UNIT_MEAS" u ON p.unit_id = u.um_id
    GROUP BY p.name_product, c.name, u.name_um;
END;
$$ LANGUAGE plpgsql;


--расчет трудозатрат
CREATE OR REPLACE FUNCTION count_cost(product_id INTEGER, count INTEGER)
RETURNS TABLE(
    grc TEXT,
    profession TEXT,
    qualification TEXT,
    sum_pz DOUBLE PRECISION,
    sum_st DOUBLE PRECISION,
    total DOUBLE PRECISION
) AS $$
DECLARE 
    y INTEGER;
BEGIN
    y := root_to(product_id);

    RETURN QUERY
    WITH RECURSIVE cte AS (
        SELECT out_to, in_to, q, for_q
        FROM public."INPUT_RES_POS"
        WHERE in_to = y
        UNION ALL
        SELECT i.out_to, i.in_to, i.q, i.for_q
        FROM public."INPUT_RES_POS" i
        INNER JOIN cte ON i.in_to = cte.out_to
    )
    SELECT 
        grc.name_grc AS grc,
        prof.name AS profession,
        kval.name_val AS qualification,
        SUM(po.t_pz) AS sum_pz,
        SUM(po.t_st) * count AS sum_st,
        SUM(po.t_st * count + po.t_pz) AS total
    FROM cte
        INNER JOIN public."PRODUCT_OPERATION" po ON cte.out_to = po.id_to
        INNER JOIN public."GRC" grc ON po.grc_id = grc.grc_id
        INNER JOIN public."PRODUCT_CLASS" prof ON po.class_prof = prof.class_id
        INNER JOIN public."ENUM_VAL" kval ON po.kval = kval.val_id
    GROUP BY grc.name_grc, prof.name, kval.name_val;
END;
$$ LANGUAGE plpgsql;


