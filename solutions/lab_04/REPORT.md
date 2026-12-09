# Лабораторная работа №4
---
**Министерство науки и высшего образования Российской Федерации**

**ФЕДЕРАЛЬНОЕ ГОСУДАРСТВЕННОЕ АВТОНОМНОЕ ОБРАЗОВАТЕЛЬНОЕ УЧРЕЖДЕНИЕ ВЫСШЕГО ОБРАЗОВАНИЯ**

**«НАЦИОНАЛЬНЫЙ ИССЛЕДОВАТЕЛЬСКИЙ УНИВЕРСИТЕТ ИТМО»**

**(Университет ИТМО)**

  

Факультет **Прикладной информатики**

  

Образовательная программа **Автоматизация разработки и управления информационными системами**

  

Направление подготовки(специальность) **Инфокоммуникационные технологии и системы связи**

  

  

**ПРАКТИЧЕСКАЯ РАБОТА № 4**

  

**По дисциплине «Введение в ОС Linux»**

  

**Тема:** Подсистема хранения Linux: диски, файловые системы, LVM

  

  

**Выполнил** Лопарев Илья Романович

**Проверил**

**Дата** 08.11.2026

**Санкт-Петербург 2026**

## Цель работы

Освоить подсистему хранения Linux: блочные устройства, разделы, файловые системы, монтирование и автомонтирование, логические тома LVM, снапшоты и восстановление после отказа диска. Доработать bash-скрипт инвентаризации для описания дисковой подсистемы.

## Артефакты выполнения

### Часть 1. Подключение диска и монтирование файловой системы

**Вывод `lsblk` и `blockdev`:**

```
$ lsblk -d -o NAME,SIZE,PHY-SEC,LOG-SEC /dev/sdb
NAME SIZE PHY-SEC LOG-SEC
sdb    2G     512     512

$ sudo blockdev --getss /dev/sdb
512

$ sudo blockdev --getsz /dev/sdb
4194304

```

**Вывод `df -h`:**

```
$ df -h
Filesystem      Size  Used Avail Use% Mounted on
udev            960M     0  960M   0% /dev
tmpfs           196M  684K  195M   1% /run
/dev/sda1        19G  2.8G   15G  16% /
tmpfs           978M     0  978M   0% /dev/shm
tmpfs           5.0M     0  5.0M   0% /run/lock
/dev/sdb1       974M   28K  907M   1% /mnt/disk1

```

### Часть 2. Получение информации и изменение параметров файловой системы

**Параметры корневой ФС из `tune2fs -l`:**

```
Filesystem magic number:  0xEF53
Filesystem state:         clean
Inode count:              1245184
Block count:              4954368
Reserved block count:     247718
Free blocks:              4128940
Free inodes:              1189432
Block size:               4096
Last write time:          Thu Dec  3 14:42:10 2026
Mount count:              6
```

**Вывод `df -i`:**

```
Filesystem      Inodes IUsed   IFree IUse% Mounted on
/dev/sda1      1245184 55752 1189432    5% /
```

**Резерв блоков на `/dev/sdb1` до и после изменения `tune2fs -m 1`:**

```
# До изменения:
Block count:              262144
Reserved block count:     13107

# После команды sudo tune2fs -m 1 /dev/sdb1:
Block count:              262144
Reserved block count:     2621
```

### Часть 3. Изменение размера раздела и файловой системы

**Вывод `fdisk -l /dev/sdb` до и после изменения раздела:**

```
# ДО увеличения:
Disk /dev/sdb: 2 GiB, 2147483648 bytes, 4194304 sectors
Disk model: VBOX HARDDISK
Units: sectors of 1 * 512 = 512 bytes
Sector size (logical/physical): 512 bytes / 512 bytes
Disklabel type: gpt

Device     Start     End Sectors Size Type
/dev/sdb1   2048 2099199 2097152   1G Linux filesystem

# ПОСЛЕ увеличения:
Disk /dev/sdb: 2 GiB, 2147483648 bytes, 4194304 sectors
Disk model: VBOX HARDDISK
Units: sectors of 1 * 512 = 512 bytes
Sector size (logical/physical): 512 bytes / 512 bytes
Disklabel type: gpt

Device     Start     End Sectors Size Type
/dev/sdb1   2048 4194270 4192223   2G Linux filesystem

```

**Вывод `e2fsck -f` и `resize2fs`:**

