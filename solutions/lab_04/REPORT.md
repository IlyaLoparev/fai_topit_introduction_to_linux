 Лабораторная работа №4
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
$ lsblk -d -o NAME,SIZE,PHY-SEC,LOG-SEC /dev/vdb
NAME SIZE PHY-SEC LOG-SEC
vdb    2G     512     512

$ sudo blockdev --getss /dev/sdb
512

$ sudo blockdev --getsz /dev/sdb
4194304

```

**Вывод `df -h`:**

```
$ df -h
Filesystem                         Size  Used Avail Use% Mounted on
tmpfs                              1,1G  4,8M  1,1G   1% /run
/dev/mapper/ubuntu--vg-ubuntu--lv   37G  9,2G   26G  27% /
tmpfs                              2,7G   12K  2,7G   1% /dev/shm
efivarfs                           256K   25K  232K  10% /sys/firmware/efi/efivars
none                               1,0M     0  1,0M   0% /run/credentials/systemd-journald.service
tmpfs                              2,7G  8,0K  2,7G   1% /tmp
none                               1,0M     0  1,0M   0% /run/credentials/systemd-resolved.service
/dev/mapper/gr03-lv_mirror         974M  284K  906M   1% /mnt/vol3
/dev/vda2                          2,0G  243M  1,6G  14% /boot
/dev/mapper/gr01-lv_linear         3,9G  800K  3,7G   1% /mnt/vol1
/dev/mapper/gr02-lv_stripe         3,9G  1,1M  3,7G   1% /mnt/vol2
/dev/vda1                          1,1G  6,6M  1,1G   1% /boot/efi
none                               1,0M     0  1,0M   0% /run/credentials/systemd-networkd.service
none                               1,0M     0  1,0M   0% /run/credentials/serial-getty@ttyAMA0.service
tmpfs                              539M   60K  539M   1% /run/user/60578
tmpfs                              539M   52K  539M   1% /run/user/1000

```

### Часть 2. Получение информации и изменение параметров файловой системы

**Параметры корневой ФС из `tune2fs -l`:**

```
Filesystem magic number:  0xEF53
Filesystem state:         clean
Inode count:              2420096
Block count:              9684992
Reserved block count:     415869
Free blocks:              7106990
Free inodes:              2165800
Block size:               4096
Last write time:          Sun Dec  6 14:42:10 2026
Mount count:              38
```

**Вывод `df -i`:**

```
Filesystem                             Inodes   IUsed   IFree     IUse% Mounted on
/dev/mapper/ubuntu--vg-ubuntu--lv      2420096 254297   2165799    11%   /
```

**Резерв блоков на `/dev/vdb1` до и после изменения `tune2fs -m 1`:**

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
Disk /dev/vdb: 2 GiB, 2147483648 bytes, 4194304 sectors
Units: sectors of 1 * 512 = 512 bytes
Sector size (logical/physical): 512 bytes / 512 bytes
I/O size (minimal/optimal): 512 bytes / 512 bytes
Disklabel type: gpt

Device     Start     End Sectors Size Type
/dev/sdb1   2048 2099199 2097152   1G Linux filesystem

# ПОСЛЕ увеличения:
Disk /dev/vdb: 2 GiB, 2147483648 bytes, 4194304 sectors
Units: sectors of 1 * 512 = 512 bytes
Sector size (logical/physical): 512 bytes / 512 bytes
I/O size (minimal/optimal): 512 bytes / 512 bytes
Disklabel type: gpt

Device     Start     End Sectors Size Type
/dev/vdb1   2048 4192255 4192223   2G Linux filesystem

```

**Вывод `e2fsck -f` и `resize2fs`:**

```
e2fsck 1.47.2 (1-Jan-2025)
Pass 1: Checking inodes, blocks, and sizes
Pass 2: Checking directory structure
Pass 3: Checking directory connectivity
Pass 4: Checking reference counts
Pass 5: Checking group summary information
/dev/vdb1: clean, 13/65536 files (0.0% non-contiguous), 13020/262144 blocks

resize2fs 1.47.2 (1-Jan-2025)
Resizing the filesystem on /dev/vdb1 to 524027 (4k) blocks.
The filesystem on /dev/vdb1 is now 524027 (4k) blocks long.
```

### Часть 4. Логические тома LVM

**Выводы `vgs`, `lvs`, `df -hT` для созданных томов:**

