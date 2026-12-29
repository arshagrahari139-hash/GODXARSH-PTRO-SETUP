#!/bin/bash

# ==========================================================
# VPS EDIT PRO v5.1
# 23 OPTIONS - Ubuntu / Debian / CentOS / RHEL
# ==========================================================

VERSION="5.1"
LOG_FILE="/tmp/vps-edit-pro.log"
BACKUP_DIR="/root/vps-backups"

# COLORS
RED='\033[0;91m'
GREEN='\033[0;92m'
YELLOW='\033[0;93m'
BLUE='\033[0;94m'
CYAN='\033[0;96m'
MAGENTA='\033[0;95m'
WHITE='\033[1;37m'
NC='\033[0m'
BOLD='\033[1m'

trap 'echo -e "\n${YELLOW}Exiting...${NC}"; exit 0' INT

# ROOT CHECK
if [ "$EUID" -ne 0 ]; then
    echo "Run as root: sudo bash $0"
    exit 1
fi

mkdir -p "$BACKUP_DIR"
touch "$LOG_FILE"

# DETECTION
OS="unknown"
[ -f /etc/os-release ] && . /etc/os-release && OS="$ID"

PKG_MGR="unknown"
if command -v apt-get >/dev/null 2>&1; then
    PKG_MGR="apt"
elif command -v dnf >/dev/null 2>&1; then
    PKG_MGR="dnf"
elif command -v yum >/dev/null 2>&1; then
    PKG_MGR="yum"
fi

INIT="sysv"
command -v systemctl >/dev/null 2>&1 && INIT="systemd"

ARCH=$(uname -m)

NET_MGR="unknown"
command -v nmcli >/dev/null 2>&1 && NET_MGR="NetworkManager"
[ -d /etc/netplan ] && NET_MGR="netplan"

FIREWALL="none"
if command -v ufw >/dev/null 2>&1; then
    ufw status 2>/dev/null | grep -qi active && FIREWALL="ufw"
elif command -v firewall-cmd >/dev/null 2>&1; then
    firewall-cmd --state >/dev/null 2>&1 && FIREWALL="firewalld"
fi

# HELPERS
pause() {
    echo ""
    read -r -p "Press Enter to continue..."
}

log_action() {
    echo "$(date) - $1" >> "$LOG_FILE"
}

header() {
    clear
    echo -e "${BLUE}"
    echo "=========================================================="
    echo "                 VPS EDIT PRO v$VERSION"
    echo "=========================================================="
    echo -e "${NC}"
    echo -e "${GREEN}OS:${NC} $OS | ${GREEN}Package:${NC} $PKG_MGR"
    echo -e "${GREEN}Init:${NC} $INIT | ${GREEN}Arch:${NC} $ARCH"
    echo -e "${GREEN}Firewall:${NC} $FIREWALL"
    echo -e "${GREEN}Hostname:${NC} $(hostname)"
    echo -e "${GREEN}IP:${NC} $(hostname -I 2>/dev/null | awk '{print $1}')"
    echo -e "${GREEN}Uptime:${NC} $(uptime -p 2>/dev/null)"
    echo "----------------------------------------------------------"
}

install_package() {
    case "$PKG_MGR" in
        apt)
            apt-get update && apt-get install -y "$1"
            ;;
        dnf)
            dnf install -y "$1"
            ;;
        yum)
            yum install -y "$1"
            ;;
        *)
            echo "Unsupported package manager."
            return 1
            ;;
    esac
}

service_status() {
    if [ "$INIT" = "systemd" ]; then
        systemctl status "$1" --no-pager 2>/dev/null | head -12
    else
        service "$1" status 2>/dev/null
    fi
}

restart_service() {
    if [ "$INIT" = "systemd" ]; then
        systemctl restart "$1"
    else
        service "$1" restart
    fi
}

confirm() {
    local answer
    read -r -p "$1 (y/N): " answer
    [[ "$answer" == "y" || "$answer" == "Y" ]]
}

