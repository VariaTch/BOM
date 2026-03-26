from datetime import datetime
from decimal import Decimal, InvalidOperation

from django.contrib import messages
from django.contrib.auth import get_user_model
from django.contrib.auth import views as auth_views
from django.contrib.auth.decorators import login_required
from django.db import DatabaseError, transaction
from django.db.models import Q
from django.http import HttpResponseForbidden
from django.shortcuts import get_object_or_404, redirect, render
from django.views.decorators.http import require_http_methods

from . import db_functions
from .decorators import bom_admin_required, user_is_bom_admin
from .forms import BomUserCreateForm, FirstRunAdminForm, LoginForm
from .models import Product, ProductClass, ProductSpec, UnitMeas, UserProfile

User = get_user_model()


class BomLoginView(auth_views.LoginView):
    """Пока в БД нет пользователей — сразу на форму первого администратора."""

    template_name = 'core/login.html'
    authentication_form = LoginForm
    redirect_authenticated_user = True

    def dispatch(self, request, *args, **kwargs):
        if not User.objects.exists():
            return redirect('first_run_setup')
        return super().dispatch(request, *args, **kwargs)


@require_http_methods(['GET', 'POST'])
def first_run_setup(request):
    if User.objects.exists():
        return redirect('login')
    if request.user.is_authenticated:
        return redirect('home')
    if request.method == 'POST':
        form = FirstRunAdminForm(request.POST)
        if form.is_valid():
            with transaction.atomic():
                User.objects.create_superuser(
                    username=form.cleaned_data['username'],
                    email='',
                    password=form.cleaned_data['password1'],
                )
            messages.success(
                request,
                'Администратор создан. Войдите с выбранным логином и паролем.',
            )
            return redirect('login')
    else:
        form = FirstRunAdminForm()
    return render(
        request,
        'core/first_run_setup.html',
        {'form': form},
    )


@login_required
def home(request):
    return render(
        request,
        'core/home.html',
        {
            'product_count': Product.objects.count(),
            'class_count': ProductClass.objects.count(),
            'nav_active': 'home',
        },
    )


@login_required
def product_list(request):
    query = request.GET.get('q', '').strip()
    class_id = request.GET.get('class')

    products = Product.objects.select_related('product_class', 'unit', 'base_product')

    if query:
        products = products.filter(
            Q(short_name_product__icontains=query)
            | Q(name_product__icontains=query)
            | Q(parameters__icontains=query)
        )

    selected_class = None
    if class_id:
        products = products.filter(product_class_id=class_id)
        try:
            selected_class = ProductClass.objects.get(pk=class_id)
        except ProductClass.DoesNotExist:
            selected_class = None

    products = products.order_by('name_product')
    classes = ProductClass.objects.order_by('name')

    return render(
        request,
        'core/product_list.html',
        {
            'products': products,
            'classes': classes,
            'query': query,
            'selected_class': selected_class,
            'nav_active': 'list',
        },
    )


def _is_pg_ok_message(msg: str) -> bool:
    if not msg:
        return True
    return not str(msg).strip().lower().startswith('ошибка')


