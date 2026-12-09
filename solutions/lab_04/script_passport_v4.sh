#!/bin/bash

Tmp_dir="$HOME/PASSPORT/tmp"
Report_file="$HOME/PASSPORT/inventory.txt"
Log_file="$HOME/PASSPORT/log/report.log"
Run_mode=""
SUDO=""

pars_args(){
	while [ $# -gt 0 ]; do
		case "$1" in
			-o|--output)
				if [ $# -lt 2 ]; then
					die "Ключу $1 нужен  аргумент(путь)"
				fi
				Report_file="$2"
				shift 2
				;;
			-h|--help)
			 	usage
			 	exit 0
			 	;;
			*) usage >&2; die "Неверно введен первый аргумент" ;;
		esac
	done
}



die() {
	echo "Error $1" >&2
	exit "${2:-1}"
}

usage() {
        cat <<EOF
Использование: $0 [-o ФАЙЛ] [-h]
  -o ФАЙЛ   куда записать отчёт (по умолчанию: $Report_file)
  -h        показать эту справку

Скрипт нужно запускать от root или от пользователя из группы sudo:
для чтения /etc/shadow, chage -l, dmidecode  и sshd -T нужны права администратора.
EOF
}

check_privileges() {
	if [ "$EUID" -eq 0 ]; then
		if [ -n "$SUDO_USER" ]; then
			Run_mode="sudo: $SUDO_USER"
		else
			Run_mode="root"
		fi
	elif sudo -n true 2>/dev/null; then
		Run_mode="sudo: $(whoami)"
		SUDO="sudo"
	else
		die "Скрипт запущен не от root или sudo!" 1
	fi
}