# 1. SYSTEM / IDENTITY
option1() {
    header
    echo "1. Change hostname"
    echo "2. Set timezone"
    echo "3. Edit MOTD"
    echo "4. System information"
    read -r -p "Select: " c

    case "$c" in
        1)
            read -r -p "New hostname: " name
            if [[ "$name" =~ ^[a-zA-Z0-9][a-zA-Z0-9.-]*$ ]]; then
                hostnamectl set-hostname "$name" 2>/dev/null ||
                    echo "$name" > /etc/hostname
                echo "Hostname updated."
                log_action "Hostname changed"
            else
                echo "Invalid hostname."
            fi
            ;;
        2)
            timedatectl list-timezones 2>/dev/null | head -20
            read -r -p "Timezone (Asia/Kolkata): " tz
            timedatectl set-timezone "${tz:-Asia/Kolkata}" &&
                echo "Timezone updated."
            ;;
        3)
            if command -v nano >/dev/null 2>&1; then
                nano /etc/motd
            else
                echo "nano is not installed."
            fi
            ;;
        4)
            hostnamectl 2>/dev/null
            uname -a
            uptime
            ;;
        *) echo "Invalid option." ;;
    esac
    pause
}

# 2. HARDWARE
option2() {
    header
    echo "CPU:"
    lscpu 2>/dev/null | grep -E 'Model name|CPU\(s\)|Architecture' | head
    echo ""
    echo "MEMORY:"
    free -h
    echo ""
    echo "DISK:"
    df -h
    echo ""
    echo "VIRTUALIZATION:"
    if grep -q hypervisor /proc/cpuinfo 2>/dev/null; then
        echo "Virtual machine detected."
    else
        echo "No hypervisor flag detected."
    fi
    pause
}

# 3. SSH CONTROLS
option3() {
    header
    echo "1. SSH status"
    echo "2. View SSH configuration"
    echo "3. Validate SSH configuration"
    echo "4. Restart SSH"
    read -r -p "Select: " c

    case "$c" in
        1)
            service_status ssh
            service_status sshd
            ;;
        2)
            grep -E '^[[:space:]]*(Port|PermitRootLogin|PasswordAuthentication)' \
                /etc/ssh/sshd_config 2>/dev/null
            ;;
        3)
            if command -v sshd >/dev/null 2>&1; then
                sshd -t && echo "SSH configuration is valid."
            else
                echo "sshd command not found."
            fi
            ;;
        4)
            echo "Restarting SSH can disconnect remote sessions."
            if confirm "Continue"; then
                restart_service ssh 2>/dev/null ||
                    restart_service sshd
            fi
            ;;
        *) echo "Invalid option." ;;
    esac
    pause
}

# 4. SECURITY / FIREWALL
option4() {
    header
    echo "1. Firewall status"
    echo "2. Install UFW"
    echo "3. Allow a port"
    echo "4. Enable UFW safely"
    echo "5. Fail2Ban status"
    echo "6. Install Fail2Ban"
    read -r -p "Select: " c

    case "$c" in
        1)
            ufw status verbose 2>/dev/null ||
                firewall-cmd --list-all 2>/dev/null ||
                echo "No supported firewall detected."
            ;;
        2)
            install_package ufw
            ;;
        3)
            if ! command -v ufw >/dev/null 2>&1; then
                echo "Install UFW first."
            else
                read -r -p "Port: " p
                if [[ "$p" =~ ^[0-9]{1,5}$ ]] &&
                   [ "$p" -ge 1 ] && [ "$p" -le 65535 ]; then
                    ufw allow "$p/tcp"
                else
                    echo "Invalid port."
                fi
            fi
            ;;
        4)
            if command -v ufw >/dev/null 2>&1; then
                ssh_port=$(sshd -T 2>/dev/null |
                    awk '$1=="port" {print $2; exit}')
                ssh_port=${ssh_port:-22}
                echo "Allowing SSH port $ssh_port before enabling firewall."
                ufw allow "$ssh_port/tcp"
                ufw allow 22/tcp
                if confirm "Enable UFW"; then
                    ufw --force enable
                    FIREWALL="ufw"
                fi
            else
                echo "UFW is not installed."
            fi
            ;;
        5)
            service_status fail2ban
            ;;
        6)
            install_package fail2ban
            if [ "$INIT" = "systemd" ]; then
                systemctl enable --now fail2ban
            fi
            ;;
        *) echo "Invalid option." ;;
    esac
    pause
}

# 5. PRIVACY STATUS
option5() {
    header
    echo "Privacy and account information"
    echo ""
    echo "Current user: $(whoami)"
    echo "Home directory: $HOME"
    echo "Shell: $SHELL"
    echo ""
    echo "Bash history file:"
    ls -l "$HOME/.bash_history" 2>/dev/null ||
        echo "No history file found."
    echo ""
    echo "SSH last-login configuration:"
    grep -E '^[[:space:]]*PrintLastLog' /etc/ssh/sshd_config 2>/dev/null ||
        echo "Default configuration."
    pause
}

