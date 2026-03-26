-- BOM: таблицы технологии (public, идентификаторы в кавычках — регистр как в приложении)
-- Выполнять первым.

-- 1. Единицы измерения
CREATE TABLE IF NOT EXISTS public."UNIT_MEAS"
(
    um_id serial NOT NULL PRIMARY KEY,
    short_name_um text NOT NULL,
    name_um text NOT NULL
);

-- 2. Классификатор изделий
CREATE TABLE IF NOT EXISTS public."PRODUCT_CLASS"
(
    class_id serial NOT NULL PRIMARY KEY,
    short_name varchar(50),
    name varchar(255),
    parent_id integer,
    CONSTRAINT product_class_parent_fk FOREIGN KEY (parent_id)
        REFERENCES public."PRODUCT_CLASS" (class_id) MATCH SIMPLE
        ON UPDATE NO ACTION
        ON DELETE CASCADE
);

-- 3. Изделие
CREATE TABLE IF NOT EXISTS public."PRODUCT"
(
    product_id serial NOT NULL PRIMARY KEY,
    short_name_product text NOT NULL,
    name_product text NOT NULL,
    type_product text,
    parameters text,
    unit_id integer NOT NULL REFERENCES public."UNIT_MEAS"(um_id) ON DELETE CASCADE,
    class_id integer NOT NULL REFERENCES public."PRODUCT_CLASS"(class_id) ON DELETE CASCADE,
    flag integer DEFAULT 0,
    u integer DEFAULT 0
);

-- 4. Позиции спецификации
CREATE TABLE IF NOT EXISTS public."PRODUCT_SPEC"
(
    spec_id serial NOT NULL PRIMARY KEY,
    product_id integer NOT NULL REFERENCES public."PRODUCT"(product_id) ON DELETE CASCADE,
    component_id integer NOT NULL REFERENCES public."PRODUCT"(product_id) ON DELETE CASCADE,
    quantity numeric(12,3) NOT NULL,
    flag integer DEFAULT 0
);

ALTER TABLE public."PRODUCT_SPEC"
    ADD COLUMN IF NOT EXISTS valid_from date DEFAULT CURRENT_DATE,
    ADD COLUMN IF NOT EXISTS valid_to date;

ALTER TABLE public."PRODUCT"
    ADD COLUMN IF NOT EXISTS base_product_id integer REFERENCES public."PRODUCT"(product_id);

ALTER TABLE public."PRODUCT_SPEC"
    ADD COLUMN IF NOT EXISTS is_base boolean DEFAULT true;

-- СХД
CREATE TABLE IF NOT EXISTS public."SHD" (
    shd_id serial PRIMARY KEY,
    short_name_shd text,
    name_shd text,
    parent_shd integer REFERENCES public."SHD"(shd_id) ON DELETE CASCADE,
    class_id integer REFERENCES public."PRODUCT_CLASS"(class_id) ON DELETE CASCADE
);

-- ГРЦ
CREATE TABLE IF NOT EXISTS public."GRC" (
    grc_id serial PRIMARY KEY,
    short_name_grc text,
    name_grc text,
    class_id integer REFERENCES public."PRODUCT_CLASS"(class_id) ON DELETE CASCADE,
    shd_id integer REFERENCES public."SHD"(shd_id) ON DELETE CASCADE
);

-- Перечисления
CREATE TABLE IF NOT EXISTS public."ENUM" (
    enum_id serial PRIMARY KEY,
    name_enum text NOT NULL
);

CREATE TABLE IF NOT EXISTS public."ENUM_VAL" (
    val_id serial PRIMARY KEY,
    name_val text NOT NULL,
    enum_id integer REFERENCES public."ENUM"(enum_id) ON DELETE CASCADE
);

-- Технологический маршрут: изделие — операция
CREATE TABLE IF NOT EXISTS public."PRODUCT_OPERATION" (
    id_to serial PRIMARY KEY,
    for_product integer NOT NULL REFERENCES public."PRODUCT"(product_id) ON DELETE CASCADE,
    num integer,
    class_to integer REFERENCES public."PRODUCT_CLASS"(class_id),
    class_prof integer REFERENCES public."PRODUCT_CLASS"(class_id),
    kval integer REFERENCES public."ENUM_VAL"(val_id),
    grc_id integer REFERENCES public."GRC"(grc_id),
    t_pz double precision,
    t_st double precision
);

-- Входные ресурсы между операциями
CREATE TABLE IF NOT EXISTS public."INPUT_RES_POS" (
    out_to integer REFERENCES public."PRODUCT_OPERATION"(id_to) ON DELETE CASCADE,
    in_to integer REFERENCES public."PRODUCT_OPERATION"(id_to) ON DELETE CASCADE,
    q double precision,
    for_q double precision,
    PRIMARY KEY (out_to, in_to)
);
