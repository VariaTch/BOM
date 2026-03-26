DROP TABLE IF EXISTS public."PRODUCT_SPEC" CASCADE;
DROP TABLE IF EXISTS public."PRODUCT" CASCADE;
DROP TABLE IF EXISTS public."PRODUCT_CLASS" CASCADE;
DROP TABLE IF EXISTS public."UNIT_MEAS" CASCADE;
DROP TABLE IF EXISTS public."PRODUCT_CHANGE" CASCADE;
DROP TABLE IF EXISTS public."PRODUCT_SPEC_VERSION" CASCADE;
DROP TABLE IF EXISTS 
public."INPUT_RES_POS",
  public."PRODUCT_OPERATION",
  public."GRC",
  public."SHD",
  public."ENUM_VAL",
  public."ENUM"
CASCADE;

-- 1. Создание таблицы Единицы измерения
CREATE TABLE public."UNIT_MEAS"
(
    um_id serial NOT NULL PRIMARY KEY,
    short_name_um text NOT NULL,
    name_um text NOT NULL
);

-- 2. Создание таблицы Классификатор изделий
CREATE TABLE public."PRODUCT_CLASS"
(
    class_id serial NOT NULL PRIMARY KEY,
    short_name varchar(50),
    name varchar(255),
    parent_id integer,
    CONSTRAINT parent_id FOREIGN KEY (parent_id)
        REFERENCES public."PRODUCT_CLASS" (class_id) MATCH SIMPLE
        ON UPDATE NO ACTION
        ON DELETE CASCADE
);

-- 3. Создание таблицы Изделие
CREATE TABLE public."PRODUCT"
(
    product_id serial NOT NULL PRIMARY KEY,
    short_name_product text NOT NULL,
    name_product text NOT NULL,
    type_product text,
    parameters text,
    unit_id integer NOT NULL REFERENCES public."UNIT_MEAS"(um_id) ON DELETE CASCADE,
    class_id integer NOT NULL REFERENCES public."PRODUCT_CLASS"(class_id) ON DELETE CASCADE,

    -- новые поля:
    flag integer DEFAULT 0,  -- пометка изменения
    u integer DEFAULT 0      -- уровень вложенности
);

-- 4. Создание таблицы Позиции спецификации
CREATE TABLE public."PRODUCT_SPEC"
(
    spec_id serial NOT NULL PRIMARY KEY,
    product_id integer NOT NULL REFERENCES public."PRODUCT"(product_id) ON DELETE CASCADE,
    component_id integer NOT NULL REFERENCES public."PRODUCT"(product_id) ON DELETE CASCADE,
    quantity numeric(12,3) NOT NULL,
    flag integer DEFAULT 0  -- флаг для внутреннего контроля циклов
);


ALTER TABLE public."PRODUCT_SPEC"
ADD COLUMN valid_from DATE DEFAULT CURRENT_DATE,
ADD COLUMN valid_to DATE;

ALTER TABLE public."PRODUCT"
ADD COLUMN base_product_id INTEGER REFERENCES public."PRODUCT"(product_id);

ALTER TABLE public."PRODUCT_SPEC"
ADD COLUMN is_base BOOLEAN DEFAULT TRUE;