# 6. NETWORK
option6() {
    header
    echo "1. Network information"
    echo "2. Routing table"
    echo "3. DNS configuration"
    echo "4. Public IP"
    read -r -p "Select: " c

    case "$c" in
        1) ip addr show ;;
        2) ip route show ;;
        3) cat /etc/resolv.conf ;;
        4)
            if command -v curl >/dev/null 2>&1; then
                curl -4 --max-time 8 -fsS https://ifconfig.me
                echo ""
            else
                echo "curl is not installed."
            fi
            ;;
        *) echo "Invalid option." ;;
    esac
    pause
}

# 7. NETWORK TESTING
option7() {
    header
    echo "1. Ping test"
    echo "2. Traceroute"
    echo "3. MTR test"
    echo "4. Local port test"
    read -r -p "Select: " c

    case "$c" in
        1)
            read -r -p "Host: " host
            ping -c 4 "${host:-8.8.8.8}"
            ;;
        2)
            read -r -p "Host: " host
            if command -v traceroute >/dev/null 2>&1; then
                traceroute "${host:-google.com}"
            else
                echo "Install traceroute first."
            fi
            ;;
        3)
            read -r -p "Host: " host
            if command -v mtr >/dev/null 2>&1; then
                mtr --report "${host:-google.com}"
            else
                echo "Install mtr first."
            fi
            ;;
        4)
            read -r -p "Port: " port
            if [[ "$port" =~ ^[0-9]{1,5}$ ]] &&
               [ "$port" -ge 1 ] && [ "$port" -le 65535 ]; then
                ss -tuln | grep -E ":${port}[[:space:]]"
            else
                echo "Invalid port."
            fi
            ;;
        *) echo "Invalid option." ;;
    esac
    pause
}

# 8. PERFORMANCE
option8() {
    header
    echo "1. Create swap"
    echo "2. Show swap"
    echo "3. System monitor"
    echo "4. Clear filesystem caches"
    read -r -p "Select: " c

    case "$c" in
        1)
            if swapon --show | grep -q .; then
                echo "Swap already exists:"
                swapon --show
            elif [ -e /swapfile ]; then
                echo "/swapfile already exists. Inspect it first."
            else
                read -r -p "Swap size in GB (1-8): " size
                if [[ "$size" =~ ^[1-8]$ ]]; then
                    if fallocate -l "${size}G" /swapfile 2>/dev/null ||
                       dd if=/dev/zero of=/swapfile bs=1M count=$((size*1024)); then
                        chmod 600 /swapfile
                        if mkswap /swapfile && swapon /swapfile; then
                            grep -q '^/swapfile ' /etc/fstab ||
                                echo '/swapfile none swap sw 0 0' >> /etc/fstab
                            echo "Swap created."
                            log_action "Swap created"
                        else
                            echo "Swap activation failed."
                        fi
                    fi
                else
                    echo "Enter a number from 1 to 8."
                fi
            fi
            ;;
        2) swapon --show ;;
        3)
            free -h
            uptime
            top -bn1 | head -15
            ;;
        4)
            if confirm "Clear filesystem caches"; then
                sync
                echo 3 > /proc/sys/vm/drop_caches
                echo "Cache cleared."
            fi
            ;;
        *) echo "Invalid option." ;;
    esac
    pause
}

# 9. RESOURCE SAFETY
option9() {
    header
    echo "CPU:"
    uptime
    echo ""
    echo "Memory:"
    free -h
    echo ""
    echo "Disk:"
    df -h
    echo ""
    echo "Top memory processes:"
    ps aux --sort=-%mem | head -8
    echo ""
    echo "Zombie processes:"
    ps -eo pid,ppid,stat,comm | awk '$3 ~ /^Z/'
    echo "A zombie is reaped by its parent process; killing it directly does not work."
    pause
}

# 10. USERS / SESSIONS
option10() {
    header
    echo "1. Add user"
    echo "2. List users"
    echo "3. Current sessions"
    echo "4. Change a user's password"
    read -r -p "Select: " c

    case "$c" in
        1)
            read -r -p "Username: " user
            if [[ "$user" =~ ^[a-z_][a-z0-9_-]*$ ]]; then
                adduser "$user"
            else
                echo "Invalid username."
            fi
            ;;
        2) cut -d: -f1 /etc/passwd | sort ;;
        3) who ;;
        4)
            read -r -p "Username: " user
            if id "$user" >/dev/null 2>&1; then
                passwd "$user"
            else
                echo "User not found."
            fi
            ;;
        *) echo "Invalid option." ;;
    esac
    pause
}