```
  VG        #PV #LV #SN Attr   VSize   VFree 
  gr01        3   1   0 wz--n-  <5,99g <1,99g
  gr02        2   1   0 wz--n-   3,99g     0 
  gr03        2   1   0 wz--n-   3,99g  1,98g
  ubuntu-vg   1   1   0 wz--n- <36,95g     0 

  LV        VG         Attr       LSize   Pool Origin Data%  Meta%  Move Log Cpy%Sync Convert
  lv_linear gr01      -wi-ao----   4,00g                                                    
  lv_stripe gr02      -wi-ao----   3,99g                                                    
  lv_mirror gr03      rwi-aor---   1,00g                                     100,00          
  ubuntu-lv ubuntu-vg -wi-ao---- <36,95g 

Filesystem                 Type  Size  Used Avail Use% Mounted on
/dev/mapper/gr01-lv_linear ext4  3,9G  800K  3,7G   1% /mnt/vol1
/dev/mapper/gr02-lv_stripe ext4  3,9G  1,1M  3,7G   1% /mnt/vol2
/dev/mapper/gr03-lv_mirror ext4  974M  284K  906M   1% /mnt/vol3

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
/dev/disk/by-id/dm-uuid-LVM-rjZdXFhJoPQkko4ppdIe7GOnSpQwbq5G4ALI1TmlnSSl4OqG2ICYILLO4zpueenz / ext4 defaults 0 1
/dev/disk/by-uuid/2e274aab-d21b-4763-b2c4-98b2d1b81336 /boot ext4 defaults 0 1
/dev/disk/by-uuid/723A-73FA /boot/efi vfat defaults 0 1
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
18  echo "Данные до аварии" > /mnt/vol3/mirror.txt
19  date >> /mnt/vol3/mirror.txt
20  sync
21  cat /mnt/vol3/mirror.txt
22  lvs -a -o name,copy_percent,devices gr03
23  pvs -o pv_name,vg_name,pv_uuid
24  findmnt /mnt/vol3
25  findmnt | grep -E 'vol[12]'
26  lsblk
27  journalctl -b | grep gr03
28  dmesg
29  dmesg | grep -iE 'lvm|device-mapper|raid|vd[a-z]'
30  pvs
31  vgs
32  lvs -a -o+devices
33  vgchange -ay --activationmode degraded gr03
34  mkdir -p /mnt/vol3
35  mount /dev/gr03/lv_mirror mnt/vol3
36  mount /dev/gr03/lv_mirror /mnt/vol3
37  cat /mnt/vol3/mirror.txt
38  lvs -a -o name,attr,copy_percent,devices gr03
39  lsblk -d -O NAME,SIZE
40  lsblk -d -o NAME,SIZE
41  lsblk /dev/vdi
42  fdisk /dev/vdi
43  udevadm settle

```

**Сценарий Б. Команды работы со снапшотом и сравнение файлов:**