```
e2fsck 1.47.2 (1-Jan-2025)
Pass 1: Checking inodes, blocks, and sizes
Pass 2: Checking directory structure
Pass 3: Checking directory connectivity
Pass 4: Checking reference counts
Pass 5: Checking group summary information
/dev/sdb1: 12/65536 files (0.0% non-contiguous), 12636/262144 blocks

resize2fs 1.47.2 (1-Jan-2025)
Resizing the filesystem on /dev/sdb1 to 524027 (4k) blocks.
The filesystem on /dev/sdb1 is now 524027 (4k) blocks long.
```

### Часть 4. Логические тома LVM

**Выводы `vgs`, `lvs`, `df -hT` для созданных томов:**

```
  VG   #PV #LV #SN Attr   VSize  VFree
  gr01   2   1   0 wz--n- <3.99g 1016.00m
  gr02   2   1   0 wz--n- <3.99g       0
  gr03   2   1   0 wz--n- <3.99g   <1.98g

  LV                   VG   LSize  Cpy%Sync Devices
  lv_linear            gr01  3.00g          /dev/sdf1(0)
  lv_linear            gr01  3.00g          /dev/sdg1(0)
  lv_stripe            gr02 <3.99g          /dev/sdb1(0),/dev/sdd1(0)
  lv_mirror            gr03  1.00g 100.00   lv_mirror_rimage_0(0),lv_mirror_rimage_1(0)
  [lv_mirror_rimage_0] gr03  1.00g          /dev/sdh1(1)
  [lv_mirror_rimage_1] gr03  1.00g          /dev/sde1(1)
  [lv_mirror_rmeta_0]  gr03  4.00m          /dev/sdh1(0)
  [lv_mirror_rmeta_1]  gr03  4.00m          /dev/sde1(0)

Filesystem                 Type  Size  Used Avail Use% Mounted on
/dev/mapper/gr01-lv_linear ext4  2.9G   24K  2.8G   1% /mnt/vol1
/dev/mapper/gr02-lv_stripe ext4  3.9G   24K  3.7G   1% /mnt/vol2
/dev/mapper/gr03-lv_mirror ext4  974M   24K  907M   1% /mnt/vol3

```

**Состояние `lv_linear` до и после расширения:**

```
# Расширение тома онлайн:
  Volume group "gr01" successfully extended

  Size of logical volume gr01/lv_linear changed from 3.00 GiB (768 extents) to 4.00 GiB (1024 extents).
  Logical volume gr01/lv_linear successfully resized.
resize2fs 1.47.2 (1-Jan-2025)
Filesystem at /dev/mapper/gr01-lv_linear is mounted on /mnt/vol1; on-line resizing required
The filesystem on /dev/mapper/gr01-lv_linear is now 1048576 (4k) blocks long.

# ПОСЛЕ расширения:
Filesystem                 Type  Size  Used Avail Use% Mounted on
/dev/mapper/gr01-lv_linear ext4  3.9G   28K  3.7G   1% /mnt/vol1

```

### Часть 5. Автоматическое монтирование

**Содержимое `/etc/fstab`:**

```
UUID=e2a1da79-3f5b-4908-9a6c-6cd3b76a8b67 /               ext4    errors=remount-ro 0       1
UUID=51c20b86-d875-4f31-bd67-bfa5a230c377 none            swap    sw              0       0
/dev/sr0        /media/cdrom0   udf,iso9660 user,noauto     0       0
/dev/mapper/gr01-lv_linear  /mnt/vol1  ext4  defaults,nofail  0  2
/dev/mapper/gr02-lv_stripe  /mnt/vol2  ext4  defaults,nofail  0  2
/dev/mapper/gr03-lv_mirror  /mnt/vol3  ext4  defaults,nofail  0  2

```

**Вывод `findmnt` после перезагрузки:**

```
TARGET    SOURCE                     FSTYPE OPTIONS
/mnt/vol1 /dev/mapper/gr01-lv_linear ext4   rw,relatime
/mnt/vol2 /dev/mapper/gr02-lv_stripe ext4   rw,relatime,stripe=32
/mnt/vol3 /dev/mapper/gr03-lv_mirror ext4   rw,relatime

```

### Часть 6. Отказоустойчивость и снапшоты

**Сценарий А. Последовательность команд восстановления зеркала:**