# 11. MONITORING
option11() {
    header
    echo "1. Live resource snapshot"
    echo "2. Disk usage"
    echo "3. Service status"
    echo "4. Recent system logs"
    read -r -p "Select: " c

    case "$c" in
        1)
            free -h
            uptime
            top -bn1 | head -15
            ;;
        2) df -h ;;
        3)
            for svc in ssh sshd nginx apache2 mysql mariadb; do
                if systemctl is-active --quiet "$svc" 2>/dev/null; then
                    echo "$svc: ACTIVE"
                else
                    echo "$svc: inactive/not installed"
                fi
            done
            ;;
        4)
            if command -v journalctl >/dev/null 2>&1; then
                journalctl -n 40 --no-pager
            else
                tail -40 /var/log/syslog 2>/dev/null
            fi
            ;;
        *) echo "Invalid option." ;;
    esac
    pause
}

# 12. LOGS / FORENSICS
option12() {
    header
    echo "1. Authentication logs"
    echo "2. System logs"
    echo "3. Failed SSH logins"
    echo "4. Script activity log"
    read -r -p "Select: " c

    case "$c" in
        1)
            tail -40 /var/log/auth.log 2>/dev/null ||
                tail -40 /var/log/secure 2>/dev/null
            ;;
        2)
            journalctl -n 40 --no-pager 2>/dev/null ||
                tail -40 /var/log/messages 2>/dev/null
            ;;
        3)
            grep -h "Failed password" /var/log/auth.log \
                /var/log/secure 2>/dev/null | tail -20
            ;;
        4) tail -40 "$LOG_FILE" ;;
        *) echo "Invalid option." ;;
    esac
    pause
}

# 13. CLEANUP
option13() {
    header
    echo "1. Clean package cache"
    echo "2. Inspect temporary files"
    echo "3. Clean old temporary files"
    echo "4. Check log rotation"
    read -r -p "Select: " c

    case "$c" in
        1)
            case "$PKG_MGR" in
                apt) apt-get clean ;;
                dnf) dnf clean all ;;
                yum) yum clean all ;;
                *) echo "Unsupported package manager." ;;
            esac
            ;;
        2)
            du -sh /tmp /var/tmp 2>/dev/null
            ;;
        3)
            echo "Only files older than 7 days will be considered."
            if confirm "Delete old regular files from /tmp and /var/tmp"; then
                find /tmp /var/tmp -type f -mtime +7 -print -delete 2>/dev/null
            fi
            ;;
        4)
            if [ -f /etc/logrotate.conf ]; then
                cat /etc/logrotate.conf
            else
                echo "logrotate configuration not found."
            fi
            ;;
        *) echo "Invalid option." ;;
    esac
    pause
}

# 14. MAINTENANCE
option14() {
    header
    echo "1. Update package lists"
    echo "2. Upgrade packages"
    echo "3. Check updates"
    echo "4. Reboot"
    read -r -p "Select: " c

    case "$c" in
        1)
            case "$PKG_MGR" in
                apt) apt-get update ;;
                dnf) dnf check-update ;;
                yum) yum check-update ;;
                *) echo "Unsupported package manager." ;;
            esac
            ;;
        2)
            if confirm "Upgrade installed packages"; then
                case "$PKG_MGR" in
                    apt) apt-get upgrade -y ;;
                    dnf) dnf upgrade -y ;;
                    yum) yum update -y ;;
                    *) echo "Unsupported package manager." ;;
                esac
            fi
            ;;
        3)
            case "$PKG_MGR" in
                apt) apt list --upgradable 2>/dev/null ;;
                dnf) dnf check-update ;;
                yum) yum check-update ;;
                *) echo "Unsupported package manager." ;;
            esac
            ;;
        4)
            if confirm "Reboot this VPS"; then
                sync
                reboot
            fi
            ;;
        *) echo "Invalid option." ;;
    esac
    pause
}