@login_required
def product_detail(request, product_id: int):
    product = get_object_or_404(
        Product.objects.select_related('unit', 'product_class', 'base_product'),
        pk=product_id,
    )

    if request.method == 'POST':
        if not user_is_bom_admin(request.user):
            return HttpResponseForbidden('Недостаточно прав для изменения спецификации.')
        action = (request.POST.get('action') or '').strip()
        try:
            if action == 'add_spec':
                cid = int(request.POST['component_id'])
                qty = Decimal(request.POST.get('quantity', '0').replace(',', '.'))
                is_base = request.POST.get('is_base') == '1'
                if cid == product.product_id:
                    messages.error(request, 'Компонент не может совпадать с самим изделием.')
                else:
                    msg = db_functions.add_spec_position(
                        product.product_id, cid, qty, is_base
                    )
                    if _is_pg_ok_message(msg):
                        messages.success(request, msg)
                    else:
                        messages.error(request, msg)
            elif action == 'update_spec_qty':
                cid = int(request.POST['component_id'])
                qty = Decimal(request.POST.get('quantity', '0').replace(',', '.'))
                msg = db_functions.update_spec_position(
                    product.product_id, cid, qty
                )
                if _is_pg_ok_message(msg):
                    messages.success(request, msg)
                else:
                    messages.error(request, msg)
            elif action == 'replace_spec':
                sid = int(request.POST['spec_id'])
                new_c = int(request.POST['new_component_id'])
                spec = ProductSpec.objects.filter(
                    spec_id=sid, product_id=product.product_id
                ).first()
                if not spec:
                    messages.error(request, 'Позиция не найдена.')
                elif new_c == product.product_id:
                    messages.error(request, 'Компонент не может совпадать с изделием.')
                else:
                    msg = db_functions.replace_component(sid, new_c)
                    if _is_pg_ok_message(msg):
                        messages.success(request, msg)
                    else:
                        messages.error(request, msg)
            elif action == 'delete_spec':
                sid = int(request.POST['spec_id'])
                spec = ProductSpec.objects.filter(
                    spec_id=sid, product_id=product.product_id
                ).first()
                if not spec:
                    messages.error(request, 'Позиция не найдена.')
                else:
                    db_functions.delete_spec_line(sid)
                    messages.success(request, 'Позиция спецификации удалена.')
        except (ValueError, KeyError, InvalidOperation) as exc:
            messages.error(request, str(exc) or 'Неверные данные формы.')
        except DatabaseError as exc:
            messages.error(request, str(exc) or type(exc).__name__)
        return redirect('product_detail', product_id=product_id)

    spec_error = None
    spec_rows = []
    try:
        raw = db_functions.show_spec(product_id)
        spec_rows = [
            {'parent': r[0], 'component': r[1], 'qty': r[2]} for r in raw
        ]
    except Exception as exc:
        spec_error = str(exc) or type(exc).__name__

    spec_date_error = None
    spec_date_rows = None
    on_date_str = request.GET.get('on_date', '').strip()
    if on_date_str:
        try:
            d = datetime.strptime(on_date_str, '%Y-%m-%d').date()
            raw_d = db_functions.show_spec_on_date(product_id, d)
            spec_date_rows = [
                {'parent': r[0], 'component': r[1], 'qty': r[2]} for r in raw_d
            ]
        except ValueError:
            spec_date_error = 'Неверный формат даты, используйте ГГГГ-ММ-ДД'
        except Exception as exc:
            spec_date_error = str(exc) or type(exc).__name__

    route_rows, route_error = db_functions.product_tech_route(product_id)
    route_columns = list(route_rows[0].keys()) if route_rows else []
    route_table_rows = [
        [row.get(c) for c in route_columns] for row in route_rows
    ]

    direct_spec = []
    component_choices = []
    if user_is_bom_admin(request.user):
        direct_spec = list(
            ProductSpec.objects.filter(
                product_id=product.product_id,
                valid_to__isnull=True,
            )
            .select_related('component')
            .order_by('component__name_product', 'spec_id')
        )
        component_choices = list(
            Product.objects.exclude(product_id=product.product_id).order_by(
                'name_product'
            )
        )

    return render(
        request,
        'core/product_detail.html',
        {
            'product': product,
            'spec_rows': spec_rows,
            'spec_error': spec_error,
            'spec_date_rows': spec_date_rows,
            'spec_date_error': spec_date_error,
            'on_date': on_date_str,
            'route_columns': route_columns,
            'route_table_rows': route_table_rows,
            'route_error': route_error,
            'direct_spec': direct_spec,
            'component_choices': component_choices,
            'nav_active': 'list',
        },
    )


@login_required
@bom_admin_required
@require_http_methods(['GET', 'POST'])
def product_add(request):
    units = UnitMeas.objects.order_by('name_um')
    classes_qs = ProductClass.objects.order_by('name')
    error = None
    if request.method == 'POST':
        try:
            db_functions.add_product(
                request.POST.get('short_name', '').strip(),
                request.POST.get('name', '').strip(),
                (request.POST.get('type_product') or '').strip() or '—',
                (request.POST.get('parameters') or '').strip() or '—',
                int(request.POST['unit_id']),
                int(request.POST['class_id']),
            )
            return redirect('product_list')
        except (ValueError, KeyError, DatabaseError) as exc:
            error = str(exc) or type(exc).__name__
    return render(
        request,
        'core/product_add.html',
        {
            'units': units,
            'classes': classes_qs,
            'error': error,
            'nav_active': 'home',
        },
    )