```
sudo pvs
sudo vgs
sudo lvs -a -o+devices gr03
sudo vgchange -ay --activationmode degraded gr03
sudo mount /dev/gr03/lv_mirror /mnt/vol3
cat /mnt/vol3/file.txt
echo "label: gpt" | sudo sfdisk /dev/sdh
echo ",,V" | sudo sfdisk /dev/sdh
sudo pvcreate /dev/sdh1
sudo vgextend gr03 /dev/sdh1
sudo lvconvert --repair -y gr03/lv_mirror
sudo vgreduce --removemissing gr03
sudo lvs -a -o name,copy_percent,devices gr03

```

**Сценарий Б. Команды работы со снапшотом и сравнение файлов:**

```
sudo lvcreate -s -n snap1 -L 900M /dev/gr01/lv_linear
sudo mkdir -p /mnt/snap
sudo mount -o ro /dev/gr01/snap1 /mnt/snap
wc -l /mnt/snap/live.txt /mnt/vol1/live.txt
diff -u /mnt/snap/live.txt /mnt/vol1/live.txt
sudo umount /mnt/snap
sudo lvremove -y /dev/gr01/snap1

```

**Результат сравнения `wc -l` и `diff`:**

```
  206 /mnt/snap/live.txt
  219 /mnt/vol1/live.txt
  425 итого

--- /mnt/snap/live.txt  2026-12-04 00:26:57.306556703 +0300
+++ /mnt/vol1/live.txt  2026-12-04 00:27:36.671534603 +0300
@@ -204,3 +204,16 @@
 Пт 04 дек 2026 00:26:51 MSK
 Пт 04 дек 2026 00:26:54 MSK
 Пт 04 дек 2026 00:26:57 MSK
+Пт 04 дек 2026 00:27:00 MSK
+Пт 04 дек 2026 00:27:03 MSK
+Пт 04 дек 2026 00:27:06 MSK
+Пт 04 дек 2026 00:27:09 MSK
+Пт 04 дек 2026 00:27:12 MSK
+Пт 04 дек 2026 00:27:15 MSK
+Пт 04 дек 2026 00:27:18 MSK
+Пт 04 дек 2026 00:27:21 MSK
+Пт 04 дек 2026 00:27:24 MSK
+Пт 04 дек 2026 00:27:27 MSK
+Пт 04 дек 2026 00:27:30 MSK
+Пт 04 дек 2026 00:27:33 MSK
+Пт 04 дек 2026 00:27:36 MSK

```

**Сгенерированный отчёт на ВМ с LVM:**

```
...

===== LVM =====
[Физические тома (PV)]
PV                 VG             РАЗМЕР СВОБОДНО
/dev/sdc1          gr01           <2.00g       0
/dev/sdd1          gr01           <2.00g       1016.00m
/dev/sde1          gr02           <2.00g       0
/dev/sdf1          gr02           <2.00g       0
/dev/sdg1          gr03           <2.00g       1016.00m
/dev/sdh1          gr03           <2.00g       1016.00m

[Группы томов (VG)]
VG             PVs    LVs    РАЗМЕР СВОБОДНО
gr01           2      1      3.99g        1016.00m
gr02           2      1      3.99g        0
gr03           2      1      3.99g        1.98g

[Логические тома (LV) и устройства]
LV                       VG           РАЗМЕР ТИП     УСТРОЙСТВА
lv_linear                gr01         3.00g      linear     /dev/sdc1(0)
lv_linear                gr01         3.00g      linear     /dev/sdd1(0)
lv_stripe                gr02         3.99g      striped    /dev/sde1(0),/dev/sdf1(0)
lv_mirror                gr03         1.00g      raid1      lv_mirror_rimage_0(0),lv_mirror_rimage_1(0)
[lv_mirror_rimage_0]     gr03         1.00g      linear     /dev/sdg1(1)
[lv_mirror_rimage_1]     gr03         1.00g      linear     /dev/sdh1(1)
[lv_mirror_rmeta_0]      gr03         4.00m      linear     /dev/sdg1(0)
[lv_mirror_rmeta_1]      gr03         4.00m      linear     /dev/sdh1(0)
```

**Сгенерированный отчёт на ВМ без LVM:**

```
...

===== LVM =====
LVM не используется
```

**Содержимое лога `PASSPORT/log/report.log`:**

