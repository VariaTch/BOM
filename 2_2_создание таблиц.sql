-- Таблица субъектов хозяйственной деятельности (СХД)
CREATE TABLE public."SHD" (
    shd_id SERIAL PRIMARY KEY,
    short_name_shd TEXT,
    name_shd TEXT,
    parent_shd INTEGER REFERENCES public."SHD"(shd_id) ON DELETE CASCADE,
    class_id INTEGER REFERENCES public."PRODUCT_CLASS"(class_id) ON DELETE CASCADE
);


-- Таблица групповых рабочих центров (ГРЦ)
CREATE TABLE public."GRC" (
    grc_id SERIAL PRIMARY KEY,
    short_name_grc TEXT,
    name_grc TEXT,
    class_id INTEGER REFERENCES public."PRODUCT_CLASS"(class_id) ON DELETE CASCADE,
    shd_id INTEGER REFERENCES public."SHD"(shd_id) ON DELETE CASCADE
);


-- Таблица перечислений
CREATE TABLE public."ENUM" (
    enum_id SERIAL PRIMARY KEY,
    name_enum TEXT NOT NULL
);

-- Таблица значений перечислений
CREATE TABLE public."ENUM_VAL" (
    val_id SERIAL PRIMARY KEY,
    name_val TEXT NOT NULL,
    enum_id INTEGER REFERENCES public."ENUM"(enum_id) ON DELETE CASCADE
);


-- Таблица Изделие–Операция (технологический маршрут)
CREATE TABLE public."PRODUCT_OPERATION" (
    id_to SERIAL PRIMARY KEY,                    -- ID операции
    for_product INTEGER NOT NULL REFERENCES public."PRODUCT"(product_id) ON DELETE CASCADE,  -- изделие
    num INTEGER,                                 -- номер операции в маршруте
    class_to INTEGER REFERENCES public."PRODUCT_CLASS"(class_id),  -- класс технологической операции
    class_prof INTEGER REFERENCES public."PRODUCT_CLASS"(class_id),-- профессия исполнителя
    kval INTEGER REFERENCES public."ENUM_VAL"(val_id),             -- квалификация
    grc_id INTEGER REFERENCES public."GRC"(grc_id),                -- рабочий центр
    t_pz DOUBLE PRECISION,                       -- подготовительно-заключительное время
    t_st DOUBLE PRECISION                        -- штучное время
);


-- Таблица входных ресурсов для операций
CREATE TABLE public."INPUT_RES_POS" (
    out_to INTEGER REFERENCES public."PRODUCT_OPERATION"(id_to) ON DELETE CASCADE,
    in_to INTEGER REFERENCES public."PRODUCT_OPERATION"(id_to) ON DELETE CASCADE,
    q DOUBLE PRECISION,          -- расход входного ресурса
    for_q DOUBLE PRECISION,      -- для количества выходного
    PRIMARY KEY (out_to, in_to)
);
