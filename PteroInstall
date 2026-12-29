#!/bin/bash
# ===========================================================
# GODXARSH.exe - OBSIDIAN NEXT GEN (v12.0 - Godxarsh Edition)
# Style: Modern Glass / Segmented Neo UI / Full Redesign
# ===========================================================

# --- COLORS (Premium Palette) ---
B_BLUE='\033[1;38;5;33m'
B_CYAN='\033[1;38;5;51m'
B_PURPLE='\033[1;38;5;141m'
B_GREEN='\033[1;38;5;82m'
B_RED='\033[1;38;5;196m'
GOLD='\033[38;5;220m'
W='\033[1;38;5;255m'
G='\033[0;38;5;244m'
BG_SHADE='\033[48;5;236m'
NC='\033[0m'

# --- REAL-TIME METRICS ---
get_metrics() {
    CPU=$(top -bn1 2>/dev/null | grep "Cpu(s)" | awk '{printf "%.0f", $2+$4}')
    RAM=$(free 2>/dev/null | awk '/Mem:/ {if ($2>0) printf "%.0f", $3*100/$2}')
    UPT=$(uptime -p 2>/dev/null | sed 's/up //' || echo "Unknown")
    DISK=$(df -h / 2>/dev/null | awk 'NR==2 {print $5}')
    CURRENT_HOST=$(hostname 2>/dev/null || echo "Unknown")

    CPU=${CPU:-??}
    RAM=${RAM:-??}
    UPT=${UPT:-Unknown}
    DISK=${DISK:-??}
}

# --- REMOTE SCRIPT RUNNER ---
run_remote() {
    local url="$1"
    local tmp_file

    tmp_file=$(mktemp) || {
        echo -e "${B_RED}Unable to create temporary file.${NC}"
        sleep 2
        return 1
    }

    echo -e "\n${B_CYAN}Downloading module...${NC}"

    if ! curl -fsSL --connect-timeout 15 "$url" -o "$tmp_file"; then
        echo -e "${B_RED}Download failed. Check URL or internet connection.${NC}"
        rm -f "$tmp_file"
        sleep 2
        return 1
    fi

    if [[ ! -s "$tmp_file" ]]; then
        echo -e "${B_RED}Downloaded file is empty.${NC}"
        rm -f "$tmp_file"
        sleep 2
        return 1
    fi

    bash "$tmp_file"
    local status=$?

    rm -f "$tmp_file"

    if [[ $status -ne 0 ]]; then
        echo -e "${B_RED}Module exited with an error (code: $status).${NC}"
    fi

    return "$status"
}

