# -*- coding: utf-8 -*-
"""Собирает sql/02_functions_bom_core.sql из mispris_2_1_создание процедур.sql с правками."""
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "mispris_2_1_создание процедур.sql"
OUT = ROOT / "sql" / "02_functions_bom_core.sql"


def main() -> None:
    text = SRC.read_text(encoding="utf-8")

    text = text.replace(
        "  SELECT unit_id, short_name_um, name_um \n"
        '  FROM public."UNIT_MEAS" \n'
        "  WHERE unit_id = p_id;",
        "  SELECT um_id, short_name_um, name_um \n"
        '  FROM public."UNIT_MEAS" \n'
        "  WHERE um_id = p_id;",
    )
    text = text.replace(
        '  WHERE unit_id = $1;',
        '  WHERE um_id = $1;',
    )
    text = text.replace(
        '  DELETE FROM public."UNIT_MEAS" WHERE unit_id = id;',
        '  DELETE FROM public."UNIT_MEAS" WHERE um_id = id;',
    )

    old_up = """-- Обновление ИЗД
CREATE OR REPLACE FUNCTION update_product(id integer, short_name text, full_name text, type_product text, parameters text, unit_id integer, class_id integer)
RETURNS VOID AS $$
BEGIN
  UPDATE public."PRODUCT"
  SET short_name_product = short_name,
      name_product = full_name,
      type_product = type_product,
      parameters = parameters,
      unit_id = unit_id,
      class_id = class_id
  WHERE product_id = id;
END;
$$ LANGUAGE plpgsql;"""

    new_up = """-- Обновление ИЗД (параметры p_*, чтобы не затенять имена колонок в UPDATE)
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
$$ LANGUAGE plpgsql;"""

    if old_up not in text:
        raise SystemExit("patch: update_product block not found")
    text = text.replace(old_up, new_up)

    old_add = """RETURNS TEXT LANGUAGE plpgsql AS $$
BEGIN
  INSERT INTO public."PRODUCT_SPEC"(product_id, component_id, quantity, is_base, valid_from)"""

    new_add = """RETURNS TEXT LANGUAGE plpgsql AS $$
BEGIN
  IF check_cycle(id_product, id_component) THEN
    RETURN 'Ошибка: добавление вызовет цикл в спецификации!';
  END IF;

  INSERT INTO public."PRODUCT_SPEC"(product_id, component_id, quantity, is_base, valid_from)"""

    if old_add not in text:
        raise SystemExit("patch: add_spec_position block not found")
    text = text.replace(old_add, new_add, 1)

    # check_cycle должен быть объявлен до add_spec_position: вырезаем блок и вставляем перед add_spec
    marker = "-- 4. Добавление позиции спецификации\n"
    check_start = text.find("-- 8. Проверка, вызовет ли добавление позиции цикл\n")
    check_end = text.find("\n\n-- просмотр подграфа\n", check_start)
    if check_start == -1 or check_end == -1:
        raise SystemExit("patch: check_cycle region not found")
    check_block = text[check_start : check_end + 1]
    text_wo = text[:check_start] + text[check_end + 1 :]

    ins = text_wo.find(marker)
    if ins == -1:
        raise SystemExit("patch: insert point not found")
    final = (
        "-- BOM core functions (из mispris_2_1_создание процедур.sql + правки um_id, update_product, цикл в add_spec_position)\n\n"
        + text_wo[:ins]
        + check_block
        + "\n"
        + text_wo[ins:]
    )

    final = final.replace(
        "  RETURN 'Базовая часть изделия изменена.';\nEND;\n$$;\n\n\n-- Просмотр полной",
        "  RETURN 'Базовая часть изделия изменена.';\nEND;\n$$ LANGUAGE plpgsql;\n\n\n-- Просмотр полной",
    )

    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text(final, encoding="utf-8")
    print("Wrote", OUT)


if __name__ == "__main__":
    main()