@login_required
@bom_admin_required
@require_http_methods(['GET', 'POST'])
def product_edit(request, product_id: int):
    product = get_object_or_404(
        Product.objects.select_related('unit', 'product_class'),
        pk=product_id,
    )
    units = UnitMeas.objects.order_by('name_um')
    classes_qs = ProductClass.objects.order_by('name')
    error = None
    if request.method == 'POST':
        try:
            db_functions.update_product(
                product_id,
                request.POST.get('short_name', '').strip(),
                request.POST.get('name', '').strip(),
                (request.POST.get('type_product') or '').strip() or '—',
                (request.POST.get('parameters') or '').strip() or '—',
                int(request.POST['unit_id']),
                int(request.POST['class_id']),
            )
            return redirect('product_detail', product_id=product_id)
        except (ValueError, KeyError, DatabaseError) as exc:
            error = str(exc) or type(exc).__name__
    return render(
        request,
        'core/product_edit.html',
        {
            'product': product,
            'units': units,
            'classes': classes_qs,
            'error': error,
            'nav_active': 'list',
        },
    )


@login_required
@bom_admin_required
@require_http_methods(['GET', 'POST'])
def unit_list(request):
    error = None
    if request.method == 'POST':
        try:
            sn = request.POST.get('short_name', '').strip()
            fn = request.POST.get('name_um', '').strip()
            if not sn or not fn:
                error = 'Заполните краткое и полное наименование.'
            else:
                db_functions.add_unit(sn, fn)
                messages.success(request, f'Единица «{sn}» добавлена.')
                return redirect('unit_list')
        except DatabaseError as exc:
            error = str(exc) or type(exc).__name__
    units = UnitMeas.objects.order_by('name_um')
    return render(
        request,
        'core/unit_list.html',
        {'units': units, 'error': error, 'nav_active': 'ref_units'},
    )


@login_required
@bom_admin_required
@require_http_methods(['GET', 'POST'])
def unit_edit(request, um_id: int):
    unit = get_object_or_404(UnitMeas, pk=um_id)
    error = None
    if request.method == 'POST':
        try:
            sn = request.POST.get('short_name', '').strip()
            fn = request.POST.get('name_um', '').strip()
            if not sn or not fn:
                error = 'Заполните краткое и полное наименование.'
            else:
                db_functions.update_unit(um_id, sn, fn)
                messages.success(request, 'Единица измерения сохранена.')
                return redirect('unit_list')
        except DatabaseError as exc:
            error = str(exc) or type(exc).__name__
    return render(
        request,
        'core/unit_edit.html',
        {'unit': unit, 'error': error, 'nav_active': 'ref_units'},
    )


@login_required
@bom_admin_required
@require_http_methods(['POST'])
def unit_delete(request, um_id: int):
    get_object_or_404(UnitMeas, pk=um_id)
    try:
        msg = db_functions.delete_unit(um_id)
        if _is_pg_ok_message(msg):
            messages.success(request, msg)
        else:
            messages.error(request, msg)
    except DatabaseError as exc:
        messages.error(request, str(exc) or type(exc).__name__)
    return redirect('unit_list')


@login_required
@bom_admin_required
@require_http_methods(['GET', 'POST'])
def class_list(request):
    error = None
    if request.method == 'POST':
        try:
            sn = (request.POST.get('short_name') or '').strip() or None
            fn = request.POST.get('name', '').strip()
            parent_raw = (request.POST.get('parent_id') or '').strip()
            parent_id = int(parent_raw) if parent_raw else None
            if not fn:
                error = 'Укажите наименование класса.'
            else:
                db_functions.add_class(sn or '', fn, parent_id)
                messages.success(request, f'Класс «{fn}» добавлен.')
                return redirect('class_list')
        except (ValueError, DatabaseError) as exc:
            error = str(exc) or type(exc).__name__
    classes = ProductClass.objects.select_related('parent').order_by('name')
    return render(
        request,
        'core/class_list.html',
        {'classes': classes, 'error': error, 'nav_active': 'ref_classes'},
    )