check_tool(){
	if [ $# -ne 1 ]; then
		echo "Введите только название утилиты"
		return 1
	fi

	local tool="$1"
	if command -v "$tool" >/dev/null 2>&1; then
		echo "Утилита уже есть" >&2
		return 0
	fi

	local package
	# -F: шаблон как обычная строка. -x: точное совпадение. Не смог скачать apt-file(поэтому как есть)))
	package=$(apt-cache pkgnames "$tool" | grep -Fx "$tool" | head -n 1)
	if [ -z "$package" ]; then
		package="$tool (несовпадение пакета по имени, найдите его в интернете)"
	fi
	echo "Утилита не найдена. Скачайте ее: sudo apt install $package"
	return 1
}

lcr() { $SUDO env LC_ALL=C "$@"; }

prepare() {
        mkdir -p "$HOME/PASSPORT/log" "$Tmp_dir"
        : > "$Report_file" || die "Не могу создать $Report_file"
}

collect_host() {
        local tmp="$Tmp_dir/Host.tmp"
        date > "$tmp"
        hostname >> "$tmp"
}

collect_user() {
        local tmp="$Tmp_dir/User.tmp"
	whoami >> "$tmp"
	w >> "$tmp"
}

collect_dir() {
	local tmp="$Tmp_dir/Dir.tmp"
	pwd >> "$tmp"
	ls -la >> "$tmp"
}

collect_kernel() {
	local tmp="$Tmp_dir/Kernel.tmp"
	hostnamectl | grep -iE "kernel" >> "$tmp"
	hostnamectl | grep -iE "architecture" >> "$tmp"
}
collect_os() {
	local tmp="$Tmp_dir/OS.tmp"
	grep -iwE "version" /etc/os-release >> "$tmp"
}

collect_mem() {
	local tmp="$Tmp_dir/Mem.tmp"
	free -h | grep -E "Mem" | awk '{print $1, $2}' >> "$tmp"
}

collect_bios() {
	local tmp="$Tmp_dir/Bios.tmp"
	$SUDO dmidecode -t bios | grep -iE "version|release" >> "$tmp"
}

collect_pci() {
	local tmp="$Tmp_dir/Pci.tmp"
	lspci >> "$tmp"
}

collect_users() {
	local tmp="$Tmp_dir/Users.tmp"
	local lastlog_2 login
	lastlog_2="установлен"
	if ! check_tool lastlog2; then
		lastlog_2="не установлена"
	fi

	while IFS=: read -r name uid; do
		login=$(lslogins -u "$name" -o LAST-LOGIN --noheadings 2>/dev/null)
		if [ -z "$login" ]; then
			login="Никогда"
		fi
		{
	 		echo "Имя: $name"
	 		echo "UID: $uid"
	 		echo "Группы: $(id -nG $name 2>/dev/null)"
	 		echo "$login"
			echo " Команда lastlog2: $lastlog_2"
	 		#cut -d: -f2 разделение строки по ячейкам по разделителю
	 		echo "Последняя смена пароля:  $($SUDO env LC_ALL=C chage -l "$name" 2>/dev/null | grep "Last password change" | cut -d: -f2)"
			echo "-------------------------------------------------------------"
		} >> "$tmp"
	done < <(getent passwd | awk -F: '$3==0 || ($3 >= 1000 && $3 < 60000) {print $1 ":" $3}')
}

collect_sshd() {
	local tmp1="$Tmp_dir/sshd.tmp" tmp2="$Tmp_dir/sshd_status.tmp"
	local parameters
	$SUDO sshd -T | grep -Eiw 'permitrootlogin|port|logingracetime|maxauthtries|passwordauthentication|pubkeyauthentication' >> "$tmp1"
	for parameters in permitrootlogin port logingracetime maxauthtries passwordauthentication pubkeyauthentication; do
		if grep -qEi "^[[:space:]]*${parameters}([[:space:]=]|$)" /etc/ssh/sshd_config /etc/ssh/sshd_config.d/*.conf 2>/dev/null; then
			echo "$parameters - прописан в конфигурации" >> "$tmp2"
		else
			echo "$parameters - по умолчанию" >> "$tmp2"
		fi
	done
}

collect_top5() {
	local tmp="$Tmp_dir/top5.tmp"
	ps -eo pid,ppid,user,%mem,comm --sort=-%mem 2>/dev/null | head -n 6 >> "$tmp"
}

collect_suspicious() {
	local tmp_uid="$Tmp_dir/susp_uid0.tmp" tmp_shadow="$Tmp_dir/susp_shadow.tmp"
	local uid0 empty_shadow
	uid0=$(awk -F: '$3 == 0 && $1 != "root" {print $1}' /etc/passwd 2>/dev/null)
	empty_shadow=$($SUDO awk -F: '$2 == "" {print $1}' /etc/shadow 2>/dev/null)
	echo "${uid0:- не найдено}" >> "$tmp_uid"
	echo "${empty_shadow:- не найдено}" >> "$tmp_shadow"
}

collect_suid() {
	local tmp="$Tmp_dir/suid.tmp"
	find /usr/bin /usr/sbin -type f -perm -4000 -exec ls -ld {} \; 2>/dev/null >> "$tmp"
}

collect_disks() {
	local tmp="$Tmp_dir/disks.tmp" name size model ss sectors
	{
		echo "NAME | SIZE | SECTOR_BYTES | SECTORS(512B) | MODEL"
		while read -r name; do
			size=$(lcr lsblk -dn -o SIZE "/dev/$name")
			model=$(lcr lsblk -dn -o MODEL "/dev/$name")
			ss=$(lcr blockdev --getss "/dev/$name" 2>/dev/null)
			sectors=$(lcr blockdev --getsz "/dev/$name" 2>/dev/null)
			echo "$name | ${size:--} | ${ss:--} | ${sectors:--} | ${model:--}"
		done < <(lcr lsblk -dn -e7 -o NAME,TYPE | awk '$2 == "disk" {print $1}')
	} > "$tmp"
}

collect_parts() {
	local tmp="$Tmp_dir/parts.tmp" disk pt found line name puid
	{
		echo "PARTITION | DISK | SIZE | PTTYPE | PARTUUID"
		while read -r disk; do
			pt=$(lcr lsblk -dn -o PTTYPE "/dev/$disk" | xargs)
			found=0
			while IFS= read -r line; do
				[ "$(lsv TYPE "$line")" = "part" ] || continue
				found=1
				name=$(lsv NAME "$line")
				puid=$(lcr blkid -s PARTUUID -o value "/dev/$name" 2>/dev/null)
				echo "$name | $disk | $(lsv SIZE "$line") | ${pt:-—} | ${puid:-—}"
			done < <(lcr lsblk -Pn -o NAME,TYPE,SIZE "/dev/$disk")
			# диск без разделов — штатный случай: строка с прочерками
			[ "$found" -eq 1 ] || echo "— | $disk | — | ${pt:-—} | —"
		done < <(lcr lsblk -dn -e7 -o NAME,TYPE | awk '$2 == "disk" {print $1}')
	} > "$tmp"
}

collect_fs() {
	local tmp="$Tmp_dir/fs.tmp" line type dev uuid label
	{
		echo "DEVICE | FSTYPE | UUID | LABEL | SIZE | USED | USE%"
		while IFS= read -r line; do
			type=$(lsv FSTYPE "$line")

			case "$type" in LVM2_member|linux_raid_member) continue ;; esac

			if [ "$type" = "—" ] && [ "$(lsv TYPE "$line")" != "part" ]; then
				continue
			fi
			dev=$(lsv PATH "$line")
			uuid=$(lcr blkid -s UUID -o value "$dev" 2>/dev/null)
			label=$(lcr blkid -s LABEL -o value "$dev" 2>/dev/null)
			echo "$dev | $type | ${uuid:-—} | ${label:-—} | $(lsv SIZE "$line") | $(lsv FSUSED "$line") | $(lsv 'FSUSE%' "$line")"
		done < <(lc lsblk -Pn -e7 -o PATH,TYPE,FSTYPE,SIZE,FSUSED,'FSUSE%')
	} > "$tmp"
}

collect_mounts() {
	local tmp="$Tmp_dir/mounts.tmp"
	{
		echo "SOURCE | TARGET | FSTYPE | OPTIONS"
		
		lcr findmnt -rn -o SOURCE,TARGET,FSTYPE,OPTIONS | awk '$1 ~ /^\/dev\// && $1 !~ /^\/dev\/loop/ {print $1 " | " $2 " | " $3 " | " $4}'
	} > "$tmp"
}

collect_fstab_check() {
	local tmp="$Tmp_dir/fstab_check.tmp" spec mp type opts
	if [ ! -r /etc/fstab ]; then
		echo "/etc/fstab недоступен" > "$tmp"
		return 0
	fi
	{
		echo "STATUS | FSTAB_DEVICE | MOUNTPOINT | NOTE"
		while read -r spec mp type opts _; do
			case "$spec" in ''|'#'*) continue ;; esac
			[ "$type" = "swap" ] && continue
			[ "$mp" = "none" ] && continue
			if findmnt -rn -M "$mp" >/dev/null 2>&1; then
				echo "OK | $spec | $mp | смонтировано"
			elif [[ ",$opts," == *,noauto,* ]]; then
				echo "NOAUTO | $spec | $mp | не монтируется автоматически (noauto)"
			else
				echo "NO_FS | $spec | $mp | для записи нет смонтированной ФС"
			fi
		done < /etc/fstab
	} > "$tmp"
}
collect_lvm() {
	local tmp="$Tmp_dir/lvm.tmp" pv_out
	pv_out=$(lcr pvs --noheadings 2>/dev/null)
	if [ -z "$pv_out" ]; then
		echo "LVM не используется" > "$tmp"
		return 0
	fi
	{
		echo "--- Физические тома (PV) ---"
		lcr pvs --separator ' | ' -o pv_name,vg_name,pv_size,pv_free 2>/dev/null
		echo
		echo "--- Группы томов (VG) ---"
		lcr vgs --separator ' | ' -o vg_name,pv_count,lv_count,vg_size,vg_free,vg_extent_size 2>/dev/null
		echo
		echo "--- Логические тома (LV) ---"
		lcr lvs --separator ' | ' -o lv_name,vg_name,lv_size,lv_attr 2>/dev/null
		echo
		echo "--- Тип отображения и устройства (lvs -a) ---"
		lcr lvs -a --separator ' | ' -o lv_name,vg_name,segtype,stripes,copy_percent,devices 2>/dev/null
	} > "$tmp"
}

collect_all() {
    collect_host
    collect_user
    collect_dir
    collect_kernel
    collect_os
    collect_mem
    collect_bios
    collect_pci
    collect_users
    collect_sshd
    collect_top5
    collect_suspicious
    collect_suid
    collect_disks
    collect_parts
    collect_fs
    collect_mounts
    collect_fstab_check
    collect_lvm
}

write_section() {
    local title="$1" tmp_file="$2"
    {
        echo "==========Info about ${title}=========="
        cat "$tmp_file" 2>/dev/null
        echo ""
    } >> "$Report_file"
}

report_all() {
    write_section "Host" "$Tmp_dir/Host.tmp"
    write_section "User" "$Tmp_dir/User.tmp"
    write_section "Directory" "$Tmp_dir/Dir.tmp"
    write_section "Kernel" "$Tmp_dir/Kernel.tmp"
    write_section "OS" "$Tmp_dir/OS.tmp"
    write_section "Memory" "$Tmp_dir/Mem.tmp"
    write_section "BIOS" "$Tmp_dir/Bios.tmp"
    write_section "Bus PCI" "$Tmp_dir/Pci.tmp"
    write_section "Users" "$Tmp_dir/Users.tmp"
    write_section "SSHD (значения)" "$Tmp_dir/sshd.tmp"
    write_section "SSHD (источник)" "$Tmp_dir/sshd_status.tmp"
    write_section "Top-5 process" "$Tmp_dir/top5.tmp"
    write_section "Пользователи с UID 0, кроме root" "$Tmp_dir/susp_uid0.tmp"
    write_section "Пользователи с пустым паролем(/etc/shadow)" "$Tmp_dir/susp_shadow.tmp"
    write_section "Файлы с suid" "$Tmp_dir/suid.tmp"
    write_section "Диски" "$Tmp_dir/disks.tmp"
    write_section "Разделы" "$Tmp_dir/parts.tmp"
    write_section "Файловые системы" "$Tmp_dir/fs.tmp"
    write_section "Точки монтирования" "$Tmp_dir/mounts.tmp"
    write_section "Сверка /etc/fstab" "$Tmp_dir/fstab_check.tmp"
    write_section "LVM" "$Tmp_dir/lvm.tmp"
    cat "$Report_file"
}

log_run() {
	echo "Script was running $(date '+%Y-%m-%d %H:%M:%S'), report version: v4, run mode: $Run_mode, report file: $Report_file" >> "$Log_file"
	cat "$Log_file"
}

cleanup() {
	find "$Tmp_dir" -type f -name "*.tmp" -delete  2>/dev/null
	rmdir "$Tmp_dir" 2>/dev/null
}

main() {
	pars_args "$@"
	check_privileges
	prepare
	collect_all
	report_all
	log_run
}

# cleanup сработает при любом выходе из скрипта: и после main, и после die
trap cleanup EXIT

main "$@"