from django.conf import settings
from django.db import models


class UserProfile(models.Model):
    """Роль пользователя в приложении BOM (отдельно от django.contrib.auth)."""

    class Role(models.TextChoices):
        ADMIN = 'admin', 'Администратор'
        USER = 'user', 'Пользователь'

    user = models.OneToOneField(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name='profile',
    )
    role = models.CharField(
        max_length=16,
        choices=Role.choices,
        default=Role.USER,
    )

    class Meta:
        db_table = 'bom_user_profile'
        verbose_name = 'Профиль BOM'
        verbose_name_plural = 'Профили BOM'

    def __str__(self) -> str:
        return f'{self.user.username} ({self.get_role_display()})'


class UnitMeas(models.Model):
    um_id = models.AutoField(primary_key=True)
    short_name_um = models.TextField()
    name_um = models.TextField()

    class Meta:
        db_table = 'UNIT_MEAS'
        managed = False


class ProductClass(models.Model):
    class_id = models.AutoField(primary_key=True)
    short_name = models.CharField(max_length=50, null=True, blank=True)
    name = models.CharField(max_length=255, null=True, blank=True)
    parent = models.ForeignKey(
        'self',
        on_delete=models.CASCADE,
        db_column='parent_id',
        null=True,
        blank=True,
        related_name='children',
    )

    class Meta:
        db_table = 'PRODUCT_CLASS'
        managed = False


class Product(models.Model):
    product_id = models.AutoField(primary_key=True)
    short_name_product = models.TextField()
    name_product = models.TextField()
    type_product = models.TextField(null=True, blank=True)
    parameters = models.TextField(null=True, blank=True)
    unit = models.ForeignKey(
        UnitMeas,
        on_delete=models.CASCADE,
        db_column='unit_id',
        related_name='products',
    )
    product_class = models.ForeignKey(
        ProductClass,
        on_delete=models.CASCADE,
        db_column='class_id',
        related_name='products',
    )
    flag = models.IntegerField(default=0)
    u = models.IntegerField(default=0)
    base_product = models.ForeignKey(
        'self',
        on_delete=models.SET_NULL,
        db_column='base_product_id',
        null=True,
        blank=True,
        related_name='modifications',
    )

    class Meta:
        db_table = 'PRODUCT'
        managed = False


class ProductSpec(models.Model):
    spec_id = models.AutoField(primary_key=True)
    product = models.ForeignKey(
        Product,
        on_delete=models.CASCADE,
        db_column='product_id',
        related_name='spec_positions',
    )
    component = models.ForeignKey(
        Product,
        on_delete=models.CASCADE,
        db_column='component_id',
        related_name='as_component_in_specs',
    )
    quantity = models.DecimalField(max_digits=12, decimal_places=3)
    flag = models.IntegerField(default=0)
    valid_from = models.DateField(null=True, blank=True)
    valid_to = models.DateField(null=True, blank=True)
    is_base = models.BooleanField(default=True)

    class Meta:
        db_table = 'PRODUCT_SPEC'
        managed = False


class Shd(models.Model):
    """Субъект хозяйственной деятельности (таблица SHD)."""

    shd_id = models.AutoField(primary_key=True)
    short_name_shd = models.TextField(null=True, blank=True)
    name_shd = models.TextField(null=True, blank=True)
    parent_shd = models.ForeignKey(
        'self',
        on_delete=models.CASCADE,
        db_column='parent_shd',
        null=True,
        blank=True,
        related_name='children_shd',
    )
    product_class = models.ForeignKey(
        ProductClass,
        on_delete=models.CASCADE,
        db_column='class_id',
        null=True,
        blank=True,
        related_name='shd_nodes',
    )

    class Meta:
        db_table = 'SHD'
        managed = False


class Grc(models.Model):
    """Групповой рабочий центр (таблица GRC)."""

    grc_id = models.AutoField(primary_key=True)
    short_name_grc = models.TextField(null=True, blank=True)
    name_grc = models.TextField(null=True, blank=True)
    product_class = models.ForeignKey(
        ProductClass,
        on_delete=models.CASCADE,
        db_column='class_id',
        null=True,
        blank=True,
        related_name='grc_list',
    )
    shd = models.ForeignKey(
        Shd,
        on_delete=models.CASCADE,
        db_column='shd_id',
        null=True,
        blank=True,
        related_name='grc_list',
    )

    class Meta:
        db_table = 'GRC'
        managed = False


class BomEnum(models.Model):
    """Перечисление (таблица \"ENUM\")."""

    enum_id = models.AutoField(primary_key=True)
    name_enum = models.TextField()

    class Meta:
        db_table = 'ENUM'
        managed = False


class EnumVal(models.Model):
    """Значение перечисления (ENUM_VAL)."""

    val_id = models.AutoField(primary_key=True)
    name_val = models.TextField()
    enum = models.ForeignKey(
        BomEnum,
        on_delete=models.CASCADE,
        db_column='enum_id',
        related_name='values',
    )

    class Meta:
        db_table = 'ENUM_VAL'
        managed = False


class ProductOperation(models.Model):
    """Строка технологического маршрута (PRODUCT_OPERATION)."""

    id_to = models.AutoField(primary_key=True)
    for_product = models.ForeignKey(
        Product,
        on_delete=models.CASCADE,
        db_column='for_product',
        related_name='operations',
    )
    num = models.IntegerField(null=True, blank=True)
    class_to = models.ForeignKey(
        ProductClass,
        on_delete=models.SET_NULL,
        db_column='class_to',
        null=True,
        blank=True,
        related_name='+',
    )
    class_prof = models.ForeignKey(
        ProductClass,
        on_delete=models.SET_NULL,
        db_column='class_prof',
        null=True,
        blank=True,
        related_name='+',
    )
    kval = models.ForeignKey(
        EnumVal,
        on_delete=models.SET_NULL,
        db_column='kval',
        null=True,
        blank=True,
        related_name='+',
    )
    grc = models.ForeignKey(
        Grc,
        on_delete=models.SET_NULL,
        db_column='grc_id',
        null=True,
        blank=True,
        related_name='operations',
    )
    t_pz = models.FloatField(null=True, blank=True)
    t_st = models.FloatField(null=True, blank=True)

    class Meta:
        db_table = 'PRODUCT_OPERATION'
        managed = False