@login_required
@bom_admin_required
@require_http_methods(['GET', 'POST'])
def class_edit(request, class_id: int):
    pc = get_object_or_404(ProductClass.objects.select_related('parent'), pk=class_id)
    other_classes = (
        ProductClass.objects.exclude(pk=class_id).order_by('name')
    )
    error = None
    if request.method == 'POST':
        try:
            name = request.POST.get('name', '').strip()
            short = (request.POST.get('short_name') or '').strip() or ''
            parent_raw = (request.POST.get('parent_id') or '').strip()
            new_parent = int(parent_raw) if parent_raw else None
            if not name:
                error = 'Наименование не может быть пустым.'
            else:
                db_functions.update_class(class_id, name, short)
                old_parent = pc.parent_id
                if old_parent != new_parent:
                    parent_msg = db_functions.change_parent_class(
                        class_id, new_parent
                    )
                    if not _is_pg_ok_message(parent_msg):
                        messages.warning(
                            request,
                            'Наименование обновлено. Родитель не сменён: ' + parent_msg,
                        )
                    else:
                        messages.success(
                            request,
                            'Класс сохранён. ' + (parent_msg or ''),
                        )
                else:
                    messages.success(request, 'Класс сохранён.')
                return redirect('class_list')
        except (ValueError, DatabaseError) as exc:
            error = str(exc) or type(exc).__name__
    return render(
        request,
        'core/class_edit.html',
        {
            'product_class': pc,
            'other_classes': other_classes,
            'error': error,
            'nav_active': 'ref_classes',
        },
    )


@login_required
@bom_admin_required
@require_http_methods(['POST'])
def class_delete(request, class_id: int):
    get_object_or_404(ProductClass, pk=class_id)
    try:
        msg = db_functions.delete_class(class_id)
        if _is_pg_ok_message(msg):
            messages.success(request, msg)
        else:
            messages.error(request, msg)
    except DatabaseError as exc:
        messages.error(request, str(exc) or type(exc).__name__)
    return redirect('class_list')


@login_required
@bom_admin_required
@require_http_methods(['GET', 'POST'])
def product_modify(request):
    bases = Product.objects.filter(base_product_id__isnull=True).order_by('name_product')
    error = None
    if request.method == 'POST':
        try:
            bid = int(request.POST['base_product_id'])
            new_id = db_functions.create_modification(
                bid,
                request.POST.get('new_name', '').strip(),
                request.POST.get('short_name', '').strip(),
            )
            if new_id:
                return redirect('product_detail', product_id=new_id)
            error = 'Процедура не вернула идентификатор нового изделия.'
        except (ValueError, KeyError, DatabaseError) as exc:
            error = str(exc) or type(exc).__name__
    return render(
        request,
        'core/product_modify.html',
        {
            'bases': bases,
            'error': error,
            'nav_active': 'home',
        },
    )


@login_required
@bom_admin_required
@require_http_methods(['GET'])
def bom_user_list(request):
    users = (
        User.objects.all()
        .order_by('username')
        .select_related('profile')
    )
    rows = []
    for u in users:
        try:
            role = u.profile.get_role_display()
            role_code = u.profile.role
        except UserProfile.DoesNotExist:
            role = '—'
            role_code = ''
        rows.append({'user': u, 'role': role, 'role_code': role_code})
    return render(
        request,
        'core/bom_user_list.html',
        {'rows': rows, 'nav_active': 'users'},
    )


@login_required
@bom_admin_required
@require_http_methods(['GET', 'POST'])
def bom_user_create(request):
    if request.method == 'POST':
        form = BomUserCreateForm(request.POST)
        if form.is_valid():
            with transaction.atomic():
                u = User.objects.create_user(
                    username=form.cleaned_data['username'],
                    email='',
                    password=form.cleaned_data['password1'],
                )
                role = form.cleaned_data['role']
                UserProfile.objects.update_or_create(
                    user=u,
                    defaults={'role': role},
                )
            messages.success(
                request,
                f'Пользователь «{u.username}» создан.',
            )
            return redirect('bom_user_list')
    else:
        form = BomUserCreateForm()
    return render(
        request,
        'core/bom_user_create.html',
        {'form': form, 'nav_active': 'users'},
    )