# 15. RECOVERY
option15() {
    header
    echo "RECOVERY INFORMATION"
    echo ""
    echo "1. SSH service status"
    echo "2. Network interfaces"
    echo "3. Default route"
    echo "4. Disk space"
    echo "5. Recent boot errors"
    read -r -p "Select: " c

    case "$c" in
        1)
            service_status ssh
            service_status sshd
            ;;
        2) ip addr ;;
        3) ip route ;;
        4) df -h ;;
        5) journalctl -b -p err --no-pager -n 30 2>/dev/null ;;
        *) echo "Invalid option." ;;
    esac
    pause
}

# 16. FILES / PERMISSIONS
option16() {
    header
    echo "1. Find large files"
    echo "2. Check SUID files"
    echo "3. Backup SSH configuration"
    echo "4. View SSH permissions"
    read -r -p "Select: " c

    case "$c" in
        1)
            find / -type f -size +100M -print 2>/dev/null | head -30
            ;;
        2)
            find / -xdev -type f -perm -4000 -print 2>/dev/null | head -30
            ;;
        3)
            if [ -f /etc/ssh/sshd_config ]; then
                cp -a /etc/ssh/sshd_config \
                    "$BACKUP_DIR/sshd_config.$(date +%Y%m%d-%H%M%S)"
                echo "SSH configuration backed up."
            fi
            ;;
        4)
            ls -l /etc/ssh/sshd_config 2>/dev/null
            ;;
        *) echo "Invalid option." ;;
    esac
    pause
}

# 17. AUTOMATION
option17() {
    header
    echo "1. View root cron jobs"
    echo "2. Edit root cron jobs"
    echo "3. View system cron"
    read -r -p "Select: " c

    case "$c" in
        1) crontab -l 2>/dev/null || echo "No cron jobs." ;;
        2)
            if command -v crontab >/dev/null 2>&1; then
                crontab -e
            else
                echo "crontab not installed."
            fi
            ;;
        3)
            ls -la /etc/cron.d /etc/cron.daily /etc/cron.weekly 2>/dev/null
            ;;
        *) echo "Invalid option." ;;
    esac
    pause
}

# 18. HISTORY / TRENDS
option18() {
    header
    echo "1. Uptime"
    echo "2. Login history"
    echo "3. Recent reboots"
    echo "4. System load"
    read -r -p "Select: " c

    case "$c" in
        1) uptime ;;
        2) last -20 ;;
        3) last reboot -10 ;;
        4)
            cat /proc/loadavg
            ;;
        *) echo "Invalid option." ;;
    esac
    pause
}

# 19. PRESETS / RECOMMENDATIONS
option19() {
    header
    echo "SECURITY RECOMMENDATIONS"
    echo ""
    echo "1. Keep system packages updated."
    echo "2. Use SSH keys where practical."
    echo "3. Keep firewall rules limited to required ports."
    echo "4. Keep backups outside the VPS."
    echo "5. Monitor authentication logs."
    echo "6. Keep Fail2Ban configured where appropriate."
    echo ""
    echo "No automatic preset will change your server settings."
    pause
}

# 20. MENU / UX
option20() {
    header
    echo "VPS EDIT PRO interface"
    echo "Version: $VERSION"
    echo "Terminal: ${TERM:-unknown}"
    echo "Shell: ${SHELL:-unknown}"
    echo ""
    echo "The menu uses ANSI colors and a fixed layout."
    pause
}

# 21. META
option21() {
    header
    echo "Script: VPS EDIT PRO"
    echo "Version: $VERSION"
    echo "OS: $OS"
    echo "Package manager: $PKG_MGR"
    echo "Architecture: $ARCH"
    echo "Log: $LOG_FILE"
    echo "Backup directory: $BACKUP_DIR"
    echo ""
    echo "Recent script activity:"
    tail -10 "$LOG_FILE"
    pause
}

# 22. DETECTION REPORT
option22() {
    header
    echo "SYSTEM DETECTION"
    echo "OS: $OS"
    echo "Package manager: $PKG_MGR"
    echo "Init system: $INIT"
    echo "Architecture: $ARCH"
    echo "Kernel: $(uname -r)"
    echo ""
    echo "NETWORK"
    echo "Network manager: $NET_MGR"
    echo "Interface: $(ip route 2>/dev/null | awk '/default/ {print $5; exit}')"
    echo ""
    echo "RESOURCES"
    echo "CPU cores: $(nproc)"
    echo "RAM: $(free -h | awk '/Mem:/ {print $2}')"
    echo "Disk: $(df -h / | awk 'NR==2 {print $4 " free"}')"
    echo ""
    echo "FIREWALL: $FIREWALL"
    pause
}

