# Generated manually: only managed UserProfile + backfill for existing users.

from django.conf import settings
from django.db import migrations, models
import django.db.models.deletion


def create_profiles_for_existing_users(apps, schema_editor):
    User = apps.get_model('auth', 'User')
    UserProfile = apps.get_model('core', 'UserProfile')
    for u in User.objects.all():
        UserProfile.objects.get_or_create(
            user=u,
            defaults={
                'role': 'admin' if u.is_superuser else 'user',
            },
        )


def noop_reverse(apps, schema_editor):
    pass


class Migration(migrations.Migration):

    initial = True

    dependencies = [
        migrations.swappable_dependency(settings.AUTH_USER_MODEL),
    ]

    operations = [
        migrations.CreateModel(
            name='UserProfile',
            fields=[
                ('id', models.BigAutoField(auto_created=True, primary_key=True, serialize=False, verbose_name='ID')),
                (
                    'role',
                    models.CharField(
                        choices=[('admin', 'Администратор'), ('user', 'Пользователь')],
                        default='user',
                        max_length=16,
                    ),
                ),
                (
                    'user',
                    models.OneToOneField(
                        on_delete=django.db.models.deletion.CASCADE,
                        related_name='profile',
                        to=settings.AUTH_USER_MODEL,
                    ),
                ),
            ],
            options={
                'verbose_name': 'Профиль BOM',
                'verbose_name_plural': 'Профили BOM',
                'db_table': 'bom_user_profile',
            },
        ),
        migrations.RunPython(create_profiles_for_existing_users, noop_reverse),
    ]
