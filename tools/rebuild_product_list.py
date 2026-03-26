# -*- coding: utf-8 -*-
"""Запуск: python tools/rebuild_product_list.py"""
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
out = ROOT / "core" / "templates" / "core" / "product_list.html"

content = r"""{% extends "core/base.html" %}
{% block title %}Справочник изделий{% endblock %}
{% block content %}
<h1 class="list-page-title">Справочник изделий</h1>
<p class="list-page-desc">Поиск и фильтр по классу. Для спецификации откройте изделие.{% if bom_is_admin %} Для изменения реквизитов — «Изменить».{% endif %}</p>
{% if bom_is_admin and request.GET.mode == 'edit' %}
<p class="hint-banner">Режим: выберите изделие и нажмите «Изменить».</p>
{% endif %}
<div class="layout-split">
  <aside class="sidebar">
    <section>
      <h2>Поиск</h2>
      <form method="get" class="search-form">
        <input type="text" name="q" value="{{ query }}" placeholder="Код, наименование">
        {% if selected_class %}<input type="hidden" name="class" value="{{ selected_class.class_id }}">{% endif %}
        {% if request.GET.mode %}<input type="hidden" name="mode" value="{{ request.GET.mode }}">{% endif %}
        <button type="submit" class="ui-btn ui-btn--default ui-btn--block" style="margin-top:0.5rem">Найти</button>
      </form>
    </section>
    <section>
      <h2>Класс</h2>
      <ul class="filter-list">
        <li>
          <a href="{% url 'product_list' %}{% if query %}?q={{ query|urlencode }}{% endif %}{% if request.GET.mode %}&amp;mode={{ request.GET.mode|urlencode }}{% endif %}"{% if not selected_class %} class="active"{% endif %}>Все</a>
        </li>
        {% for cls in classes %}
        <li>
          <a href="{% url 'product_list' %}?class={{ cls.class_id }}{% if query %}&q={{ query|urlencode }}{% endif %}{% if request.GET.mode %}&amp;mode={{ request.GET.mode|urlencode }}{% endif %}"{% if selected_class and selected_class.class_id == cls.class_id %} class="active"{% endif %}>{{ cls.name|default:cls.short_name }}</a>
        </li>
        {% endfor %}
      </ul>
    </section>
  </aside>
  <div class="main-panel">
    <div class="table-toolbar">{{ products|length }} изделий</div>
    {% if products %}
    <table class="data-table">
      <thead>
        <tr>
          <th>Код</th>
          <th>Наименование</th>
          <th>Тип</th>
          <th>Вид</th>
          <th>Класс</th>
          <th>Ед.</th>
          <th>Спецификация</th>
          {% if bom_is_admin %}<th></th>{% endif %}
        </tr>
      </thead>
      <tbody>
        {% for p in products %}
        <tr>
          <td class="mono">{{ p.short_name_product }}</td>
          <td>{{ p.name_product }}</td>
          <td>{{ p.type_product|default:"-" }}</td>
          <td>
            {% if p.base_product_id %}
            <span class="pill pill-mod">Модификация</span>
            {% else %}
            <span class="pill pill-base">Базовое</span>
            {% endif %}
          </td>
          <td>
            {% if p.product_class %}
            <span class="chip">{{ p.product_class.short_name|default:p.product_class.name }}</span>
            {% else %}-{% endif %}
          </td>
          <td>{{ p.unit.short_name_um|default:"-" }}</td>
          <td><a href="{% url 'product_detail' p.product_id %}">Открыть</a></td>
          {% if bom_is_admin %}<td><a href="{% url 'product_edit' p.product_id %}">Изменить</a></td>{% endif %}
        </tr>
        {% endfor %}
      </tbody>
    </table>
    {% else %}
    <div class="empty-state">Нет изделий.</div>
    {% endif %}
  </div>
</div>
{% endblock %}
"""

out.write_text(content, encoding="utf-8")
print("Wrote", out)