# 23. VPS SCORE
option23() {
    header

    score=0

    echo "VPS CONFIGURATION CHECK"
    echo ""

    # SSH configuration
    if sshd -T 2>/dev/null | grep -q '^permitrootlogin no'; then
        score=$((score+10))
        echo "[OK] SSH root login disabled"
    else
        echo "[CHECK] SSH root login setting"
    fi

    if sshd -T 2>/dev/null | grep -q '^passwordauthentication no'; then
        score=$((score+10))
        echo "[OK] SSH password authentication disabled"
    else
        echo "[CHECK] SSH password authentication"
    fi

    # Firewall
    if [ "$FIREWALL" != "none" ]; then
        score=$((score+20))
        echo "[OK] Firewall detected"
    else
        echo "[CHECK] Firewall not detected"
    fi

    # Disk
    disk=$(df / | awk 'NR==2 {gsub("%","",$5); print $5}')
    if [[ "$disk" =~ ^[0-9]+$ ]] && [ "$disk" -lt 80 ]; then
        score=$((score+10))
        echo "[OK] Disk usage below 80%"
    else
        echo "[CHECK] Disk usage is high or unknown"
    fi

    # Memory
    mem=$(free | awk '/Mem:/ {if ($2>0) printf "%d", $7/$2*100; else print 0}')
    if [ "$mem" -gt 10 ]; then
        score=$((score+10))
        echo "[OK] Available memory above 10%"
    else
        echo "[CHECK] Available memory is low"
    fi

    # Fail2Ban
    if command -v systemctl >/dev/null 2>&1 &&
       systemctl is-active --quiet fail2ban 2>/dev/null; then
        score=$((score+10))
        echo "[OK] Fail2Ban active"
    else
        echo "[CHECK] Fail2Ban not active"
    fi

    # Backups
    if [ -d "$BACKUP_DIR" ]; then
        score=$((score+10))
        echo "[OK] Backup directory exists"
    fi

    # Updates
    if [ ! -f /var/run/reboot-required ]; then
        score=$((score+10))
        echo "[OK] No reboot-required flag"
    else
        echo "[CHECK] Reboot may be required"
    fi

    echo ""
    echo "VPS CONFIGURATION SCORE: $score/100"
    echo ""
    echo "This is a basic configuration checklist, not a professional security audit."
    pause
}

# MAIN MENU
main_menu() {
    while true; do
        header

        echo -e "${WHITE}${BOLD}MAIN MENU - 23 OPTIONS${NC}"
        echo ""
        echo " 1) System / Identity"
        echo " 2) Hardware Information"
        echo " 3) SSH Controls"
        echo " 4) Security / Firewall"
        echo " 5) Privacy Status"
        echo " 6) Network"
        echo " 7) Network Testing"
        echo " 8) Performance"
        echo " 9) Resource Safety"
        echo "10) Users / Sessions"
        echo "11) Monitoring"
        echo "12) Logs / Forensics"
        echo "13) Cleanup"
        echo "14) Maintenance"
        echo "15) Recovery"
        echo "16) Files / Permissions"
        echo "17) Automation"
        echo "18) History / Trends"
        echo "19) Presets / Recommendations"
        echo "20) Menu / UX"
        echo "21) Meta / Script Info"
        echo "22) Auto-Detection Report"
        echo "23) VPS Score"
        echo ""
        echo -e "${RED} 0) Exit${NC}"
        echo ""

        read -r -p "Select option [0-23]: " choice

        case "$choice" in
            1) option1 ;;
            2) option2 ;;
            3) option3 ;;
            4) option4 ;;
            5) option5 ;;
            6) option6 ;;
            7) option7 ;;
            8) option8 ;;
            9) option9 ;;
            10) option10 ;;
            11) option11 ;;
            12) option12 ;;
            13) option13 ;;
            14) option14 ;;
            15) option15 ;;
            16) option16 ;;
            17) option17 ;;
            18) option18 ;;
            19) option19 ;;
            20) option20 ;;
            21) option21 ;;
            22) option22 ;;
            23) option23 ;;
            0)
                echo "Goodbye!"
                exit 0
                ;;
            *)
                echo "Invalid option."
                sleep 1
                ;;
        esac

        log_action "Menu option selected: $choice"
    done
}

# START
main_menu
