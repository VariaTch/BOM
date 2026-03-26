from django.contrib.auth import get_user_model
from django.core.management.base import BaseCommand, CommandError

from core.models import UserProfile

User = get_user_model()


class Command(BaseCommand):
    help = 'Назначить роль BOM пользователю: admin или user (создаёт профиль при отсутствии).'

    def add_arguments(self, parser):
        parser.add_argument('username', type=str)
        parser.add_argument(
            'role',
            type=str,
            choices=['admin', 'user'],
            help='Роль в приложении',
        )

    def handle(self, *args, **options):
        username = options['username']
        role = options['role']
        try:
            u = User.objects.get(username=username)
        except User.DoesNotExist as exc:
            raise CommandError(f'Пользователь «{username}» не найден.') from exc
        profile, _ = UserProfile.objects.get_or_create(
            user=u,
            defaults={'role': UserProfile.Role.USER},
        )
        profile.role = (
            UserProfile.Role.ADMIN if role == 'admin' else UserProfile.Role.USER
        )
        profile.save()
        self.stdout.write(
            self.style.SUCCESS(
                f'{username}: роль «{profile.get_role_display()}» ({profile.role}).'
            )
        )
