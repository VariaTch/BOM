# -*- coding: utf-8 -*-
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
T = ROOT / "core" / "templates" / "core"

files = {
    "product_add.html": r"""{% extends "core/base.html" %}
{% block title %}Добавить изделие{% endblock %}
{% block content %}
<p><a href="{% url 'home' %}">&larr; На главную</a></p>
<h1 class="list-page-title">Добавить изделие</h1>
{% if error %}<div class="msg-error">{{ error }}</div>{% endif %}
<form method="post" class="form-panel">
  {% csrf_token %}
  <label>Код (краткое имя)<br><input name="short_name" required maxlength="200" class="form-input"></label>
  <label>Наименование<br><input name="name" required class="form-input"></label>
  <label>Тип изделия<br><input name="type_product" class="form-input" placeholder="модуль, опция…"></label>
  <label>Параметры<br><textarea name="parameters" class="form-textarea" rows="3"></textarea></label>
  <label>Единица измерения<br>
    <select name="unit_id" required class="form-input">
      {% for u in units %}<option value="{{ u.um_id }}">{{ u.short_name_um }} — {{ u.name_um }}</option>{% endfor %}
    </select>
  </label>
  <label>Класс<br>
    <select name="class_id" required class="form-input">
      {% for c in classes %}<option value="{{ c.class_id }}">{{ c.short_name|default:c.name }} — {{ c.name|default:"" }}</option>{% endfor %}
    </select>
  </label>
  <button type="submit" class="btn">Сохранить</button>
  <a href="{% url 'product_list' %}" class="btn-ghost" style="margin-left:0.5rem">Отмена</a>
</form>
{% endblock %}
""",
    "product_edit.html": r"""{% extends "core/base.html" %}
{% block title %}Изменить: {{ product.short_name_product }}{% endblock %}
{% block content %}
<p><a href="{% url 'product_detail' product.product_id %}">&larr; К карточке</a></p>
<h1 class="list-page-title">Изменить изделие</h1>
{% if error %}<div class="msg-error">{{ error }}</div>{% endif %}
<form method="post" class="form-panel">
  {% csrf_token %}
  <label>Код<br><input name="short_name" class="form-input" value="{{ product.short_name_product }}" required></label>
  <label>Наименование<br><input name="name" class="form-input" value="{{ product.name_product }}" required></label>
  <label>Тип<br><input name="type_product" class="form-input" value="{{ product.type_product|default:'' }}"></label>
  <label>Параметры<br><textarea name="parameters" class="form-textarea" rows="3">{{ product.parameters|default:'' }}</textarea></label>
  <label>Единица<br>
    <select name="unit_id" class="form-input">
      {% for u in units %}<option value="{{ u.um_id }}"{% if u.um_id == product.unit_id %} selected{% endif %}>{{ u.short_name_um }} — {{ u.name_um }}</option>{% endfor %}
    </select>
  </label>
  <label>Класс<br>
    <select name="class_id" class="form-input">
      {% for c in classes %}<option value="{{ c.class_id }}"{% if c.class_id == product.class_id %} selected{% endif %}>{{ c.short_name|default:c.name }}</option>{% endfor %}
    </select>
  </label>
  <button type="submit" class="btn">Сохранить</button>
</form>
{% endblock %}
""",
    "product_modify.html": r"""{% extends "core/base.html" %}
{% block title %}Модифицировать изделие{% endblock %}
{% block content %}
<p><a href="{% url 'home' %}">&larr; На главную</a></p>
<h1 class="list-page-title">Модифицировать изделие</h1>
<p class="list-page-desc">Создаётся новое изделие на основе базового; копируется базовая спецификация (<code>create_modification</code>).</p>
{% if error %}<div class="msg-error">{{ error }}</div>{% endif %}
<form method="post" class="form-panel">
  {% csrf_token %}
  <label>Базовое изделие<br>
    <select name="base_product_id" required class="form-input">
      {% for b in bases %}<option value="{{ b.product_id }}">{{ b.short_name_product }} — {{ b.name_product }}</option>{% endfor %}
    </select>
  </label>
  <label>Код модификации<br><input name="short_name" required class="form-input"></label>
  <label>Наименование модификации<br><input name="new_name" required class="form-input"></label>
  <button type="submit" class="btn">Создать модификацию</button>
</form>
{% endblock %}
""",
}

for name, body in files.items():
    (T / name).write_text(body, encoding="utf-8")
    print("OK", T / name)
