from .models import UserProfile


def bom_roles(request):
    u = request.user
    if not u.is_authenticated:
        return {'bom_is_admin': False, 'bom_role_label': ''}
    admin = bool(getattr(u, 'is_superuser', False))
    try:
        if u.profile.role == UserProfile.Role.ADMIN:
            admin = True
    except UserProfile.DoesNotExist:
        pass
    return {
        'bom_is_admin': admin,
        'bom_role_label': 'Администратор' if admin else 'Пользователь',
    }