```
Script was started Вт 24 ноя 2026 22:53:58 MSK, v3, report='PASSPORT/inventory.txt', 'Запущено от root'
Script was started Вт 24 ноя 2026 22:54:40 MSK, v3, report='PASSPORT/inventory.txt', 'Запущено от root'
Script was started Пн 07 дек 2026 02:39:29 MSK, v5, report='PASSPORT/inventory.txt', 'Запущено от root'
Script was started Вт 08 дек 2026 23:22:35 MSK, v4, report='PASSPORT/inventory.txt', 'Запущено от root'
Script was started Вт 08 дек 2026 23:29:20 MSK, v4, report='PASSPORT/inventory.txt', 'Запущено от root'
Script was started Вт 08 дек 2026 23:31:31 MSK, v5, report='PASSPORT/inventory_nolvm.txt', 'Запущено от root'
```

### Вопросы и задания

1.inode - индексный дескриптор, структура файловой системы, которая хранит метаданные об объекте ФС и данные о его располажении на диске. В ext4 в нем хранится: тип файла, права доступа, id пользователя и группы владельца, размер файла в байтах, время последнего доступа, изменения содержимого, изменения содержимого inode, время создания файла, количество жестких ссылок, количество выделенных блоков, информация о расположении данных файла, дополнительные флаги файла, указатель на блок расширенных атрибутов, контрольная сумма.

2.Блок файловой системы - единица размещения информации или метаданных на диске, а сектор диска - единица адресации на уровне физического накопителя.

3.Мы увеличили раздел путем его пересоздания с большим размером без очистки сигнатуры файловой системы внутри. Для этого я использовал fdisk и resize2fs. Сначала я удалил существующий раздел, а затем создал новый раздел большего размера, после этого я изменил размер файловой системы внутри раздела. Порядок важен, так как мы не можем увеличить размер файловой системы до увеличения раздела, так как она существует в пределах раздела.

4.Нужно указывать UUID или имя LVM тома, так как это постоянные идентификаторы и они не меняются при изменении дисков в системе, а стандартные пути /dev/sdX могут менятся при изменении устройств системы. UUID и названия LVM томов не меняются, поэтому монтирования не будут завершаться ошибкой при изменении дисков в системе. Опция nofail нужна чтобы ошибка в монтировании с этой опцией не преводила к остановке загрузки.

5.В линейном томе блоки тома записываются на физические устройства последовательно - сначала на первое, потом на второе и так далее, в чередующемся томе блоки записываются поочередно на некоторое количество физических устройств которые указываются при создании тома. В зеркальном томе блоки логического тома записываются одновременно на несколько физических устройств. Это обеспечивает избыточность. При отказе одного диска на последовательном и чередующемся томе данные будут потеряны, зеркальный можно будет поднять в аварийном режиме и восстановить все данные.

6.Это невозможно с одним диском и одним разделом, так как раздел не сможет сохранять чередование для двух дисках на трех дисках, а вот если добавлять два диска, то правило чередования продолжит работать и раздел станет как-бы гибридным, когда на первых двух закончится место, он перейдет на следующие два раздела.

7.Это происходит из-за того, что LVM предоставляет дополнительный уровень абстракции между физическими дисками и файловыми системами, что позволяет менять размер логических разделов и соответственно файловых систем без изменения таблицы разделов диска. А при изменении смонтированной напрямую файловой системы при изменении раздела ядро должно изменить записи в таблице разделов, а блочное устройство может быть занято монтированием и поэтому ядро отказывается обновлять информацию о разделах и монтировании.

8.Так как снапшот это хранение первоначальных значений участков данных которые изменились после хранения снапшота, выделив 1ГБ мы даем место на изменения 1ГБ данных на изначальном томе. Если снапшот заполнится он станет недействительным, так как больше не сможет поддерживать хранение всех измененных блоков.

9.Отличались, так как в снапшоте сохранилось изначальное состояние файла при снятии снапшота, а в оригинал продолжалась запись текущего времени.

10.Зеркало не заменяет резервное копирование, потому что оно копирует и удаления данных, ошибки в них и вредоносные данные, то есть например при шифровании данных или их удалении это изменение будет распространено на все диски зеркала. А резервное копирование сохраняет данные отдельно и их можно восстановить.

11.Скрипт сначала проверяет наличие команд lvm, а затем выполняет их и записывает результат во временный файл, если после сканирования всех типов сущностей lvm файл пуст, значит lvm не используется.

12.LVM позволяет более гибко выделять место под хранение, а также позволяет хранить на одном физическом разделе не только данные RAID, но и другие логические разделы. Поэтому LVM можно использовать для детальной настройки распределения места в PV, а также создания снапшотов, а mdadm для простого объединения разделов дисков в RAID массивы без тонкого управления местом и снапшотов. На практике используют LVM поверх массива созданного mdadm.