```
52  vgs gr01
53  lvcreate -s -n snap1 -L 1G /dev/gr01/lv_linear
54  lvs -a gr01
55  mkdir -p /mnt/snap
56  mount -o ro /dev/gr01/snap1 /mnt/snap
57  findmnt /mnt/snap
58  ls -l /mnt/snap
59  wc -l /mnt/snap/live.txt /mnt/vol1/live.txt
60  diff /mnt/snap/live.txt /mnt/vol1/live.txt
61  tail -n 3 /mnt/snap/live.txt
62  tail -n 3 /mnt/vol1/live.txt
63  tail -n 3 /mnt/snap/live.txt
64  tail -n 3 /mnt/vol1/live.txt
65  lvs gr01
66  unmount /mnt/snap
67  umount /mnt/snap
68  lvremove -y gr01/snap1
69  lvs -a gr01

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

==========Info about Диски==========
NAME | SIZE | SECTOR_BYTES | SECTORS(512B) | MODEL
vda |   40G | 512 | 83886080 | -
vdb |    2G | 512 | 4194304 | -
vdc |    2G | 512 | 4194304 | -
vdd |    2G | 512 | 4194304 | -
vde |    2G | 512 | 4194304 | -
vdf |    2G | 512 | 4194304 | -
vdg |    2G | 512 | 4194304 | -
vdh |    2G | 512 | 4194304 | -
vdi |    2G | 512 | 4194304 | -

==========Info about Разделы==========
PARTITION | DISK | SIZE | PTTYPE | PARTUUID
— | vda | — | gpt | —
— | vdb | — | gpt | —
— | vdc | — | gpt | —
— | vdd | — | gpt | —
— | vde | — | gpt | —
— | vdf | — | gpt | —
— | vdg | — | gpt | —
— | vdh | — | gpt | —
— | vdi | — | gpt | —

==========Info about Файловые системы==========
DEVICE | FSTYPE | UUID | LABEL | SIZE | USED | USE%

==========Info about Точки монтирования==========
SOURCE | TARGET | FSTYPE | OPTIONS
/dev/mapper/ubuntu--vg-ubuntu--lv | / | ext4 | rw,relatime
/dev/mapper/gr03-lv_mirror | /mnt/vol3 | ext4 | rw,relatime
/dev/vda2 | /boot | ext4 | rw,relatime
/dev/mapper/gr01-lv_linear | /mnt/vol1 | ext4 | rw,relatime
/dev/mapper/gr02-lv_stripe | /mnt/vol2 | ext4 | rw,relatime,stripe=32
/dev/vda1 | /boot/efi | vfat | rw,relatime,fmask=0022,dmask=0022,codepage=437,iocharset=iso8859-1,shortname=mixed,errors=remount-ro

==========Info about Сверка /etc/fstab==========
STATUS | FSTAB_DEVICE | MOUNTPOINT | NOTE
OK | /dev/disk/by-id/dm-uuid-LVM-rjZdXFhJoPQkko4ppdIe7GOnSpQwbq5G4ALI1TmlnSSl4OqG2ICYILLO4zpueenz | / | смонтировано
OK | /dev/disk/by-uuid/2e274aab-d21b-4763-b2c4-98b2d1b81336 | /boot | смонтировано
OK | /dev/disk/by-uuid/723A-73FA | /boot/efi | смонтировано
OK | /dev/mapper/gr01-lv_linear | /mnt/vol1 | смонтировано
OK | /dev/mapper/gr02-lv_stripe | /mnt/vol2 | смонтировано
OK | /dev/mapper/gr03-lv_mirror | /mnt/vol3 | смонтировано

==========Info about LVM==========
--- Физические тома (PV) ---
  PV | VG | PSize | PFree
  /dev/vda3 | ubuntu-vg | <36.95g | 0 
  /dev/vdc1 | gr01 | <2.00g | 0 
  /dev/vdd1 | gr01 | <2.00g | 0 
  /dev/vde1 | gr02 | <2.00g | 0 
  /dev/vdf1 | gr02 | <2.00g | 0 
  /dev/vdg1 | gr03 | <2.00g | 1016.00m
  /dev/vdh1 | gr01 | <2.00g | <1.99g
  /dev/vdi1 | gr03 | <2.00g | 1016.00m

--- Группы томов (VG) ---
  VG | #PV | #LV | VSize | VFree | Ext
  gr01 | 3 | 1 | <5.99g | <1.99g | 4.00m
  gr02 | 2 | 1 | 3.99g | 0  | 4.00m
  gr03 | 2 | 1 | 3.99g | 1.98g | 4.00m
  ubuntu-vg | 1 | 1 | <36.95g | 0  | 4.00m

--- Логические тома (LV) ---
  LV | VG | LSize | Attr
  lv_linear | gr01 | 4.00g | -wi-ao----
  lv_stripe | gr02 | 3.99g | -wi-ao----
  lv_mirror | gr03 | 1.00g | rwi-aor---
  ubuntu-lv | ubuntu-vg | <36.95g | -wi-ao----

--- Тип отображения и устройства (lvs -a) ---
  LV | VG | Type | #Str | Cpy%Sync | Devices
  lv_linear | gr01 | linear | 1 |  | /dev/vdc1(0)
  lv_linear | gr01 | linear | 1 |  | /dev/vdd1(0)
  lv_linear | gr01 | linear | 1 |  | /dev/vdh1(0)
  lv_stripe | gr02 | striped | 2 |  | /dev/vde1(0),/dev/vdf1(0)
  lv_mirror | gr03 | raid1 | 2 | 100.00 | lv_mirror_rimage_0(0),lv_mirror_rimage_1(0)
  [lv_mirror_rimage_0] | gr03 | linear | 1 |  | /dev/vdg1(1)
  [lv_mirror_rimage_1] | gr03 | linear | 1 |  | /dev/vdi1(1)
  [lv_mirror_rmeta_0] | gr03 | linear | 1 |  | /dev/vdg1(0)
  [lv_mirror_rmeta_1] | gr03 | linear | 1 |  | /dev/vdi1(0)
  ubuntu-lv | ubuntu-vg | linear | 1 |  | /dev/vda3(0)
```

**Сгенерированный отчёт на ВМ без LVM:**

```
...

===== LVM =====
LVM не используется
```

**Содержимое лога `PASSPORT/log/report.log`:**

```
Script was running 2026-11-24 23:43:08, report version: v3, run mode: sudo: l1mb0, report file: /root/PASSPORT/inventory.txt
Script was running 2026-12-07 20:26:04, report version: v4, run mode: sudo: l1mb0, report file: /root/PASSPORT/inventory.txt
Script was running 2026-12-07 21:13:12, report version: v3, run mode: sudo: l1mb0, report file: /root/PASSPORT/inventory.txt
Script was running 2026-12-09 09:58:46, report version: v4, run mode: sudo: l1mb0, report file: /root/PASSPORT/inventory.txt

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