# --- MAIN UI RENDERER ---
render_ui() {
    clear
    get_metrics

    # Top Status Bar
    echo -e " ${B_BLUE}${NC}${BG_SHADE}${W}  $CURRENT_HOST ${NC}${B_BLUE}${NC}  ${B_PURPLE}${NC}${BG_SHADE}${W}  $UPT ${NC}${B_PURPLE}${NC}  ${B_GREEN}${NC}${BG_SHADE}${W}  $DISK ${NC}${B_GREEN}${NC}  ${B_CYAN}${NC}${BG_SHADE}${W}  ${CPU}% ${B_PURPLE}RAM ${RAM}%${NC}${B_CYAN}${NC}"

    echo -e ""

    # GODXARSH.exe BANNER
    echo -e "${B_CYAN}   ██████╗  ██████╗ ██████╗ ██╗  ██╗ █████╗ ██████╗ ███████╗██╗  ██╗${NC}"
    echo -e "${B_CYAN}  ██╔════╝ ██╔═══██╗██╔══██╗╚██╗██╔╝██╔══██╗██╔══██╗██╔════╝██║  ██║${NC}"
    echo -e "${B_PURPLE}  ██║  ███╗██║   ██║██║  ██║ ╚███╔╝ ███████║██████╔╝███████╗███████║${NC}"
    echo -e "${B_PURPLE}  ██║   ██║██║   ██║██║  ██║ ██╔██╗ ██╔══██║██╔══██╗╚════██║██╔══██║${NC}"
    echo -e "${GOLD}  ╚██████╔╝╚██████╔╝██████╔╝██╔╝ ██╗██║  ██║██║  ██║███████║██║  ██║${NC}"
    echo -e "${GOLD}   ╚═════╝  ╚═════╝ ╚═════╝ ╚═╝  ╚═╝╚═╝  ╚═╝╚═╝  ╚═╝╚══════╝╚═╝  ╚═╝${NC}"
    echo -e "                         ${G}GODXARSH.exe${NC}"

    echo -e " ${G}────────────────────────────────────────────────────────────────────────────────${NC}"
    echo -e ""

    # System Health
    echo -e " ${W}◉ SYSTEM STATUS${NC}"
    printf "   ${G}CPU Usage:${NC} ${B_CYAN}%3s%%${NC}     ${G}RAM Usage:${NC} ${B_PURPLE}%3s%%${NC}     ${G}Network:${NC} ${B_GREEN}● CONNECTED${NC}\n" "$CPU" "$RAM"

    echo -e ""

    # Main Menu
    echo -e " ${B_CYAN} DEPLOYMENT & SERVICES${NC}"
    echo -e " ${G}├─${NC} ${W}[1]${NC} VPS           ${G}├─${NC} ${W}[5]${NC} Themes "
    echo -e " ${G}├─${NC} ${W}[2]${NC} Panel         ${G}├─${NC} ${W}[6]${NC} System "
    echo -e " ${G}├─${NC} ${W}[3]${NC} Wings         ${G}├─${NC} ${W}[7]${NC} Container"
    echo -e " ${G}└─${NC} ${W}[8]${NC} ${B_GREEN}New Module${NC}           ${G}   ${NC}"

    echo -e ""
    echo -e " ${B_PURPLE} MAINTENANCE & TOOLS${NC}"
    echo -e " ${G}├─${NC} ${W}[4]${NC} Toolbox              ${G}└─${NC} ${B_RED}${NC}${BG_SHADE}${W} [0] EXIT MENU ${NC}${B_RED}${NC}"
    echo -e " ${G}└─${NC} ${W}[9]${NC} Extras"

    echo -e "\n ${G}────────────────────────────────────────────────────────────────────────────────${NC}"
    echo -ne " ${B_CYAN}➜${NC} ${W}Enter Option${NC} ${G}(0-9):${NC} "
}

# --- MAIN LOOP ---
while true; do
    render_ui
    read -r opt

    case "$opt" in

        1)
            run_remote "https://raw.githubusercontent.com/nobita329/Nobita-Cloud/refs/heads/main/setup%20vm/menu.sh"
            ;;

        2)
            run_remote "https://raw.githubusercontent.com/arshagrahari139-hash/GODXARSH-PTRO-SETUP/main/panel/1.sh"
            ;;

        3)
            run_remote "https://raw.githubusercontent.com/arshagrahari139-hash/GODXARSH-PTRO-SETUP/main/panel/pterodactyl/run.sh"
            ;;

        4)
            run_remote "https://raw.githubusercontent.com/arshagrahari139-hash/GODXARSH-PTRO-SETUP/main/toolbox/run.sh"
            ;;

        5)
            run_remote "https://raw.githubusercontent.com/arshagrahari139-hash/GODXARSH-PTRO-SETUP/main/theme/run.sh"
            ;;

        6)
            run_remote "https://raw.githubusercontent.com/arshagrahari139-hash/GODXARSH-PTRO-SETUP/main/Extras/System1.sh"
            ;;

        7)
            run_remote "https://raw.githubusercontent.com/nobita329/ptero/refs/heads/main/ptero/no-kvm/run.sh"
            ;;

        8)
            echo -e "\n ${B_GREEN}▶ GODXARSH.exe - NEW MODULE${NC}"
            echo -e " ${G}New module is not configured yet.${NC}"
            sleep 2
            ;;

        9)
            echo -e "\n ${B_PURPLE}▶ Opening Extra Tools...${NC}"
            run_remote "https://raw.githubusercontent.com/nobita329/Nobita-Cloud/refs/heads/main/Extras/run.sh"
            echo -e " ${G}GODXARSH.exe - More features coming soon.${NC}"
            sleep 2
            ;;

        0|exit|quit)
            echo -e "\n ${B_RED}● DISCONNECTED${NC}  Goodbye from GODXARSH.exe."
            exit 0
            ;;

        *)
            echo -e "\n ${B_RED}✘ Invalid Option! Please try again.${NC}"
            sleep 1
            ;;
    esac
done
