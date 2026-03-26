from functools import wraps

from django.shortcuts import redirect, render
from django.urls import reverse

from .models import UserProfile


def user_is_bom_admin(user) -> bool:
    if not user.is_authenticated:
        return False
    if getattr(user, 'is_superuser', False):
        return True
    try:
        return user.profile.role == UserProfile.Role.ADMIN
    except UserProfile.DoesNotExist:
        return False


def bom_admin_required(view_func):
    """Только администратор (роль или superuser). Иначе 403."""

    @wraps(view_func)
    def _wrapped(request, *args, **kwargs):
        if not request.user.is_authenticated:
            login_url = reverse('login')
            return redirect(f'{login_url}?next={request.path}')
        if not user_is_bom_admin(request.user):
            return render(request, 'core/403.html', status=403)
        return view_func(request, *args, **kwargs)

    return _wrapped
