from django.conf import settings
from django.contrib.auth import views as auth_views
from django.urls import path

from core.views import (
    BomLoginView,
    bom_user_create,
    bom_user_list,
    class_delete,
    class_edit,
    class_list,
    first_run_setup,
    home,
    product_add,
    product_detail,
    product_edit,
    product_list,
    product_modify,
    unit_delete,
    unit_edit,
    unit_list,
)

urlpatterns = [
    path('setup/', first_run_setup, name='first_run_setup'),
    path(
        'login/',
        BomLoginView.as_view(),
        name='login',
    ),
    path(
        'logout/',
        auth_views.LogoutView.as_view(next_page='/login/'),
        name='logout',
    ),
    path('', home, name='home'),
    path('users/', bom_user_list, name='bom_user_list'),
    path('users/add/', bom_user_create, name='bom_user_create'),
    path('products/', product_list, name='product_list'),
    path('products/add/', product_add, name='product_add'),
    path('products/modify/', product_modify, name='product_modify'),
    path('products/<int:product_id>/edit/', product_edit, name='product_edit'),
    path('products/<int:product_id>/', product_detail, name='product_detail'),
    path('reference/units/', unit_list, name='unit_list'),
    path('reference/units/<int:um_id>/edit/', unit_edit, name='unit_edit'),
    path('reference/units/<int:um_id>/delete/', unit_delete, name='unit_delete'),
    path('reference/classes/', class_list, name='class_list'),
    path('reference/classes/<int:class_id>/edit/', class_edit, name='class_edit'),
    path('reference/classes/<int:class_id>/delete/', class_delete, name='class_delete'),
]

if settings.DEBUG:
    from django.contrib.staticfiles.urls import staticfiles_urlpatterns

    urlpatterns += staticfiles_urlpatterns()
