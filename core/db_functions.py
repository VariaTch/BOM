"""Вызовы функций PostgreSQL (PL/pgSQL) для подсистемы BOM."""
from __future__ import annotations

from datetime import date
from decimal import Decimal
from typing import Any, List, Optional, Tuple, Union

from django.db import connection

Num = Union[Decimal, float, str, int]


def show_spec(product_id: int) -> List[Tuple[Any, ...]]:
    with connection.cursor() as cursor:
        cursor.execute('SELECT * FROM show_spec(%s)', [product_id])
        return list(cursor.fetchall())


def show_spec_on_date(product_id: int, on_date: date) -> List[Tuple[Any, ...]]:
    with connection.cursor() as cursor:
        cursor.execute(
            'SELECT * FROM show_spec_on_date(%s, %s)',
            [product_id, on_date],
        )
        return list(cursor.fetchall())


def product_tech_route(product_id: int) -> Tuple[List[dict], Optional[str]]:
    try:
        with connection.cursor() as cursor:
            cursor.execute('SELECT * FROM product_tech_route(%s)', [product_id])
            cols = [c[0] for c in cursor.description]
            rows = [dict(zip(cols, row)) for row in cursor.fetchall()]
            return rows, None
    except Exception as exc:
        return [], str(exc) or type(exc).__name__


def add_product(
    short_name: str,
    full_name: str,
    type_product: str,
    parameters: str,
    unit_id: int,
    class_id: int,
) -> None:
    with connection.cursor() as cursor:
        cursor.execute(
            'SELECT add_product(%s, %s, %s, %s, %s, %s)',
            [short_name, full_name, type_product, parameters, unit_id, class_id],
        )


def update_product(
    product_id: int,
    short_name: str,
    full_name: str,
    type_product: str,
    parameters: str,
    unit_id: int,
    class_id: int,
) -> None:
    with connection.cursor() as cursor:
        cursor.execute(
            'SELECT update_product(%s, %s, %s, %s, %s, %s, %s)',
            [
                product_id,
                short_name,
                full_name,
                type_product,
                parameters,
                unit_id,
                class_id,
            ],
        )


def create_modification(base_product_id: int, new_name: str, short_name: str) -> int:
    with connection.cursor() as cursor:
        cursor.execute(
            'SELECT create_modification(%s, %s, %s)',
            [base_product_id, new_name, short_name],
        )
        row = cursor.fetchone()
        return int(row[0]) if row and row[0] is not None else 0


# --- Единицы измерения ---


def add_unit(short_name: str, full_name: str) -> None:
    with connection.cursor() as cursor:
        cursor.execute('SELECT add_unit(%s, %s)', [short_name, full_name])


def update_unit(um_id: int, short_name: str, full_name: str) -> None:
    with connection.cursor() as cursor:
        cursor.execute(
            'SELECT update_unit(%s, %s, %s)',
            [um_id, short_name, full_name],
        )


def delete_unit(um_id: int) -> str:
    with connection.cursor() as cursor:
        cursor.execute('SELECT delete_unit(%s)', [um_id])
        row = cursor.fetchone()
        return (row[0] or '') if row else ''


# --- Классификатор изделий ---


def add_class(class_short_name: str, full_name: str, parent_id: Optional[int]) -> None:
    with connection.cursor() as cursor:
        cursor.execute(
            'SELECT add_class(%s, %s, %s)',
            [class_short_name, full_name, parent_id],
        )


def update_class(class_id: int, new_name: str, new_short: str) -> None:
    with connection.cursor() as cursor:
        cursor.execute(
            'SELECT update_class(%s, %s, %s)',
            [class_id, new_name, new_short],
        )


def change_parent_class(class_id: int, new_parent_id: Optional[int]) -> str:
    with connection.cursor() as cursor:
        cursor.execute(
            'SELECT change_parent_class(%s, %s)',
            [class_id, new_parent_id],
        )
        row = cursor.fetchone()
        return (row[0] or '') if row else ''


def delete_class(class_id: int) -> str:
    with connection.cursor() as cursor:
        cursor.execute('SELECT delete_class(%s)', [class_id])
        row = cursor.fetchone()
        return (row[0] or '') if row else ''


# --- Позиции спецификации ---


def add_spec_position(
    product_id: int,
    component_id: int,
    qty: Num,
    is_base: bool = False,
) -> str:
    with connection.cursor() as cursor:
        cursor.execute(
            'SELECT add_spec_position(%s, %s, %s, %s)',
            [product_id, component_id, Decimal(str(qty)), is_base],
        )
        row = cursor.fetchone()
        return (row[0] or '') if row else ''


def update_spec_position(product_id: int, component_id: int, new_qty: Num) -> str:
    with connection.cursor() as cursor:
        cursor.execute(
            'SELECT update_spec_position(%s, %s, %s)',
            [product_id, component_id, Decimal(str(new_qty))],
        )
        row = cursor.fetchone()
        return (row[0] or '') if row else ''


def replace_component(spec_id: int, new_component_id: int) -> str:
    with connection.cursor() as cursor:
        cursor.execute(
            'SELECT replace_component(%s, %s)',
            [spec_id, new_component_id],
        )
        row = cursor.fetchone()
        return (row[0] or '') if row else ''


def delete_spec_line(spec_id: int) -> int:
    """
    Удаление строки PRODUCT_SPEC по spec_id (в БД нет отдельной процедуры).
    Возвращает product_id родительского изделия.
    """
    with connection.cursor() as cursor:
        cursor.execute(
            'DELETE FROM public."PRODUCT_SPEC" WHERE spec_id = %s RETURNING product_id',
            [spec_id],
        )
        row = cursor.fetchone()
        if not row or row[0] is None:
            raise ValueError('Позиция спецификации не найдена.')
        pid = int(row[0])
        cursor.execute(
            'UPDATE public."PRODUCT" SET flag = 1 WHERE product_id = %s',
            [pid],
        )
        return pid
