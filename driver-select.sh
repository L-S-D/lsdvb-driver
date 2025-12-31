#!/bin/bash
#
# lsdvb-driver - Advanced Interactive Driver Selection Tool v2
# Features: Cursor navigation, device-specific selection, dependency management
#

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_FILE="$SCRIPT_DIR/.driver-config"
PROFILE_DIR="$SCRIPT_DIR/.config/profiles"

# Color codes
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
MAGENTA='\033[0;35m'
CYAN='\033[0;36m'
WHITE='\033[1;37m'
GRAY='\033[0;90m'
NC='\033[0m'
BOLD='\033[1m'
DIM='\033[2m'
REVERSE='\033[7m'

# Terminal control
CLEAR_SCREEN='\033[2J'
MOVE_CURSOR='\033[H'
HIDE_CURSOR='\033[?25l'
SHOW_CURSOR='\033[?25h'
CLEAR_LINE='\033[2K'

# Menu state
CURRENT_MENU="main"
CURSOR_POS=0
SCROLL_OFFSET=0
MAX_VISIBLE=15

# Device selections (associative arrays)
declare -A DEVICE_ENABLED
declare -A DEVICE_DETECTED
declare -A DEVICE_DEPS
declare -A DEVICE_HAS_SUBMENU  # Indicates if device has submenu

# Submenu items (for devices with submenus)
declare -A SUBMENU_ENABLED  # Format: "parent:child" or "parent:child:subchild" => 1/0
declare -A SUBMENU_DETECTED # Format: "parent:child" or "parent:child:subchild" => 1/0
declare -A SUBMENU_HAS_SUBMENU  # Format: "parent:child" => 1 if has deeper submenu

# Frontend selections
declare -A FRONTEND_ENABLED
declare -A FRONTEND_LOCKED
declare -A FRONTEND_DEPS

# Tuner selections
declare -A TUNER_ENABLED
declare -A TUNER_LOCKED
declare -A TUNER_DEPS

# Other components
declare -A OTHER_ENABLED
declare -A OTHER_LOCKED

# Source tree path
EXTERNAL_SOURCE_TREE=""

# Submenu state (level 1)
SUBMENU_PARENT=""
SUBMENU_CURSOR=0
SUBMENU_SCROLL=0

# Submenu state (level 2 - nested submenus)
SUBMENU2_PARENT=""  # Format: "parent:category"
SUBMENU2_CURSOR=0
SUBMENU2_SCROLL=0

#######################################
# Device definitions with dependencies
#######################################
init_devices() {
    # ═══════════════════════════════════════════════════════════
    # Main Categories (with submenus for fine-grained selection)
    # ═══════════════════════════════════════════════════════════

    # Kernel Modules (Frontends, Tuners) - TOP OF MENU
    DEVICE_LIST["modules"]="Kernel Modules → [Frontends, Tuners]"
    DEVICE_DEPS["modules"]="dvb-frontends tuners dvb-core"
    DEVICE_HAS_SUBMENU["modules"]=1

    # --- Alphabetical order below ---

    # Conexant CX88 Cards from kernel
    DEVICE_LIST["pci-cx88"]="Conexant CX88 Cards → [Select from kernel]"
    DEVICE_DEPS["pci-cx88"]="KERNEL:pci-cx88"
    DEVICE_HAS_SUBMENU["pci-cx88"]=1

    # Digital Devices PCIe Cards
    DEVICE_LIST["dd"]="Digital Devices PCIe Cards → [Select specific models]"
    DEVICE_DEPS["dd"]="ddbridge"
    DEVICE_HAS_SUBMENU["dd"]=1

    # Legacy USB DVB [dvb-usb-v1] from kernel
    DEVICE_LIST["usb-v1"]="Legacy USB DVB [dvb-usb-v1] → [Select drivers from kernel]"
    DEVICE_DEPS["usb-v1"]="KERNEL:usb-dvb-v1"
    DEVICE_HAS_SUBMENU["usb-v1"]=1

    # Mantis/Hopper PCI Cards from kernel
    DEVICE_LIST["pci-mantis"]="Mantis/Hopper PCI Cards → [Select from kernel]"
    DEVICE_DEPS["pci-mantis"]="KERNEL:pci-mantis"
    DEVICE_HAS_SUBMENU["pci-mantis"]=1

    # Micronas nGene PCI Cards from kernel
    DEVICE_LIST["pci-ngene"]="Micronas nGene PCI Cards → [Select from kernel]"
    DEVICE_DEPS["pci-ngene"]="KERNEL:pci-ngene"
    DEVICE_HAS_SUBMENU["pci-ngene"]=1

    # SAA7134 Hybrid Cards from kernel
    DEVICE_LIST["pci-saa7134"]="SAA7134 Hybrid Cards → [Select from kernel]"
    DEVICE_DEPS["pci-saa7134"]="KERNEL:pci-saa7134"
    DEVICE_HAS_SUBMENU["pci-saa7134"]=1

    # TBS PCIe Cards
    DEVICE_LIST["tbs"]="TBS PCIe Cards → [Select specific models]"
    DEVICE_DEPS["tbs"]="tbsecp3"
    DEVICE_HAS_SUBMENU["tbs"]=1

    # USB DVB Devices [dvb-usb-v2]
    DEVICE_LIST["usb-v2"]="USB DVB Devices [dvb-usb-v2] → [Select drivers]"
    DEVICE_DEPS["usb-v2"]="dvb-usb-v2"
    DEVICE_HAS_SUBMENU["usb-v2"]=1

    # Define explicit display order (modules first, rest alphabetically)
    DEVICE_ORDER=(
        "modules"      # Kernel Modules at top
        "pci-cx88"     # Conexant CX88 Cards
        "dd"           # Digital Devices PCIe Cards
        "usb-v1"       # Legacy USB DVB
        "pci-mantis"   # Mantis/Hopper PCI Cards
        "pci-ngene"    # Micronas nGene PCI Cards
        "pci-saa7134"  # SAA7134 Hybrid Cards
        "tbs"          # TBS PCIe Cards
        "usb-v2"       # USB DVB Devices
    )
}

#######################################
# Initialize submenus for each category
#######################################
init_submenus() {
    # USB DVB v2 submenu (our tree drivers)
    SUBMENU_LIST["usb-v2:all"]="All USB DVB Devices"
    SUBMENU_LIST["usb-v2:rtl28xxu"]="RTL2832U (RTL-SDR, DVB-T)"
    SUBMENU_LIST["usb-v2:dvbsky"]="DVBSky (S960, T680C, etc.)"
    SUBMENU_LIST["usb-v2:af9015"]="AF9015 USB DVB-T"
    SUBMENU_LIST["usb-v2:af9035"]="AF9035/AF9033 USB DVB"
    SUBMENU_LIST["usb-v2:anysee"]="Anysee USB DVB"
    SUBMENU_LIST["usb-v2:au6610"]="AU6610 USB DVB-T"
    SUBMENU_LIST["usb-v2:az6007"]="AzureWave AZ6007"
    SUBMENU_LIST["usb-v2:ce6230"]="CE6230 USB DVB-T"
    SUBMENU_LIST["usb-v2:ec168"]="E3C EC168"
    SUBMENU_LIST["usb-v2:gl861"]="GL861 USB DVB-T"
    SUBMENU_LIST["usb-v2:lmedm04"]="LME DM04/QQBOX"
    SUBMENU_LIST["usb-v2:mxl111sf"]="Hauppauge WinTV-Aero-m"
    SUBMENU_LIST["usb-v2:zd1301"]="ZyDAS ZD1301"

    # Load TBS and DD cards from card database (if available)
    local card_db="$SCRIPT_DIR/.card-models-db.txt"
    if [ -f "$card_db" ]; then
        # Add "All models" options first
        SUBMENU_LIST["tbs:all"]="All TBS Models (auto-detect)"
        SUBMENU_LIST["dd:all"]="All DD Models (auto-detect)"

        # Load card models dynamically
        while IFS='|' read -r driver model board_id; do
            if [ "$driver" = "tbs" ]; then
                # Sanitize model name for use as key
                local key=$(echo "$model" | tr 'A-Z' 'a-z' | tr -d ' ')
                SUBMENU_LIST["tbs:$key"]="$model"
            elif [ "$driver" = "dd" ]; then
                local key=$(echo "$model" | tr 'A-Z' 'a-z' | sed 's/ /-/g')
                SUBMENU_LIST["dd:$key"]="DD $model"
            fi
        done < <(grep -v "^#" "$card_db" 2>/dev/null || true)
    else
        # Fallback if card database doesn't exist
        SUBMENU_LIST["tbs:all"]="All TBS Models (auto-detect)"
        SUBMENU_LIST["dd:all"]="All DD Models (auto-detect)"
        SUBMENU_LIST["tbs:note"]="⚠ Run: ./scripts/discover-cards.sh to see all models"
        SUBMENU_LIST["dd:note"]="⚠ Run: ./scripts/discover-cards.sh to see all models"
    fi

    # Load kernel modules from module database (nested structure)
    local module_db="$SCRIPT_DIR/.modules-db.txt"
    if [ -f "$module_db" ]; then
        # Add module category submenus (level 1)
        SUBMENU_LIST["modules:frontends"]="DVB Frontends → [Demodulators]"
        SUBMENU_HAS_SUBMENU["modules:frontends"]=1

        SUBMENU_LIST["modules:tuners"]="DVB Tuners → [RF Tuners]"
        SUBMENU_HAS_SUBMENU["modules:tuners"]=1

        # Load individual modules (level 2)
        # Note: DVB Core is excluded - it's mandatory and always built
        # Note: I2C modules excluded - vanilla kernel versions work fine
        while IFS='|' read -r category module source_file; do
            case "$category" in
                frontends)
                    SUBMENU_LIST["modules:frontends:$module"]="$module"
                    ;;
                tuners)
                    SUBMENU_LIST["modules:tuners:$module"]="$module"
                    ;;
            esac
        done < <(grep -v "^#" "$module_db" 2>/dev/null || true)
    else
        # Fallback if module database doesn't exist
        SUBMENU_LIST["modules:note"]="⚠ Run: ./scripts/discover-modules.sh to populate modules"
    fi
}

declare -A DEVICE_LIST
declare -A SUBMENU_LIST
init_devices
init_submenus

# Populate frontends/tuners from kernel module database if available
if [ -f "$SCRIPT_DIR/.kernel-modules-db.txt" ]; then
    # Load frontends
    while IFS='|' read -r category module_name source_path; do
        if [ "$category" = "dvb-frontend" ]; then
            SUBMENU_LIST["frontends:$module_name"]="$module_name"
        elif [ "$category" = "tuner" ]; then
            SUBMENU_LIST["tuners:$module_name"]="$module_name"
        elif [ "$category" = "usb-dvb-v1" ]; then
            SUBMENU_LIST["usb-v1:$module_name"]="$module_name (framework)"
        elif [ "$category" = "pci-mantis" ]; then
            SUBMENU_LIST["pci-mantis:$module_name"]="$module_name"
        elif [ "$category" = "pci-ngene" ]; then
            SUBMENU_LIST["pci-ngene:$module_name"]="$module_name"
        elif [ "$category" = "pci-saa7134" ]; then
            SUBMENU_LIST["pci-saa7134:$module_name"]="$module_name"
        elif [ "$category" = "pci-cx88" ]; then
            SUBMENU_LIST["pci-cx88:$module_name"]="$module_name"
        fi
    done < <(grep -v "^#" "$SCRIPT_DIR/.kernel-modules-db.txt" 2>/dev/null || true)
fi

#######################################
# Frontend/Tuner - Note: Built as complete sets
# Individual frontends/tuners are not selectable
# because Makefile builds all by default
#######################################
# These are just for display purposes
FRONTENDS_ENABLED=1  # Always build all frontends
TUNERS_ENABLED=1     # Always build all tuners

#######################################
# Other components
#######################################
init_other() {
    OTHER_LIST["dvb-core"]="DVB Core (mandatory)"
    OTHER_LOCKED["dvb-core"]=1
    OTHER_ENABLED["dvb-core"]=1

    OTHER_LIST["i2c"]="I2C Support Drivers"
}

declare -A OTHER_LIST
init_other

#######################################
# Hardware detection
#######################################
detect_hardware() {
    # Detect PCI devices with model-specific detection
    if command -v lspci &> /dev/null; then
        # TBS cards (vendor 544d) - detect specific models via subsystem ID
        while read -r line; do
            if [[ "$line" =~ Subsystem:.*\[([0-9a-f]+):([0-9a-f]+)\] ]]; then
                local subsys_vendor="${BASH_REMATCH[1]}"
                local subsys_device="${BASH_REMATCH[2]}"

                # Mark TBS category as detected
                DEVICE_DETECTED["tbs"]=1
                DEVICE_ENABLED["tbs"]=1

                # Detect specific model
                case "${subsys_vendor}" in
                    6909)
                        case "${subsys_device}" in
                            0001) SUBMENU_DETECTED["tbs:tbs6909"]=1; SUBMENU_ENABLED["tbs:tbs6909"]=1 ;;
                            0010|0009|0019) SUBMENU_DETECTED["tbs:tbs6909x"]=1; SUBMENU_ENABLED["tbs:tbs6909x"]=1 ;;
                            0066) SUBMENU_DETECTED["tbs:tbs6909se"]=1; SUBMENU_ENABLED["tbs:tbs6909se"]=1 ;;
                        esac
                        ;;
                    6903)
                        case "${subsys_device}" in
                            0001) SUBMENU_DETECTED["tbs:tbs6903"]=1; SUBMENU_ENABLED["tbs:tbs6903"]=1 ;;
                            0020|0021|8888) SUBMENU_DETECTED["tbs:tbs6903x"]=1; SUBMENU_ENABLED["tbs:tbs6903x"]=1 ;;
                        esac
                        ;;
                    6508) SUBMENU_DETECTED["tbs:tbs6508"]=1; SUBMENU_ENABLED["tbs:tbs6508"]=1 ;;
                    6910) SUBMENU_DETECTED["tbs:tbs6910"]=1; SUBMENU_ENABLED["tbs:tbs6910"]=1 ;;
                    # Add more as needed - for now enable "All" if we can't identify
                    *) SUBMENU_ENABLED["tbs:all"]=1 ;;
                esac
            fi
        done < <(lspci -vnn -d 544d: 2>/dev/null)

        # Digital Devices (vendor dd01)
        if lspci -nn | grep -qi "dd01:"; then
            DEVICE_DETECTED["dd"]=1
            DEVICE_ENABLED["dd"]=1
            # For DD, default to "All" since model detection is more complex
            SUBMENU_ENABLED["dd:all"]=1
        fi
    fi

    # Detect USB devices
    if command -v lsusb &> /dev/null; then
        # RTL2832U (0bda:2838)
        if lsusb | grep -q "0bda:2838"; then
            DEVICE_DETECTED["usb-v2"]=1
            DEVICE_ENABLED["usb-v2"]=1
            SUBMENU_DETECTED["usb-v2:rtl28xxu"]=1
            SUBMENU_ENABLED["usb-v2:rtl28xxu"]=1
        fi
        # AF9035 (15a4:9035, 15a4:1000)
        if lsusb | grep -qE "15a4:9035|15a4:1000"; then
            DEVICE_DETECTED["usb-v2"]=1
            DEVICE_ENABLED["usb-v2"]=1
            SUBMENU_DETECTED["usb-v2:af9035"]=1
            SUBMENU_ENABLED["usb-v2:af9035"]=1
        fi
        # DVBSky (0572:*)
        if lsusb | grep -q "0572:"; then
            DEVICE_DETECTED["usb-v2"]=1
            DEVICE_ENABLED["usb-v2"]=1
            SUBMENU_DETECTED["usb-v2:dvbsky"]=1
            SUBMENU_ENABLED["usb-v2:dvbsky"]=1
        fi
        # Anysee (1c73:*)
        if lsusb | grep -qE "1c73:"; then
            DEVICE_DETECTED["usb-v2"]=1
            DEVICE_ENABLED["usb-v2"]=1
            SUBMENU_DETECTED["usb-v2:anysee"]=1
            SUBMENU_ENABLED["usb-v2:anysee"]=1
        fi
    fi
}

#######################################
# Module auto-selection based on detected hardware
#######################################
auto_enable_modules() {
    # Auto-enable modules required by detected/enabled cards

    # TBS 6909X V2 - uses STiD135 frontend
    if [ "${SUBMENU_ENABLED[tbs:tbs6909x]:-0}" = "1" ]; then
        SUBMENU_ENABLED["modules:frontends:stid135"]=1
        SUBMENU_DETECTED["modules:frontends:stid135"]=1
    fi

    # TBS 6909 - uses STiD135 frontend
    if [ "${SUBMENU_ENABLED[tbs:tbs6909]:-0}" = "1" ]; then
        SUBMENU_ENABLED["modules:frontends:stid135"]=1
        SUBMENU_DETECTED["modules:frontends:stid135"]=1
    fi

    # TBS 6909SE - uses STiD135 frontend
    if [ "${SUBMENU_ENABLED[tbs:tbs6909se]:-0}" = "1" ]; then
        SUBMENU_ENABLED["modules:frontends:stid135"]=1
        SUBMENU_DETECTED["modules:frontends:stid135"]=1
    fi

    # TBS 6903X - uses STiD135 frontend
    if [ "${SUBMENU_ENABLED[tbs:tbs6903x]:-0}" = "1" ]; then
        SUBMENU_ENABLED["modules:frontends:stid135"]=1
        SUBMENU_DETECTED["modules:frontends:stid135"]=1
    fi

    # TBS 6912 - uses STiD135 frontend
    if [ "${SUBMENU_ENABLED[tbs:tbs6912]:-0}" = "1" ]; then
        SUBMENU_ENABLED["modules:frontends:stid135"]=1
        SUBMENU_DETECTED["modules:frontends:stid135"]=1
    fi

    # TBS 6902 - uses TAS2101 frontend + AV201x tuner
    if [ "${SUBMENU_ENABLED[tbs:tbs6902]:-0}" = "1" ]; then
        SUBMENU_ENABLED["modules:frontends:tas2101"]=1
        SUBMENU_DETECTED["modules:frontends:tas2101"]=1
        SUBMENU_ENABLED["modules:tuners:av201x"]=1
        SUBMENU_DETECTED["modules:tuners:av201x"]=1
    fi

    # TBS 6903/6905/6908 - use STV091x frontend (stv0910) + STV6120 tuner
    if [ "${SUBMENU_ENABLED[tbs:tbs6903]:-0}" = "1" ] || \
       [ "${SUBMENU_ENABLED[tbs:tbs6905]:-0}" = "1" ] || \
       [ "${SUBMENU_ENABLED[tbs:tbs6908]:-0}" = "1" ]; then
        SUBMENU_ENABLED["modules:frontends:stv091x_chip"]=1
        SUBMENU_ENABLED["modules:frontends:stv091x_drv"]=1
        SUBMENU_DETECTED["modules:frontends:stv091x_chip"]=1
        SUBMENU_DETECTED["modules:frontends:stv091x_drv"]=1
        SUBMENU_ENABLED["modules:tuners:stv6120"]=1
        SUBMENU_DETECTED["modules:tuners:stv6120"]=1
    fi

    # RTL28xxU USB - uses RTL2832 frontend + various tuners (r820t, e4000, fc0012, fc0013)
    if [ "${SUBMENU_ENABLED[usb-v2:rtl28xxu]:-0}" = "1" ]; then
        SUBMENU_ENABLED["modules:frontends:rtl2830"]=1
        SUBMENU_ENABLED["modules:frontends:rtl2832"]=1
        SUBMENU_ENABLED["modules:frontends:rtl2832_sdr"]=1
        SUBMENU_DETECTED["modules:frontends:rtl2830"]=1
        SUBMENU_DETECTED["modules:frontends:rtl2832"]=1
        SUBMENU_DETECTED["modules:frontends:rtl2832_sdr"]=1
        # Common tuners for RTL28xxU
        SUBMENU_ENABLED["modules:tuners:r820t"]=1
        SUBMENU_ENABLED["modules:tuners:e4000"]=1
        SUBMENU_ENABLED["modules:tuners:fc0012"]=1
        SUBMENU_ENABLED["modules:tuners:fc0013"]=1
        SUBMENU_DETECTED["modules:tuners:r820t"]=1
        SUBMENU_DETECTED["modules:tuners:e4000"]=1
        SUBMENU_DETECTED["modules:tuners:fc0012"]=1
        SUBMENU_DETECTED["modules:tuners:fc0013"]=1
    fi

    # AF9035 USB - uses AF9033 frontend + various tuners
    if [ "${SUBMENU_ENABLED[usb-v2:af9035]:-0}" = "1" ]; then
        SUBMENU_ENABLED["modules:frontends:af9033"]=1
        SUBMENU_DETECTED["modules:frontends:af9033"]=1
        # Common tuners for AF9035
        SUBMENU_ENABLED["modules:tuners:it913x"]=1
        SUBMENU_ENABLED["modules:tuners:fc2580"]=1
        SUBMENU_ENABLED["modules:tuners:tua9001"]=1
        SUBMENU_DETECTED["modules:tuners:it913x"]=1
        SUBMENU_DETECTED["modules:tuners:fc2580"]=1
        SUBMENU_DETECTED["modules:tuners:tua9001"]=1
    fi

    # DVBSky USB - uses SI2168 frontend + SI2157 tuner
    if [ "${SUBMENU_ENABLED[usb-v2:dvbsky]:-0}" = "1" ]; then
        SUBMENU_ENABLED["modules:frontends:si2168"]=1
        SUBMENU_DETECTED["modules:frontends:si2168"]=1
        SUBMENU_ENABLED["modules:tuners:si2157"]=1
        SUBMENU_DETECTED["modules:tuners:si2157"]=1
    fi

    # Anysee USB - uses various frontends (tda10023, cx24116, etc.)
    if [ "${SUBMENU_ENABLED[usb-v2:anysee]:-0}" = "1" ]; then
        SUBMENU_ENABLED["modules:frontends:tda10023"]=1
        SUBMENU_ENABLED["modules:frontends:cx24116"]=1
        SUBMENU_ENABLED["modules:frontends:zl10353"]=1
        SUBMENU_DETECTED["modules:frontends:tda10023"]=1
        SUBMENU_DETECTED["modules:frontends:cx24116"]=1
        SUBMENU_DETECTED["modules:frontends:zl10353"]=1
        # Common tuners for Anysee
        SUBMENU_ENABLED["modules:tuners:tda18212"]=1
        SUBMENU_DETECTED["modules:tuners:tda18212"]=1
    fi

    # If any module is enabled, enable the parent categories
    for key in "${!SUBMENU_ENABLED[@]}"; do
        if [[ "$key" == modules:frontends:* ]] && [ "${SUBMENU_ENABLED[$key]}" = "1" ]; then
            SUBMENU_ENABLED["modules:frontends"]=1
            DEVICE_ENABLED["modules"]=1
        fi
        if [[ "$key" == modules:tuners:* ]] && [ "${SUBMENU_ENABLED[$key]}" = "1" ]; then
            SUBMENU_ENABLED["modules:tuners"]=1
            DEVICE_ENABLED["modules"]=1
        fi
    done
}

# Note: Frontends and tuners are always built (no dependency resolution needed)
# The Makefile builds all frontends/tuners by default

#######################################
# Terminal utilities
#######################################
hide_cursor() {
    echo -ne "$HIDE_CURSOR"
}

show_cursor() {
    echo -ne "$SHOW_CURSOR"
}

move_cursor() {
    local row=$1
    local col=$2
    echo -ne "\033[${row};${col}H"
}

clear_screen() {
    echo -ne "$CLEAR_SCREEN$MOVE_CURSOR"
}

get_terminal_size() {
    TERM_ROWS=$(tput lines)
    TERM_COLS=$(tput cols)
}

#######################################
# Read single keypress
#######################################
read_key() {
    local key
    IFS= read -rsn1 key

    # Handle escape sequences (arrow keys, etc.)
    if [[ $key == $'\x1b' ]]; then
        read -rsn2 -t 0.01 key
        case $key in
            '[A') echo "UP" ;;
            '[B') echo "DOWN" ;;
            '[C') echo "RIGHT" ;;
            '[D') echo "LEFT" ;;
            *) echo "ESC" ;;
        esac
    else
        case $key in
            ' ') echo "SPACE" ;;
            '') echo "ENTER" ;;
            'q'|'Q') echo "QUIT" ;;
            'h'|'H') echo "HELP" ;;
            'b'|'B') echo "BUILD" ;;
            's'|'S') echo "SAVE" ;;
            'l'|'L') echo "LOAD" ;;
            'g'|'G') echo "GENERATE" ;;
            'x'|'X') echo "SOURCE" ;;
            'i'|'I') echo "I2C" ;;
            'r'|'R') echo "RELOAD" ;;
            'k'|'K') echo "KERNEL_CONFIG" ;;
            $'\x7f') echo "BACKSPACE" ;;
            *) echo "$key" ;;
        esac
    fi
}

#######################################
# Draw header
#######################################
draw_header() {
    local detected_count=0
    for dev in "${!DEVICE_DETECTED[@]}"; do
        detected_count=$((detected_count + 1))
    done

    echo -e "${CYAN}${BOLD}╔═══════════════════════════════════════════════════════════════════════════╗${NC}"
    echo -e "${CYAN}${BOLD}║${NC}          ${WHITE}${BOLD}lsdvb-driver - Interactive Driver Selection v2${NC}                  ${CYAN}${BOLD}║${NC}"
    echo -e "${CYAN}${BOLD}╚═══════════════════════════════════════════════════════════════════════════╝${NC}"
    echo

    if [ $detected_count -gt 0 ]; then
        echo -e "${GREEN}  ✓ Detected $detected_count device(s)${NC}"
    else
        echo -e "${YELLOW}  ⚠ No hardware detected (manual selection available)${NC}"
    fi
    echo
}

#######################################
# Draw main menu (devices)
#######################################
draw_device_menu() {
    local line=0
    local visible_line=0

    echo -e "${WHITE}${BOLD}Hardware Devices:${NC} ${GRAY}(↑/↓: navigate, SPACE: toggle, ENTER: select)${NC}"
    echo

    # Use explicit ordering from DEVICE_ORDER array (modules first, rest alphabetically)
    for key in "${DEVICE_ORDER[@]}"; do
        # Skip if outside visible range
        if [ $line -lt $SCROLL_OFFSET ]; then
            line=$((line + 1))
            continue
        fi
        if [ $visible_line -ge $MAX_VISIBLE ]; then
            break
        fi

        local name="${DEVICE_LIST[$key]}"
        local enabled="${DEVICE_ENABLED[$key]:-0}"
        local detected="${DEVICE_DETECTED[$key]:-0}"

        # Determine prefix
        local prefix="  "
        local checkbox="[ ]"
        local color="$NC"

        if [ $line -eq $CURSOR_POS ]; then
            prefix="${REVERSE}▶${NC} "
            color="$BOLD$WHITE"
        else
            prefix="  "
        fi

        if [ "$enabled" = "1" ]; then
            checkbox="${GREEN}[✓]${NC}"
        else
            checkbox="[ ]"
        fi

        if [ "$detected" = "1" ]; then
            name="${name} ${CYAN}(detected)${NC}"
        fi

        echo -e "${prefix}${checkbox} ${color}${name}${NC}"

        line=$((line + 1))
        visible_line=$((visible_line + 1))
    done

    # Show scroll indicator if needed
    local total_items=${#DEVICE_ORDER[@]}
    if [ $total_items -gt $MAX_VISIBLE ]; then
        echo
        echo -e "${GRAY}  [Showing $((SCROLL_OFFSET + 1))-$((SCROLL_OFFSET + visible_line)) of $total_items]${NC}"
    fi
}

#######################################
# Draw submenu
#######################################
draw_submenu() {
    local line=0
    local visible_line=0

    # Get parent device name
    local parent_name="${DEVICE_LIST[$SUBMENU_PARENT]}"
    parent_name="${parent_name%% →*}"  # Strip the → indicator

    echo -e "${WHITE}${BOLD}${parent_name} - Select Components:${NC} ${GRAY}(↑/↓: navigate, SPACE: toggle, ESC: back)${NC}"
    echo

    # Get sorted submenu keys for this parent (only direct children, not grandchildren)
    local -a sorted_keys
    local -a all_children
    mapfile -t all_children < <(printf '%s\n' "${!SUBMENU_LIST[@]}" | grep "^${SUBMENU_PARENT}:" | sort)

    # Filter to only direct children (exclude items with additional colons)
    for child in "${all_children[@]}"; do
        # Remove parent prefix and check if there are more colons
        local suffix="${child#${SUBMENU_PARENT}:}"
        if [[ "$suffix" != *:* ]]; then
            sorted_keys+=("$child")
        fi
    done

    for key in "${sorted_keys[@]}"; do
        # Skip if outside visible range
        if [ $line -lt $SUBMENU_SCROLL ]; then
            line=$((line + 1))
            continue
        fi
        if [ $visible_line -ge $MAX_VISIBLE ]; then
            break
        fi

        local name="${SUBMENU_LIST[$key]}"
        local enabled="${SUBMENU_ENABLED[$key]:-0}"
        local detected="${SUBMENU_DETECTED[$key]:-0}"

        # Determine prefix
        local prefix="  "
        local checkbox="[ ]"
        local color="$NC"

        if [ $line -eq $SUBMENU_CURSOR ]; then
            prefix="${REVERSE}▶${NC} "
            color="$BOLD$WHITE"
        else
            prefix="  "
        fi

        if [ "$enabled" = "1" ]; then
            checkbox="${GREEN}[✓]${NC}"
        else
            checkbox="[ ]"
        fi

        if [ "$detected" = "1" ]; then
            name="${name} ${CYAN}(detected)${NC}"
        fi

        # Add → indicator if this item has a submenu
        if [ "${SUBMENU_HAS_SUBMENU[$key]:-0}" = "1" ]; then
            name="${name} ${GRAY}→${NC}"
        fi

        echo -e "${prefix}${checkbox} ${color}${name}${NC}"

        line=$((line + 1))
        visible_line=$((visible_line + 1))
    done

    # Show scroll indicator if needed
    local total_items=${#sorted_keys[@]}
    if [ $total_items -gt $MAX_VISIBLE ]; then
        echo
        echo -e "${GRAY}  [Showing $((SUBMENU_SCROLL + 1))-$((SUBMENU_SCROLL + visible_line)) of $total_items]${NC}"
    fi
}

#######################################
# Draw second-level submenu (nested)
#######################################
draw_submenu2() {
    local line=0
    local visible_line=0

    # Parse the parent path to get breadcrumb
    # SUBMENU2_PARENT format: "parent:category" (e.g., "modules:frontends")
    local main_parent="${SUBMENU2_PARENT%%:*}"  # e.g., "modules"
    local category="${SUBMENU2_PARENT#*:}"       # e.g., "frontends"

    local category_name="${SUBMENU_LIST[$SUBMENU2_PARENT]}"
    category_name="${category_name%% →*}"  # Strip → indicator

    local main_name="${DEVICE_LIST[$main_parent]}"
    main_name="${main_name%% →*}"

    echo -e "${GRAY}${main_name} > ${NC}${WHITE}${BOLD}${category_name}:${NC} ${GRAY}(↑/↓: navigate, SPACE: toggle, ESC: back)${NC}"
    echo

    # Get sorted submenu keys for this category (level 2)
    local -a sorted_keys
    mapfile -t sorted_keys < <(printf '%s\n' "${!SUBMENU_LIST[@]}" | grep "^${SUBMENU2_PARENT}:" | sort)

    for key in "${sorted_keys[@]}"; do
        # Skip if outside visible range
        if [ $line -lt $SUBMENU2_SCROLL ]; then
            line=$((line + 1))
            continue
        fi
        if [ $visible_line -ge $MAX_VISIBLE ]; then
            break
        fi

        local name="${SUBMENU_LIST[$key]}"
        local enabled="${SUBMENU_ENABLED[$key]:-0}"
        local detected="${SUBMENU_DETECTED[$key]:-0}"

        # Determine prefix
        local prefix="  "
        local checkbox="[ ]"
        local color="$NC"

        if [ $line -eq $SUBMENU2_CURSOR ]; then
            prefix="${REVERSE}▶${NC} "
            color="$BOLD$WHITE"
        else
            prefix="  "
        fi

        if [ "$enabled" = "1" ]; then
            checkbox="${GREEN}[✓]${NC}"
        else
            checkbox="[ ]"
        fi

        if [ "$detected" = "1" ]; then
            name="${name} ${CYAN}(detected)${NC}"
        fi

        echo -e "${prefix}${checkbox} ${color}${name}${NC}"

        line=$((line + 1))
        visible_line=$((visible_line + 1))
    done

    # Show scroll indicator if needed
    local total_items=${#sorted_keys[@]}
    if [ $total_items -gt $MAX_VISIBLE ]; then
        echo
        echo -e "${GRAY}  [Showing $((SUBMENU2_SCROLL + 1))-$((SUBMENU2_SCROLL + visible_line)) of $total_items]${NC}"
    fi
}

#######################################
# Draw frontend menu
#######################################
draw_frontend_menu() {
    local line=0
    local visible_line=0

    echo -e "${WHITE}${BOLD}Frontend Drivers:${NC} ${GRAY}(↑/↓: navigate, SPACE: toggle, ESC: back)${NC}"
    echo

    # Get sorted keys
    local -a sorted_keys
    mapfile -t sorted_keys < <(printf '%s\n' "${!FRONTEND_LIST[@]}" | sort)

    for key in "${sorted_keys[@]}"; do
        if [ $line -lt $SCROLL_OFFSET ]; then
            line=$((line + 1))
            continue
        fi
        if [ $visible_line -ge $MAX_VISIBLE ]; then
            break
        fi

        local name="${FRONTEND_LIST[$key]}"
        local enabled="${FRONTEND_ENABLED[$key]:-0}"
        local locked="${FRONTEND_LOCKED[$key]:-0}"

        local prefix="  "
        local checkbox="[ ]"
        local color="$NC"

        if [ $line -eq $CURSOR_POS ]; then
            prefix="${REVERSE}▶${NC} "
            color="$BOLD$WHITE"
        fi

        if [ "$locked" = "1" ]; then
            checkbox="${YELLOW}[🔒]${NC}"
            color="${GRAY}"
        elif [ "$enabled" = "1" ]; then
            checkbox="${GREEN}[✓]${NC}"
        fi

        echo -e "${prefix}${checkbox} ${color}${name}${NC}"

        line=$((line + 1))
        visible_line=$((visible_line + 1))
    done
}

#######################################
# Draw tuner menu
#######################################
draw_tuner_menu() {
    local line=0
    local visible_line=0

    echo -e "${WHITE}${BOLD}Tuner Drivers:${NC} ${GRAY}(↑/↓: navigate, SPACE: toggle, ESC: back)${NC}"
    echo

    local -a sorted_keys
    mapfile -t sorted_keys < <(printf '%s\n' "${!TUNER_LIST[@]}" | sort)

    for key in "${sorted_keys[@]}"; do
        if [ $line -lt $SCROLL_OFFSET ]; then
            line=$((line + 1))
            continue
        fi
        if [ $visible_line -ge $MAX_VISIBLE ]; then
            break
        fi

        local name="${TUNER_LIST[$key]}"
        local enabled="${TUNER_ENABLED[$key]:-0}"
        local locked="${TUNER_LOCKED[$key]:-0}"

        local prefix="  "
        local checkbox="[ ]"
        local color="$NC"

        if [ $line -eq $CURSOR_POS ]; then
            prefix="${REVERSE}▶${NC} "
            color="$BOLD$WHITE"
        fi

        if [ "$locked" = "1" ]; then
            checkbox="${YELLOW}[🔒]${NC}"
            color="${GRAY}"
        elif [ "$enabled" = "1" ]; then
            checkbox="${GREEN}[✓]${NC}"
        fi

        echo -e "${prefix}${checkbox} ${color}${name}${NC}"

        line=$((line + 1))
        visible_line=$((visible_line + 1))
    done
}

#######################################
# Draw other menu
#######################################
draw_other_menu() {
    local line=0

    echo -e "${WHITE}${BOLD}Other Components:${NC} ${GRAY}(↑/↓: navigate, SPACE: toggle, ESC: back)${NC}"
    echo

    for key in "${!OTHER_LIST[@]}"; do
        local name="${OTHER_LIST[$key]}"
        local enabled="${OTHER_ENABLED[$key]:-0}"
        local locked="${OTHER_LOCKED[$key]:-0}"

        local prefix="  "
        local checkbox="[ ]"
        local color="$NC"

        if [ $line -eq $CURSOR_POS ]; then
            prefix="${REVERSE}▶${NC} "
            color="$BOLD$WHITE"
        fi

        if [ "$locked" = "1" ]; then
            checkbox="${YELLOW}[🔒]${NC}"
            color="${GRAY}"
        elif [ "$enabled" = "1" ]; then
            checkbox="${GREEN}[✓]${NC}"
        fi

        echo -e "${prefix}${checkbox} ${color}${name}${NC}"
        line=$((line + 1))
    done
}

#######################################
# Draw footer with shortcuts
#######################################
draw_footer() {
    echo
    echo -e "${CYAN}╔═══════════════════════════════════════════════════════════════════════════╗${NC}"

    case $CURRENT_MENU in
        main)
            echo -e "${CYAN}║${NC} ${BOLD}[K]${NC}ernel  ${BOLD}[I]${NC}2C  ${BOLD}[R]${NC}eload  ${BOLD}[S]${NC}ave  ${BOLD}[L]${NC}oad  ${BOLD}[G]${NC}enerate  ${BOLD}[B]${NC}uild  ${BOLD}[Q]${NC}uit  ${CYAN}║${NC}"
            ;;
        *)
            echo -e "${CYAN}║${NC} ${BOLD}[ESC]${NC} Back to main menu                                                  ${CYAN}║${NC}"
            ;;
    esac

    echo -e "${CYAN}╚═══════════════════════════════════════════════════════════════════════════╝${NC}"

    # Show kernel source tree if set
    if [ -n "$EXTERNAL_SOURCE_TREE" ]; then
        echo -e "${GRAY}  Kernel source: $EXTERNAL_SOURCE_TREE${NC}"
    fi
}

#######################################
# Draw summary
#######################################
draw_summary() {
    echo
    echo -e "${WHITE}${BOLD}Configuration Summary:${NC}"

    local enabled_devices=0
    for dev in "${!DEVICE_ENABLED[@]}"; do
        if [ "${DEVICE_ENABLED[$dev]}" = "1" ]; then
            enabled_devices=$((enabled_devices + 1))
        fi
    done

    echo -e "  ${GREEN}Devices: $enabled_devices${NC}  ${GRAY}(All frontends/tuners built automatically)${NC}"
}

#######################################
# Main render function
#######################################
render() {
    clear_screen
    draw_header

    case $CURRENT_MENU in
        main)
            draw_device_menu
            ;;
        submenu)
            draw_submenu
            ;;
        submenu2)
            draw_submenu2
            ;;
    esac

    draw_summary
    draw_footer
}

#######################################
# Get current menu size
#######################################
get_menu_size() {
    if [ "$CURRENT_MENU" = "submenu2" ]; then
        # Count submenu2 items for current category
        local count=0
        for key in "${!SUBMENU_LIST[@]}"; do
            if [[ "$key" == "${SUBMENU2_PARENT}:"* ]]; then
                count=$((count + 1))
            fi
        done
        echo $count
    elif [ "$CURRENT_MENU" = "submenu" ]; then
        # Count submenu items for current parent (only direct children)
        local count=0
        for key in "${!SUBMENU_LIST[@]}"; do
            if [[ "$key" == "${SUBMENU_PARENT}:"* ]]; then
                # Only count direct children (no additional colons)
                local suffix="${key#${SUBMENU_PARENT}:}"
                if [[ "$suffix" != *:* ]]; then
                    count=$((count + 1))
                fi
            fi
        done
        echo $count
    else
        echo ${#DEVICE_ORDER[@]}
    fi
}

#######################################
# Toggle current item
#######################################
toggle_item() {
    # Use explicit ordering from DEVICE_ORDER array
    local key="${DEVICE_ORDER[$CURSOR_POS]}"

    # If item has submenu, enter it
    if [ "${DEVICE_HAS_SUBMENU[$key]:-0}" = "1" ]; then
        CURRENT_MENU="submenu"
        SUBMENU_PARENT="$key"
        SUBMENU_CURSOR=0
        SUBMENU_SCROLL=0
    else
        # Toggle the item
        if [ "${DEVICE_ENABLED[$key]:-0}" = "1" ]; then
            DEVICE_ENABLED[$key]=0
        else
            DEVICE_ENABLED[$key]=1
        fi
    fi
}

toggle_submenu_item() {
    # Get only direct children (filter out grandchildren)
    local -a all_keys
    local -a keys
    mapfile -t all_keys < <(printf '%s\n' "${!SUBMENU_LIST[@]}" | grep "^${SUBMENU_PARENT}:" | sort)

    for k in "${all_keys[@]}"; do
        local suffix="${k#${SUBMENU_PARENT}:}"
        if [[ "$suffix" != *:* ]]; then
            keys+=("$k")
        fi
    done

    local key="${keys[$SUBMENU_CURSOR]}"

    # Check if this item has its own submenu (nested submenu)
    if [ "${SUBMENU_HAS_SUBMENU[$key]:-0}" = "1" ]; then
        # Navigate into nested submenu
        CURRENT_MENU="submenu2"
        SUBMENU2_PARENT="$key"
        SUBMENU2_CURSOR=0
        SUBMENU2_SCROLL=0
        return
    fi

    # Regular toggle for leaf items
    if [ "${SUBMENU_ENABLED[$key]:-0}" = "1" ]; then
        SUBMENU_ENABLED[$key]=0
    else
        SUBMENU_ENABLED[$key]=1
        # Enable parent category too
        DEVICE_ENABLED[$SUBMENU_PARENT]=1
    fi

    # Update module dependencies when cards are toggled
    auto_enable_modules
}

#######################################
# Toggle second-level submenu item
#######################################
toggle_submenu2_item() {
    local -a keys
    mapfile -t keys < <(printf '%s\n' "${!SUBMENU_LIST[@]}" | grep "^${SUBMENU2_PARENT}:" | sort)
    local key="${keys[$SUBMENU2_CURSOR]}"

    # Toggle the module selection
    if [ "${SUBMENU_ENABLED[$key]:-0}" = "1" ]; then
        SUBMENU_ENABLED[$key]=0
    else
        SUBMENU_ENABLED[$key]=1
        # Enable parent categories too
        local main_parent="${SUBMENU2_PARENT%%:*}"  # e.g., "modules"
        DEVICE_ENABLED[$main_parent]=1
        SUBMENU_ENABLED[$SUBMENU2_PARENT]=1
    fi
}

#######################################
# Handle input
#######################################
handle_input() {
    local key="$1"
    local menu_size=$(get_menu_size)

    case $key in
        UP)
            if [ "$CURRENT_MENU" = "submenu2" ]; then
                if [ $SUBMENU2_CURSOR -gt 0 ]; then
                    SUBMENU2_CURSOR=$((SUBMENU2_CURSOR - 1))
                    if [ $SUBMENU2_CURSOR -lt $SUBMENU2_SCROLL ]; then
                        SUBMENU2_SCROLL=$SUBMENU2_CURSOR
                    fi
                fi
            elif [ "$CURRENT_MENU" = "submenu" ]; then
                if [ $SUBMENU_CURSOR -gt 0 ]; then
                    SUBMENU_CURSOR=$((SUBMENU_CURSOR - 1))
                    if [ $SUBMENU_CURSOR -lt $SUBMENU_SCROLL ]; then
                        SUBMENU_SCROLL=$SUBMENU_CURSOR
                    fi
                fi
            else
                if [ $CURSOR_POS -gt 0 ]; then
                    CURSOR_POS=$((CURSOR_POS - 1))
                    if [ $CURSOR_POS -lt $SCROLL_OFFSET ]; then
                        SCROLL_OFFSET=$CURSOR_POS
                    fi
                fi
            fi
            ;;

        DOWN)
            if [ "$CURRENT_MENU" = "submenu2" ]; then
                if [ $SUBMENU2_CURSOR -lt $((menu_size - 1)) ]; then
                    SUBMENU2_CURSOR=$((SUBMENU2_CURSOR + 1))
                    if [ $SUBMENU2_CURSOR -ge $((SUBMENU2_SCROLL + MAX_VISIBLE)) ]; then
                        SUBMENU2_SCROLL=$((SUBMENU2_CURSOR - MAX_VISIBLE + 1))
                    fi
                fi
            elif [ "$CURRENT_MENU" = "submenu" ]; then
                if [ $SUBMENU_CURSOR -lt $((menu_size - 1)) ]; then
                    SUBMENU_CURSOR=$((SUBMENU_CURSOR + 1))
                    if [ $SUBMENU_CURSOR -ge $((SUBMENU_SCROLL + MAX_VISIBLE)) ]; then
                        SUBMENU_SCROLL=$((SUBMENU_CURSOR - MAX_VISIBLE + 1))
                    fi
                fi
            else
                if [ $CURSOR_POS -lt $((menu_size - 1)) ]; then
                    CURSOR_POS=$((CURSOR_POS + 1))
                    if [ $CURSOR_POS -ge $((SCROLL_OFFSET + MAX_VISIBLE)) ]; then
                        SCROLL_OFFSET=$((CURSOR_POS - MAX_VISIBLE + 1))
                    fi
                fi
            fi
            ;;

        SPACE)
            if [ "$CURRENT_MENU" = "submenu2" ]; then
                toggle_submenu2_item
            elif [ "$CURRENT_MENU" = "submenu" ]; then
                toggle_submenu_item
            else
                toggle_item
            fi
            ;;

        ENTER)
            if [ "$CURRENT_MENU" = "submenu2" ]; then
                toggle_submenu2_item
            elif [ "$CURRENT_MENU" = "submenu" ]; then
                toggle_submenu_item
            else
                toggle_item
            fi
            ;;

        ESC|BACKSPACE)
            if [ "$CURRENT_MENU" = "submenu2" ]; then
                CURRENT_MENU="submenu"
            elif [ "$CURRENT_MENU" = "submenu" ]; then
                CURRENT_MENU="main"
            elif [ "$CURRENT_MENU" != "main" ]; then
                CURRENT_MENU="main"
                CURSOR_POS=0
                SCROLL_OFFSET=0
            fi
            ;;

        GENERATE)
            show_cursor
            clear_screen
            generate_makefile
            echo
            read -p "Press Enter to continue..."
            hide_cursor
            ;;

        BUILD)
            show_cursor
            clear_screen
            build_drivers
            echo
            read -p "Press Enter to continue..."
            hide_cursor
            ;;

        SAVE)
            show_cursor
            clear_screen
            save_profile
            echo
            read -p "Press Enter to continue..."
            hide_cursor
            ;;

        LOAD)
            show_cursor
            clear_screen
            load_profile
            echo
            read -p "Press Enter to continue..."
            hide_cursor
            ;;

        SOURCE)
            show_cursor
            clear_screen
            browse_source_tree
            echo
            read -p "Press Enter to continue..."
            hide_cursor
            ;;

        I2C)
            show_cursor
            clear_screen
            configure_i2c_speed
            echo
            read -p "Press Enter to continue..."
            hide_cursor
            ;;

        RELOAD)
            show_cursor
            clear_screen
            reload_drivers
            echo
            read -p "Press Enter to continue..."
            hide_cursor
            ;;

        KERNEL_CONFIG)
            show_cursor
            clear_screen
            configure_kernel_modules
            echo
            read -p "Press Enter to continue..."
            hide_cursor
            ;;

        QUIT)
            return 1
            ;;
    esac

    return 0
}

#######################################
# Download DVB sources from kernel git
#######################################
download_kernel_dvb_sources() {
    local target_dir="$1"    # dvb-frontends, tuners, or usb/dvb-usb-v2
    local kernel_version="${2:-v6.12}"  # Default to stable 6.12
    local download_dir=$(mktemp -d)
    local success=0

    # Determine the actual directory name (strip parent paths)
    local dir_name=$(basename "$target_dir")

    echo -e "${CYAN}  • Downloading $dir_name from kernel $kernel_version...${NC}"

    # Method 1: Git sparse checkout (fastest, minimal download)
    if command -v git &>/dev/null; then
        (
            cd "$download_dir"
            git clone --depth 1 --filter=blob:none --sparse \
                https://github.com/torvalds/linux.git linux 2>/dev/null
            cd linux
            git sparse-checkout set "drivers/media/$target_dir" 2>/dev/null
        ) &>/dev/null

        if [ -d "$download_dir/linux/drivers/media/$target_dir" ]; then
            # Check if actual source files exist (not just Kconfig)
            local test_file=""
            case "$dir_name" in
                dvb-frontends) test_file="stv090x.c" ;;
                tuners) test_file="si2157.c" ;;
                dvb-usb-v2) test_file="dvb_usb_core.c" ;;
            esac

            if [ -f "$download_dir/linux/drivers/media/$target_dir/$test_file" ]; then
                success=1
            fi
        fi
    fi

    # Method 2: Download tarball from cdn.kernel.org (fallback)
    if [ $success -eq 0 ] && command -v curl &>/dev/null; then
        echo -e "${YELLOW}    Sparse checkout failed, trying tarball download...${NC}"
        local kver="${kernel_version#v}"  # Remove 'v' prefix
        local tarball_url="https://cdn.kernel.org/pub/linux/kernel/v6.x/linux-${kver}.tar.xz"

        # Calculate strip components based on path depth
        local depth=$(echo "$target_dir" | tr '/' '\n' | wc -l)
        local strip=$((3 + depth))

        # Download just the specific directory using tar include pattern
        curl -sL "$tarball_url" 2>/dev/null | \
            tar -xJ --strip-components=$strip \
                -C "$download_dir" \
                "linux-${kver}/drivers/media/$target_dir" 2>/dev/null

        if [ -d "$download_dir" ] && ls "$download_dir"/*.c &>/dev/null; then
            mkdir -p "$download_dir/linux/drivers/media/$target_dir"
            mv "$download_dir"/*.c "$download_dir"/*.h "$download_dir"/Kconfig "$download_dir"/Makefile \
               "$download_dir/linux/drivers/media/$target_dir/" 2>/dev/null
            success=1
        fi
    fi

    if [ $success -eq 1 ]; then
        # Return path to downloaded files
        echo "$download_dir/linux/drivers/media/$target_dir"
        return 0
    else
        rm -rf "$download_dir"
        return 1
    fi
}

#######################################
# Generate Makefile
#######################################
generate_makefile() {
    echo -e "${CYAN}${BOLD}═══════════════════════════════════════════════════${NC}"
    echo -e "${CYAN}${BOLD}  Generating Makefile${NC}"
    echo -e "${CYAN}${BOLD}═══════════════════════════════════════════════════${NC}"
    echo

    local makefile="$SCRIPT_DIR/Makefile"
    local backup="$SCRIPT_DIR/Makefile.backup.$(date +%s)"

    # Backup existing
    if [ -f "$makefile" ]; then
        cp "$makefile" "$backup"
        echo -e "${YELLOW}  • Backed up to $(basename "$backup")${NC}"
    fi

    # Determine what to build based on enabled devices
    local need_tbsecp3=0
    local need_ddbridge=0
    local need_usb=0

    for dev in "${!DEVICE_ENABLED[@]}"; do
        if [ "${DEVICE_ENABLED[$dev]}" = "1" ]; then
            local deps="${DEVICE_DEPS[$dev]}"
            if [[ "$deps" == *"tbsecp3"* ]]; then
                need_tbsecp3=1
            fi
            if [[ "$deps" == *"ddbridge"* ]]; then
                need_ddbridge=1
            fi
            if [[ "$deps" == *"dvb-usb-v2"* ]]; then
                need_usb=1
            fi
        fi
    done

    # Determine kernel source path
    local kernel_base=""
    if [ -n "$EXTERNAL_SOURCE_TREE" ]; then
        kernel_base="$EXTERNAL_SOURCE_TREE"
    else
        kernel_base="/lib/modules/$(uname -r)/build"
    fi

    # Copy dvb-frontends from kernel sources only if directory is missing
    # If dvb-frontends exists with source files, use it as-is (from repository or previous copy)
    if [ ! -d "$SCRIPT_DIR/dvb-frontends" ] || [ ! -f "$SCRIPT_DIR/dvb-frontends/stv090x.c" ]; then
        local kernel_fe_path="$kernel_base/drivers/media/dvb-frontends"
        # Check if kernel has actual source files, not just Kconfig/Makefile
        if [ -d "$kernel_fe_path" ] && [ -f "$kernel_fe_path/stv090x.c" ]; then
            echo -e "${CYAN}  • Copying dvb-frontends from kernel sources...${NC}"
            # Backup TBS and DD-specific files if they exist
            local custom_backup=""
            if [ -d "$SCRIPT_DIR/dvb-frontends" ]; then
                custom_backup=$(mktemp -d)
                # TBS directories
                [ -d "$SCRIPT_DIR/dvb-frontends/stid135" ] && cp -a "$SCRIPT_DIR/dvb-frontends/stid135" "$custom_backup/"
                # TBS and DD-specific files (use find to properly handle patterns)
                cd "$SCRIPT_DIR/dvb-frontends"
                for pattern in 'tas2101.*' 'tas2971.*' 'm88rs6060*.*' 'stv091x*.*' 'cxd2878.*' 'gx1133.*' 'mxl58x.*' 'si2183*.*' 'avl6882.*' 'gx1503.*' 'mtv23x.*' 'mn88436.*' 'lnbh29.*' 'neumo-scan.*' 'cypress_firmware.*' 'tda18271c2dd.*' 'stv0910.*' 'stv6111.*' 'mxl5xx.*' 'cxd2843.*' 'cxd2099.*' 'stv0367dd.*' 'tda18212dd.*' 'drxk.*' 'drxk_hard.*' 'lnbh25.*' 'lnbp21.*' 'stv090x.*' 'stv6110x.*' 'si2168.*'; do
                    for file in $pattern; do
                        [ -f "$file" ] && cp -a "$file" "$custom_backup/" 2>/dev/null
                    done
                done
                cd - > /dev/null
            fi
            # Copy kernel frontends
            rm -rf "$SCRIPT_DIR/dvb-frontends"
            cp -a "$kernel_fe_path" "$SCRIPT_DIR/dvb-frontends"
            # Restore custom files (TBS + DD)
            if [ -n "$custom_backup" ] && [ -d "$custom_backup" ]; then
                cp -a "$custom_backup"/* "$SCRIPT_DIR/dvb-frontends/" 2>/dev/null
                rm -rf "$custom_backup"
            fi
            # Generate our own Makefile for out-of-tree build
            cat > "$SCRIPT_DIR/dvb-frontends/Makefile" << 'FEMAKE'
# DVB Frontends Makefile for lsdvb-driver out-of-tree build
# Auto-generated by driver-select.sh - builds all available frontends

FE_MODULES :=

# Standard kernel frontends (check if source exists)
ifneq ($(wildcard $(src)/stv090x.c),)
  CONFIG_DVB_STV090x := m
  FE_MODULES += stv090x.o
endif
ifneq ($(wildcard $(src)/stv6110x.c),)
  CONFIG_DVB_STV6110x := m
  FE_MODULES += stv6110x.o
endif
ifneq ($(wildcard $(src)/stv0910.c),)
  CONFIG_DVB_STV0910 := m
  FE_MODULES += stv0910.o
endif
ifneq ($(wildcard $(src)/stv6111.c),)
  CONFIG_DVB_STV6111 := m
  FE_MODULES += stv6111.o
endif
ifneq ($(wildcard $(src)/lnbp21.c),)
  CONFIG_DVB_LNBP21 := m
  FE_MODULES += lnbp21.o
endif
ifneq ($(wildcard $(src)/lnbh25.c),)
  CONFIG_DVB_LNBH25 := m
  FE_MODULES += lnbh25.o
endif
ifneq ($(wildcard $(src)/drxk_hard.c),)
  CONFIG_DVB_DRXK := m
  drxk-objs := drxk_hard.o
  FE_MODULES += drxk.o
endif
ifneq ($(wildcard $(src)/cxd2841er.c),)
  CONFIG_DVB_CXD2841ER := m
  FE_MODULES += cxd2841er.o
endif
ifneq ($(wildcard $(src)/m88ds3103.c),)
  CONFIG_DVB_M88DS3103 := m
  FE_MODULES += m88ds3103.o
endif
ifneq ($(wildcard $(src)/si2168.c),)
  CONFIG_DVB_SI2168 := m
  FE_MODULES += si2168.o
endif

# TBS-specific frontends
ifneq ($(wildcard $(src)/stid135),)
  CONFIG_DVB_STID135 := m
  FE_MODULES += stid135/
endif
ifneq ($(wildcard $(src)/tas2101.c),)
  CONFIG_DVB_TAS2101 := m
  FE_MODULES += tas2101.o
endif
ifneq ($(wildcard $(src)/tas2971.c),)
  CONFIG_DVB_TAS2971 := m
  FE_MODULES += tas2971.o
endif
ifneq ($(wildcard $(src)/m88rs6060_drv.c),)
  CONFIG_DVB_M88RS6060 := m
  m88rs6060-objs := m88rs6060_drv.o m88rs6060_fft.o m88rs6060_si5351.o neumo-scan.o
  FE_MODULES += m88rs6060.o
endif
ifneq ($(wildcard $(src)/stv091x_drv.c),)
  CONFIG_DVB_STV091X := m
  stv091x-objs := stv091x_chip.o stv091x_drv.o
  FE_MODULES += stv091x.o
endif
ifneq ($(wildcard $(src)/cxd2878.c),)
  CONFIG_DVB_CXD2878 := m
  FE_MODULES += cxd2878.o
endif
ifneq ($(wildcard $(src)/gx1133.c),)
  CONFIG_DVB_GX1133 := m
  FE_MODULES += gx1133.o
endif
ifneq ($(wildcard $(src)/mxl58x.c),)
  CONFIG_DVB_MXL58X := m
  FE_MODULES += mxl58x.o
endif
ifneq ($(wildcard $(src)/si2183_drv.c),)
  CONFIG_DVB_SI2183 := m
  si2183-objs := si2183_drv.o si2183_blindscan.o neumo-scan.o
  FE_MODULES += si2183.o
endif
ifneq ($(wildcard $(src)/avl6882.c),)
  CONFIG_DVB_AVL6882 := m
  FE_MODULES += avl6882.o
endif
ifneq ($(wildcard $(src)/gx1503.c),)
  CONFIG_DVB_GX1503 := m
  FE_MODULES += gx1503.o
endif
ifneq ($(wildcard $(src)/mtv23x.c),)
  CONFIG_DVB_MTV23X := m
  FE_MODULES += mtv23x.o
endif
ifneq ($(wildcard $(src)/lnbh29.c),)
  CONFIG_DVB_LNBH29 := m
  FE_MODULES += lnbh29.o
endif
ifneq ($(wildcard $(src)/cypress_firmware.c),)
  CONFIG_DVB_CYPRESS_FIRMWARE := m
  FE_MODULES += cypress_firmware.o
endif

obj-m := $(FE_MODULES)

ccflags-y += -I$(src)

# Suppress warnings for legacy TBS drivers
CFLAGS_cxd2878.o := -Wno-unused-function -Wno-switch -Wno-unused-variable -Wno-unused-value -Wno-discarded-qualifiers -Wno-enum-compare
CFLAGS_mxl58x.o := -Wno-unused-function -Wno-enum-compare -Wno-misleading-indentation -Wno-unused-variable -Wno-implicit-fallthrough -Wno-discarded-qualifiers -Wno-format
CFLAGS_gx1133.o := -Wno-unused-function -Wno-switch -Wno-enum-compare -Wno-unused-label -Wno-misleading-indentation -Wno-uninitialized
CFLAGS_tas2101.o := -Wno-unused-function -Wno-enum-compare -Wno-unused-label -Wno-switch
CFLAGS_tas2971.o := -Wno-unused-function -Wno-enum-compare -Wno-unused-label -Wno-unused-variable
CFLAGS_avl6882.o := -Wno-unused-function -Wno-unused-variable
CFLAGS_gx1503.o := -Wno-unused-function -Wno-unused-variable
CFLAGS_mtv23x.o := -Wno-unused-function -Wno-unused-variable
CFLAGS_stv091x_chip.o := -Wno-unused-function
CFLAGS_stv091x_drv.o := -Wno-unused-function
CFLAGS_m88rs6060_si5351.o := -Wno-unused-function
FEMAKE
            touch "$SCRIPT_DIR/dvb-frontends/.from_kernel"
            echo -e "${GREEN}  ✓ dvb-frontends copied from kernel sources${NC}"
        elif [ ! -d "$SCRIPT_DIR/dvb-frontends" ] || [ ! -f "$SCRIPT_DIR/dvb-frontends/stv090x.c" ]; then
            # Try to download from kernel git repository (directory missing or incomplete)
            echo -e "${YELLOW}  • No local kernel source, attempting download...${NC}"
            local downloaded_fe_path=$(download_kernel_dvb_sources "dvb-frontends")
            if [ $? -eq 0 ] && [ -d "$downloaded_fe_path" ]; then
                cp -a "$downloaded_fe_path" "$SCRIPT_DIR/dvb-frontends"
                # Clean up temp dir (parent of downloaded path)
                rm -rf "$(dirname "$(dirname "$(dirname "$downloaded_fe_path")")")"
                # Generate Makefile
                cat > "$SCRIPT_DIR/dvb-frontends/Makefile" << 'DLMAKE'
# DVB Frontends Makefile - downloaded from kernel sources
FE_MODULES :=
ifneq ($(wildcard $(src)/stv090x.c),)
  CONFIG_DVB_STV090x := m
  FE_MODULES += stv090x.o
endif
ifneq ($(wildcard $(src)/stv6110x.c),)
  CONFIG_DVB_STV6110x := m
  FE_MODULES += stv6110x.o
endif
ifneq ($(wildcard $(src)/stv0910.c),)
  CONFIG_DVB_STV0910 := m
  FE_MODULES += stv0910.o
endif
ifneq ($(wildcard $(src)/stv6111.c),)
  CONFIG_DVB_STV6111 := m
  FE_MODULES += stv6111.o
endif
ifneq ($(wildcard $(src)/lnbp21.c),)
  CONFIG_DVB_LNBP21 := m
  FE_MODULES += lnbp21.o
endif
ifneq ($(wildcard $(src)/lnbh25.c),)
  CONFIG_DVB_LNBH25 := m
  FE_MODULES += lnbh25.o
endif
ifneq ($(wildcard $(src)/drxk_hard.c),)
  CONFIG_DVB_DRXK := m
  drxk-objs := drxk_hard.o
  FE_MODULES += drxk.o
endif
ifneq ($(wildcard $(src)/cxd2841er.c),)
  CONFIG_DVB_CXD2841ER := m
  FE_MODULES += cxd2841er.o
endif
ifneq ($(wildcard $(src)/m88ds3103.c),)
  CONFIG_DVB_M88DS3103 := m
  FE_MODULES += m88ds3103.o
endif
ifneq ($(wildcard $(src)/si2168.c),)
  CONFIG_DVB_SI2168 := m
  FE_MODULES += si2168.o
endif
obj-m := $(FE_MODULES)
ccflags-y += -I$(src)
DLMAKE
                touch "$SCRIPT_DIR/dvb-frontends/.from_kernel"
                echo -e "${GREEN}  ✓ dvb-frontends downloaded from kernel repository${NC}"
            else
                echo -e "${RED}  ✗ dvb-frontends directory missing and download failed${NC}"
                echo -e "${YELLOW}    Please copy dvb-frontends from another system or install full kernel source${NC}"
            fi
        fi
    else
        echo -e "${GREEN}  ✓ Using existing dvb-frontends (from repository)${NC}"
    fi

    # Copy tuners from kernel sources only if directory is missing
    # If tuners exists with source files, use it as-is (from repository or previous copy)
    if [ ! -d "$SCRIPT_DIR/tuners" ] || [ ! -f "$SCRIPT_DIR/tuners/si2157.c" ]; then
        local kernel_tuner_path="$kernel_base/drivers/media/tuners"
        # Check if kernel has actual source files
        if [ -d "$kernel_tuner_path" ] && [ -f "$kernel_tuner_path/si2157.c" ]; then
            echo -e "${CYAN}  • Copying tuners from kernel sources...${NC}"
            # Backup TBS-specific files if they exist
            local tuner_backup=""
            if [ -d "$SCRIPT_DIR/tuners" ]; then
                tuner_backup=$(mktemp -d)
                cd "$SCRIPT_DIR/tuners"
                for pattern in 'av201x.*' 'mxl603.*' 'rda5816.*' 'stv6120.*' 'r848.*' 'r850.*'; do
                    for file in $pattern; do
                        [ -f "$file" ] && cp -a "$file" "$tuner_backup/" 2>/dev/null
                    done
                done
                cd - > /dev/null
            fi
            # Copy kernel tuners
            rm -rf "$SCRIPT_DIR/tuners"
            cp -a "$kernel_tuner_path" "$SCRIPT_DIR/tuners"
            # Restore TBS-specific files
            if [ -n "$tuner_backup" ] && [ -d "$tuner_backup" ]; then
                cp -a "$tuner_backup"/* "$SCRIPT_DIR/tuners/" 2>/dev/null
                rm -rf "$tuner_backup"
            fi
            # Generate our own Makefile for out-of-tree build
            cat > "$SCRIPT_DIR/tuners/Makefile" << 'TUNERMAKE'
# Tuners Makefile for lsdvb-driver out-of-tree build
# Auto-generated by driver-select.sh

# Enable all tuners that have source files present
TUNER_MODULES :=

# Check which tuner source files exist and enable them
ifneq ($(wildcard $(src)/si2157.c),)
  CONFIG_MEDIA_TUNER_SI2157 := m
  TUNER_MODULES += si2157.o
endif
ifneq ($(wildcard $(src)/tda18271-fe.c),)
  CONFIG_MEDIA_TUNER_TDA18271 := m
  tda18271-objs := tda18271-maps.o tda18271-common.o tda18271-fe.o
  TUNER_MODULES += tda18271.o
endif
ifneq ($(wildcard $(src)/r820t.c),)
  CONFIG_MEDIA_TUNER_R820T := m
  TUNER_MODULES += r820t.o
endif
ifneq ($(wildcard $(src)/xc5000.c),)
  CONFIG_MEDIA_TUNER_XC5000 := m
  TUNER_MODULES += xc5000.o
endif

# TBS-specific tuners (always enabled if present)
ifneq ($(wildcard $(src)/av201x.c),)
  CONFIG_MEDIA_TUNER_AV201X := m
  TUNER_MODULES += av201x.o
endif
ifneq ($(wildcard $(src)/mxl603.c),)
  CONFIG_MEDIA_TUNER_MXL603 := m
  TUNER_MODULES += mxl603.o
endif
ifneq ($(wildcard $(src)/rda5816.c),)
  CONFIG_MEDIA_TUNER_RDA5816 := m
  TUNER_MODULES += rda5816.o
endif
ifneq ($(wildcard $(src)/stv6120.c),)
  CONFIG_MEDIA_TUNER_STV6120 := m
  TUNER_MODULES += stv6120.o
endif
ifneq ($(wildcard $(src)/r848.c),)
  CONFIG_MEDIA_TUNER_R848 := m
  TUNER_MODULES += r848.o
endif
ifneq ($(wildcard $(src)/r850.c),)
  CONFIG_MEDIA_TUNER_R850 := m
  TUNER_MODULES += r850.o
endif

obj-m := $(TUNER_MODULES)

ccflags-y += -I$(src)/../dvb-frontends

# Suppress warnings for legacy drivers
CFLAGS_r848.o := -Wno-unused-function -Wno-unused-variable
CFLAGS_r850.o := -Wno-unused-function -Wno-unused-variable
CFLAGS_mxl603.o := -Wno-unused-function -Wno-unused-variable
TUNERMAKE
            touch "$SCRIPT_DIR/tuners/.from_kernel"
            echo -e "${GREEN}  ✓ tuners copied from kernel sources${NC}"
        elif [ ! -d "$SCRIPT_DIR/tuners" ] || [ ! -f "$SCRIPT_DIR/tuners/si2157.c" ]; then
            # Try to download from kernel git repository
            echo -e "${YELLOW}  • No local kernel source, attempting download...${NC}"
            local downloaded_tuner_path=$(download_kernel_dvb_sources "tuners")
            if [ $? -eq 0 ] && [ -d "$downloaded_tuner_path" ]; then
                cp -a "$downloaded_tuner_path" "$SCRIPT_DIR/tuners"
                # Clean up temp dir
                rm -rf "$(dirname "$(dirname "$(dirname "$downloaded_tuner_path")")")"
                # Generate Makefile
                cat > "$SCRIPT_DIR/tuners/Makefile" << 'DLTUNERMAKE'
# Tuners Makefile - downloaded from kernel sources
TUNER_MODULES :=
ifneq ($(wildcard $(src)/si2157.c),)
  CONFIG_MEDIA_TUNER_SI2157 := m
  TUNER_MODULES += si2157.o
endif
ifneq ($(wildcard $(src)/tda18271-fe.c),)
  CONFIG_MEDIA_TUNER_TDA18271 := m
  tda18271-objs := tda18271-maps.o tda18271-common.o tda18271-fe.o
  TUNER_MODULES += tda18271.o
endif
ifneq ($(wildcard $(src)/r820t.c),)
  CONFIG_MEDIA_TUNER_R820T := m
  TUNER_MODULES += r820t.o
endif
ifneq ($(wildcard $(src)/xc5000.c),)
  CONFIG_MEDIA_TUNER_XC5000 := m
  TUNER_MODULES += xc5000.o
endif
obj-m := $(TUNER_MODULES)
ccflags-y += -I$(src)/../dvb-frontends
DLTUNERMAKE
                touch "$SCRIPT_DIR/tuners/.from_kernel"
                echo -e "${GREEN}  ✓ tuners downloaded from kernel repository${NC}"
            else
                echo -e "${RED}  ✗ tuners directory missing and download failed${NC}"
                echo -e "${YELLOW}    Please copy tuners from another system or install full kernel source${NC}"
            fi
        fi
    else
        echo -e "${GREEN}  ✓ Using existing tuners (from repository)${NC}"
    fi

    # Copy dvb-usb-v2 from kernel sources if USB devices selected
    if [ $need_usb -eq 1 ] && [ ! -d "$SCRIPT_DIR/dvb-usb-v2" ]; then
        local kernel_usb_path="$kernel_base/drivers/media/usb/dvb-usb-v2"
        if [ -d "$kernel_usb_path" ]; then
            echo -e "${CYAN}  • Copying dvb-usb-v2 from kernel sources...${NC}"
            cp -a "$kernel_usb_path" "$SCRIPT_DIR/dvb-usb-v2"
            # Generate our own Makefile for out-of-tree build
            cat > "$SCRIPT_DIR/dvb-usb-v2/Makefile" << 'USBMAKE'
# dvb-usb-v2 Makefile for lsdvb-driver out-of-tree build
# Auto-generated by driver-select.sh

USB_MODULES :=

# Core USB DVB module
ifneq ($(wildcard $(src)/dvb_usb_core.c),)
  CONFIG_DVB_USB_V2 := m
  dvb_usb_v2-objs := dvb_usb_core.o dvb_usb_urb.o usb_urb.o
  USB_MODULES += dvb_usb_v2.o
endif

# Individual USB adapters (check if source exists)
ifneq ($(wildcard $(src)/af9015.c),)
  CONFIG_DVB_USB_AF9015 := m
  USB_MODULES += af9015.o
endif
ifneq ($(wildcard $(src)/af9035.c),)
  CONFIG_DVB_USB_AF9035 := m
  USB_MODULES += af9035.o
endif
ifneq ($(wildcard $(src)/anysee.c),)
  CONFIG_DVB_USB_ANYSEE := m
  USB_MODULES += anysee.o
endif
ifneq ($(wildcard $(src)/au6610.c),)
  CONFIG_DVB_USB_AU6610 := m
  USB_MODULES += au6610.o
endif
ifneq ($(wildcard $(src)/az6007.c),)
  CONFIG_DVB_USB_AZ6007 := m
  USB_MODULES += az6007.o
endif
ifneq ($(wildcard $(src)/ce6230.c),)
  CONFIG_DVB_USB_CE6230 := m
  USB_MODULES += ce6230.o
endif
ifneq ($(wildcard $(src)/dvbsky.c),)
  CONFIG_DVB_USB_DVBSKY := m
  USB_MODULES += dvbsky.o
endif
ifneq ($(wildcard $(src)/ec168.c),)
  CONFIG_DVB_USB_EC168 := m
  USB_MODULES += ec168.o
endif
ifneq ($(wildcard $(src)/gl861.c),)
  CONFIG_DVB_USB_GL861 := m
  USB_MODULES += gl861.o
endif
ifneq ($(wildcard $(src)/lmedm04.c),)
  CONFIG_DVB_USB_LME2510 := m
  USB_MODULES += lmedm04.o
endif
ifneq ($(wildcard $(src)/mxl111sf.c),)
  CONFIG_DVB_USB_MXL111SF := m
  mxl111sf-objs := mxl111sf.o mxl111sf-phy.o mxl111sf-i2c.o mxl111sf-gpio.o mxl111sf-demod.o mxl111sf-tuner.o
  USB_MODULES += mxl111sf.o
endif
ifneq ($(wildcard $(src)/rtl28xxu.c),)
  CONFIG_DVB_USB_RTL28XXU := m
  USB_MODULES += rtl28xxu.o
endif
ifneq ($(wildcard $(src)/zd1301.c),)
  CONFIG_DVB_USB_ZD1301 := m
  USB_MODULES += zd1301.o
endif

obj-m := $(USB_MODULES)

ccflags-y += -I$(src)/../dvb-frontends
ccflags-y += -I$(src)/../tuners
USBMAKE
            touch "$SCRIPT_DIR/dvb-usb-v2/.from_kernel"
            echo -e "${GREEN}  ✓ dvb-usb-v2 copied from kernel sources${NC}"
        else
            # Try to download from kernel git repository
            echo -e "${YELLOW}  • No local kernel source for dvb-usb-v2, attempting download...${NC}"
            local downloaded_usb_path=$(download_kernel_dvb_sources "usb/dvb-usb-v2")
            if [ $? -eq 0 ] && [ -d "$downloaded_usb_path" ]; then
                cp -a "$downloaded_usb_path" "$SCRIPT_DIR/dvb-usb-v2"
                # Clean up temp dir
                rm -rf "$(dirname "$(dirname "$(dirname "$(dirname "$downloaded_usb_path")")")")"
                # Generate Makefile
                cat > "$SCRIPT_DIR/dvb-usb-v2/Makefile" << 'DLUSBMAKE'
# dvb-usb-v2 Makefile - downloaded from kernel sources
USB_MODULES :=
ifneq ($(wildcard $(src)/dvb_usb_core.c),)
  CONFIG_DVB_USB_V2 := m
  dvb_usb_v2-objs := dvb_usb_core.o dvb_usb_urb.o usb_urb.o
  USB_MODULES += dvb_usb_v2.o
endif
ifneq ($(wildcard $(src)/rtl28xxu.c),)
  CONFIG_DVB_USB_RTL28XXU := m
  USB_MODULES += rtl28xxu.o
endif
ifneq ($(wildcard $(src)/dvbsky.c),)
  CONFIG_DVB_USB_DVBSKY := m
  USB_MODULES += dvbsky.o
endif
obj-m := $(USB_MODULES)
ccflags-y += -I$(src)/../dvb-frontends
ccflags-y += -I$(src)/../tuners
DLUSBMAKE
                touch "$SCRIPT_DIR/dvb-usb-v2/.from_kernel"
                echo -e "${GREEN}  ✓ dvb-usb-v2 downloaded from kernel repository${NC}"
            else
                echo -e "${RED}  ✗ Cannot find kernel dvb-usb-v2 and download failed${NC}"
                echo -e "${YELLOW}    USB DVB support will not be available${NC}"
                need_usb=0
            fi
        fi
    fi

    # Generate Makefile
    cat > "$makefile" << EOF
#
# lsdvb-driver: Unified DVB Driver Package
# Generated by driver-select-v2.sh
#

EOF

    # Add KDIR with custom kernel source if set
    if [ -n "$EXTERNAL_SOURCE_TREE" ]; then
        echo "# Custom kernel source tree" >> "$makefile"
        echo "KDIR := $EXTERNAL_SOURCE_TREE" >> "$makefile"
    else
        echo "KDIR ?= /lib/modules/\$(shell uname -r)/build" >> "$makefile"
    fi

    cat >> "$makefile" << 'EOF'
PWD := $(shell pwd)

# Module build order
EOF

    echo "obj-m := dvb-core/" >> "$makefile"
    echo "obj-m += tuners/" >> "$makefile"
    echo "obj-m += dvb-frontends/" >> "$makefile"

    if [ $need_usb -eq 1 ]; then
        echo "obj-m += dvb-usb-v2/" >> "$makefile"
    else
        echo "# obj-m += dvb-usb-v2/  # Disabled" >> "$makefile"
    fi

    if [ $need_tbsecp3 -eq 1 ]; then
        echo "obj-m += tbsecp3/" >> "$makefile"
    else
        echo "# obj-m += tbsecp3/  # Disabled" >> "$makefile"
    fi

    if [ $need_ddbridge -eq 1 ]; then
        echo "obj-m += ddbridge/" >> "$makefile"
    else
        echo "# obj-m += ddbridge/  # Disabled" >> "$makefile"
    fi

    cat >> "$makefile" << 'EOF'

KBUILD_EXTMOD = $(PWD)
NOSTDINC_FLAGS = --include=$(KBUILD_EXTMOD)/include/dd_compat.h \
                 -I$(KBUILD_EXTMOD)/include \
                 -I$(KBUILD_EXTMOD)/include/uapi

export NOSTDINC_FLAGS

.PHONY: all modules clean install help

all: modules

modules:
	@echo "Building lsdvb-driver..."
	$(MAKE) -C $(KDIR) M=$(PWD) NOSTDINC_FLAGS="$(NOSTDINC_FLAGS)" modules

clean:
	@echo "Cleaning..."
	$(MAKE) -C $(KDIR) M=$(PWD) clean
	find . -name "*.o" -o -name "*.ko" -o -name "*.mod.c" -o -name ".*.cmd" | xargs rm -f
	rm -rf .tmp_versions Module.symvers modules.order

install: modules
	@echo "Installing modules..."
	$(MAKE) -C $(KDIR) M=$(PWD) INSTALL_MOD_DIR=extra/lsdvb modules_install
	depmod -a

help:
	@echo "lsdvb-driver - Custom Configuration"
	@echo "Targets: all, clean, install, help"
EOF

    echo -e "${GREEN}  ✓ Makefile generated${NC}"
    echo
    echo -e "${WHITE}Configuration:${NC}"
    [ $need_tbsecp3 -eq 1 ] && echo -e "  ${GREEN}✓${NC} TBS drivers"
    [ $need_ddbridge -eq 1 ] && echo -e "  ${GREEN}✓${NC} Digital Devices drivers"
    [ $need_usb -eq 1 ] && echo -e "  ${GREEN}✓${NC} USB DVB drivers"

    if [ -n "$EXTERNAL_SOURCE_TREE" ]; then
        echo
        echo -e "${CYAN}Kernel source:${NC}"
        echo -e "  ${YELLOW}Custom: $EXTERNAL_SOURCE_TREE${NC}"
    fi
}

#######################################
# Configure I2C Speed for TBS Cards
#######################################
configure_i2c_speed() {
    echo -e "${CYAN}${BOLD}═══════════════════════════════════════════════════${NC}"
    echo -e "${CYAN}${BOLD}  TBS I2C Speed Configuration${NC}"
    echo -e "${CYAN}${BOLD}═══════════════════════════════════════════════════${NC}"
    echo

    # Detect TBS cards
    local tbs_cards=()
    local tbs_macs=()

    if lsmod | grep -q tbsecp3; then
        echo -e "${GREEN}✓ tbsecp3 module is loaded${NC}"
        echo

        # Get card info from dmesg
        local card_info=$(dmesg | grep -i "tbsecp3.*MAC address" | tail -8)

        if [ -n "$card_info" ]; then
            echo -e "${WHITE}Detected TBS Cards:${NC}"
            echo "$card_info" | while read line; do
                local mac=$(echo "$line" | grep -oP 'MAC address \K[0-9a-f:]+')
                if [ -n "$mac" ]; then
                    # Convert MAC to hex format
                    local hex_mac="0x$(echo "$mac" | tr -d ':')"
                    tbs_macs+=("$hex_mac")
                    echo -e "  ${CYAN}• MAC: $mac ($hex_mac)${NC}"
                fi
            done
            echo
        else
            echo -e "${YELLOW}⚠ No TBS cards detected in dmesg${NC}"
            echo
        fi
    else
        echo -e "${YELLOW}⚠ tbsecp3 module not loaded${NC}"
        echo
    fi

    echo -e "${WHITE}I2C Speed Values:${NC}"
    echo -e "  Formula: i2c_speed (kHz) = 125000/4/baud/2/4"
    echo -e "  ${GREEN}9${NC}   - 434 kHz  (RECOMMENDED - most reliable)"
    echo -e "  ${YELLOW}4${NC}   - 977 kHz  (FAST - may cause NACK errors)"
    echo -e "  ${YELLOW}3${NC}   - 1302 kHz (VERY FAST - may cause errors)"
    echo -e "  ${YELLOW}39${NC}  - 100 kHz  (SLOW - standard I2C)"
    echo -e "  ${GRAY}Any positive integer is accepted${NC}"
    echo

    echo -e "${WHITE}Configuration Methods:${NC}"
    echo -e "  ${BOLD}1${NC} - Global (all TBS cards)"
    echo -e "  ${BOLD}2${NC} - Per specific card (by MAC address)"
    echo -e "  ${BOLD}3${NC} - View current configuration"
    echo -e "  ${BOLD}0${NC} - Cancel"
    echo

    read -p "Select method [0-3]: " method

    case $method in
        1)
            echo
            read -p "Enter global I2C speed (any integer, recommended: 9): " speed
            if [[ "$speed" =~ ^[0-9]+$ ]] && [ "$speed" -gt 0 ]; then
                echo -e "${CYAN}Setting global i2c_speed=$speed${NC}"
                echo "options tbsecp3 i2c_speed=$speed" | sudo tee /etc/modprobe.d/tbsecp3-i2c-speed.conf > /dev/null
                echo
                echo -e "${GREEN}✓ Configuration saved to /etc/modprobe.d/tbsecp3-i2c-speed.conf${NC}"
                echo -e "${YELLOW}  Run 'Reload Drivers' to apply changes${NC}"
            else
                echo -e "${RED}✗ Invalid speed value${NC}"
            fi
            ;;

        2)
            echo
            read -p "Enter MAC address (e.g., 0x00fe7494ab22): " mac
            read -p "Enter I2C speed (any integer, recommended: 9): " speed

            if [[ "$mac" =~ ^0x[0-9a-fA-F]+$ ]] && [[ "$speed" =~ ^[0-9]+$ ]] && [ "$speed" -gt 0 ]; then
                echo -e "${CYAN}Setting i2c_speed=$speed for MAC $mac${NC}"
                echo "options tbsecp3 i2c_speed_mac=\"$mac:$speed\"" | sudo tee /etc/modprobe.d/tbsecp3-i2c-speed.conf > /dev/null
                echo
                echo -e "${GREEN}✓ Configuration saved to /etc/modprobe.d/tbsecp3-i2c-speed.conf${NC}"
                echo -e "${YELLOW}  Run 'Reload Drivers' to apply changes${NC}"
            else
                echo -e "${RED}✗ Invalid MAC or speed value${NC}"
            fi
            ;;

        3)
            echo
            if [ -f /etc/modprobe.d/tbsecp3-i2c-speed.conf ]; then
                echo -e "${WHITE}Current Configuration:${NC}"
                cat /etc/modprobe.d/tbsecp3-i2c-speed.conf
                echo

                if lsmod | grep -q tbsecp3; then
                    echo -e "${WHITE}Runtime Parameters:${NC}"
                    echo -n "  Global speed: "
                    cat /sys/module/tbsecp3/parameters/i2c_speed 2>/dev/null || echo "N/A"
                    echo

                    echo -e "${WHITE}Applied Settings (from dmesg):${NC}"
                    dmesg | grep "tbsecp3.*configured with i2c_speed" | tail -8
                fi
            else
                echo -e "${YELLOW}No configuration file found at /etc/modprobe.d/tbsecp3-i2c-speed.conf${NC}"
            fi
            ;;

        0|*)
            echo
            echo -e "${YELLOW}Cancelled${NC}"
            ;;
    esac
}

#######################################
# Reload TBS/DD Drivers
#######################################
reload_drivers() {
    echo -e "${CYAN}${BOLD}═══════════════════════════════════════════════════${NC}"
    echo -e "${CYAN}${BOLD}  Reload Drivers${NC}"
    echo -e "${CYAN}${BOLD}═══════════════════════════════════════════════════${NC}"
    echo

    echo -e "${WHITE}This will reload TBS and Digital Devices drivers${NC}"
    echo -e "${YELLOW}⚠ All DVB applications must be stopped first!${NC}"
    echo

    read -p "Continue? (y/n): " confirm
    if [[ ! "$confirm" =~ ^[Yy]$ ]]; then
        echo
        echo -e "${YELLOW}Cancelled${NC}"
        return
    fi

    echo
    echo -e "${WHITE}Stopping DVB applications...${NC}"
    sudo pkill -9 neumodvb 2>/dev/null || true
    sudo pkill -9 tvheadend 2>/dev/null || true
    sleep 1

    # Unload modules
    echo -e "${WHITE}Unloading modules...${NC}"

    # TBS modules
    if lsmod | grep -q tbsecp3; then
        echo -e "  ${CYAN}• Unloading tbsecp3...${NC}"
        sudo rmmod stid135 2>/dev/null || true
        sudo rmmod tbsecp3 2>/dev/null || true
    fi

    # DD modules
    if lsmod | grep -q ddbridge; then
        echo -e "  ${CYAN}• Unloading ddbridge...${NC}"
        sudo rmmod ddbridge 2>/dev/null || true
    fi

    sleep 1
    echo

    # Reload modules
    echo -e "${WHITE}Loading modules with new configuration...${NC}"

    # Load TBS if enabled
    for dev in "${!DEVICE_ENABLED[@]}"; do
        if [ "${DEVICE_ENABLED[$dev]}" = "1" ] && [ "$dev" = "tbs" ]; then
            if [ -f "$SCRIPT_DIR/tbsecp3/tbsecp3.ko" ]; then
                echo -e "  ${CYAN}• Loading tbsecp3...${NC}"
                sudo modprobe -r tbsecp3 2>/dev/null || true
                sudo modprobe tbsecp3 || sudo insmod "$SCRIPT_DIR/tbsecp3/tbsecp3.ko"

                if [ -f "$SCRIPT_DIR/dvb-frontends/stid135/stid135.ko" ]; then
                    echo -e "  ${CYAN}• Loading stid135...${NC}"
                    sudo modprobe stid135 || sudo insmod "$SCRIPT_DIR/dvb-frontends/stid135/stid135.ko"
                fi
            fi
        fi

        if [ "${DEVICE_ENABLED[$dev]}" = "1" ] && [ "$dev" = "dd" ]; then
            if [ -f "$SCRIPT_DIR/ddbridge/ddbridge.ko" ]; then
                echo -e "  ${CYAN}• Loading ddbridge...${NC}"
                sudo modprobe ddbridge || sudo insmod "$SCRIPT_DIR/ddbridge/ddbridge.ko"
            fi
        fi
    done

    sleep 2
    echo

    # Show results
    echo -e "${WHITE}Module Status:${NC}"
    lsmod | grep -E "tbsecp3|ddbridge|stid135" || echo -e "${YELLOW}  No TBS/DD modules loaded${NC}"
    echo

    echo -e "${WHITE}DVB Adapters:${NC}"
    ls -la /dev/dvb/ 2>/dev/null || echo -e "${YELLOW}  No DVB adapters found${NC}"
    echo

    # Show I2C speed configuration
    if lsmod | grep -q tbsecp3; then
        echo -e "${WHITE}I2C Speed Configuration (from dmesg):${NC}"
        dmesg | grep "tbsecp3.*configured with i2c_speed" | tail -8
        echo
    fi

    echo -e "${GREEN}${BOLD}✓ Driver reload complete${NC}"
}

#######################################
# Configure kernel modules
#######################################
configure_kernel_modules() {
    echo -e "${CYAN}${BOLD}═══════════════════════════════════════════════════${NC}"
    echo -e "${CYAN}${BOLD}  Kernel Modules Configuration${NC}"
    echo -e "${CYAN}${BOLD}═══════════════════════════════════════════════════${NC}"
    echo

    echo -e "${WHITE}${BOLD}Universal DVB Builder${NC}"
    echo -e "${GRAY}Build ANY kernel DVB driver with neumoDVB features${NC}"
    echo

    # Detect kernel source
    echo -e "${WHITE}Kernel Source Status:${NC}"
    if [ -x "$SCRIPT_DIR/scripts/detect-kernel-source.sh" ]; then
        KERNEL_SRC=$("$SCRIPT_DIR/scripts/detect-kernel-source.sh" 2>&1)
        DETECT_EXIT=$?

        if [ $DETECT_EXIT -eq 0 ]; then
            KERNEL_PATH=$(echo "$KERNEL_SRC" | tail -1)
            echo -e "  ${GREEN}✓ Found: $KERNEL_PATH${NC}"

            # Check if module database exists
            if [ -f "$SCRIPT_DIR/.kernel-modules-db.txt" ]; then
                local module_count=$(grep -c "^[^#]" "$SCRIPT_DIR/.kernel-modules-db.txt" 2>/dev/null || echo 0)
                echo -e "  ${GREEN}✓ Module database: $module_count modules available${NC}"
                echo

                # Show breakdown
                echo -e "${WHITE}Available Kernel Modules:${NC}"
                awk -F'|' '/^[^#]/ {print $1}' "$SCRIPT_DIR/.kernel-modules-db.txt" | sort | uniq -c | while read count cat; do
                    printf "  %-20s: %3d modules\n" "$cat" "$count"
                done
                echo
            else
                echo -e "  ${YELLOW}⚠ Module database not found${NC}"
                echo
            fi
        else
            echo -e "  ${RED}✗ Kernel source not found${NC}"
            echo "$KERNEL_SRC" | grep -v "^$" | sed 's/^/  /'
            echo
        fi
    else
        echo -e "  ${RED}✗ detect-kernel-source.sh not found${NC}"
        echo
    fi

    # Menu options
    echo -e "${WHITE}${BOLD}Options:${NC}"
    echo -e "  ${BOLD}1${NC}) Verify kernel source"
    echo -e "  ${BOLD}2${NC}) Scan kernel modules (create/update database)"
    echo -e "  ${BOLD}3${NC}) View module database"
    echo -e "  ${BOLD}4${NC}) Test build a module"
    echo -e "  ${BOLD}Q${NC}) Back to main menu"
    echo

    read -p "Select option: " choice
    echo

    case $choice in
        1)
            echo -e "${CYAN}Verifying kernel source...${NC}"
            echo
            if [ -x "$SCRIPT_DIR/scripts/detect-kernel-source.sh" ]; then
                "$SCRIPT_DIR/scripts/detect-kernel-source.sh"
            fi
            ;;
        2)
            echo -e "${CYAN}Scanning kernel modules...${NC}"
            echo
            if [ -x "$SCRIPT_DIR/scripts/scan-kernel-modules.sh" ]; then
                "$SCRIPT_DIR/scripts/scan-kernel-modules.sh"
            else
                echo -e "${RED}✗ scan-kernel-modules.sh not found${NC}"
            fi
            ;;
        3)
            echo -e "${CYAN}Module Database:${NC}"
            echo
            if [ -f "$SCRIPT_DIR/.kernel-modules-db.txt" ]; then
                head -n 50 "$SCRIPT_DIR/.kernel-modules-db.txt"
                local total=$(grep -c "^[^#]" "$SCRIPT_DIR/.kernel-modules-db.txt")
                echo
                echo -e "${GRAY}... (showing first 50 lines of $total total modules)${NC}"
            else
                echo -e "${RED}✗ Database not found. Run option 2 to scan.${NC}"
            fi
            ;;
        4)
            echo -e "${CYAN}Test Build Module${NC}"
            echo
            echo -e "${WHITE}Example modules to try:${NC}"
            echo -e "  • drivers/media/dvb-frontends/af9013"
            echo -e "  • drivers/media/tuners/mxl5007t"
            echo -e "  • drivers/media/usb/dvb-usb/dvb-usb-dvb"
            echo
            read -p "Enter module path: " module_path

            if [ -n "$module_path" ]; then
                echo
                if [ -x "$SCRIPT_DIR/scripts/build-kernel-module.sh" ]; then
                    "$SCRIPT_DIR/scripts/build-kernel-module.sh" "$module_path"
                else
                    echo -e "${RED}✗ build-kernel-module.sh not found${NC}"
                fi
            fi
            ;;
        q|Q)
            return
            ;;
        *)
            echo -e "${YELLOW}Invalid option${NC}"
            ;;
    esac
}

#######################################
# Build drivers
#######################################
build_drivers() {
    echo -e "${CYAN}${BOLD}═══════════════════════════════════════════════════${NC}"
    echo -e "${CYAN}${BOLD}  Building Drivers${NC}"
    echo -e "${CYAN}${BOLD}═══════════════════════════════════════════════════${NC}"
    echo

    # Generate Makefile first
    generate_makefile
    echo

    # Build
    echo -e "${WHITE}Starting build...${NC}"
    echo

    if make -j$(nproc); then
        echo
        echo -e "${GREEN}${BOLD}✓ Build completed successfully!${NC}"
        echo

        read -p "Install modules? (y/n): " install_choice
        if [ "$install_choice" = "y" ] || [ "$install_choice" = "Y" ]; then
            echo
            if sudo make install; then
                echo
                echo -e "${GREEN}${BOLD}✓ Installation complete!${NC}"
            else
                echo -e "${RED}✗ Installation failed${NC}"
            fi
        fi
    else
        echo
        echo -e "${RED}✗ Build failed${NC}"
    fi
}

#######################################
# Save profile
#######################################
save_profile() {
    echo -e "${CYAN}${BOLD}═══════════════════════════════════════════════════${NC}"
    echo -e "${CYAN}${BOLD}  Save Configuration Profile${NC}"
    echo -e "${CYAN}${BOLD}═══════════════════════════════════════════════════${NC}"
    echo

    mkdir -p "$PROFILE_DIR"

    read -p "Profile name: " profile_name

    if [ -z "$profile_name" ]; then
        echo -e "${RED}✗ Profile name cannot be empty${NC}"
        return
    fi

    local profile_file="$PROFILE_DIR/${profile_name}.conf"

    {
        echo "# lsdvb-driver profile: $profile_name"
        echo "# Created: $(date)"
        echo

        # Save devices
        echo "# Devices"
        for dev in "${!DEVICE_ENABLED[@]}"; do
            echo "DEVICE_ENABLED[$dev]=${DEVICE_ENABLED[$dev]}"
        done
        echo

        # Save frontends
        echo "# Frontends"
        for fe in "${!FRONTEND_ENABLED[@]}"; do
            echo "FRONTEND_ENABLED[$fe]=${FRONTEND_ENABLED[$fe]}"
        done
        echo

        # Save tuners
        echo "# Tuners"
        for tu in "${!TUNER_ENABLED[@]}"; do
            echo "TUNER_ENABLED[$tu]=${TUNER_ENABLED[$tu]}"
        done
        echo

        # Save other
        echo "# Other"
        for ot in "${!OTHER_ENABLED[@]}"; do
            echo "OTHER_ENABLED[$ot]=${OTHER_ENABLED[$ot]}"
        done

    } > "$profile_file"

    echo -e "${GREEN}✓ Profile saved: $profile_name${NC}"
}

#######################################
# Load profile
#######################################
load_profile() {
    echo -e "${CYAN}${BOLD}═══════════════════════════════════════════════════${NC}"
    echo -e "${CYAN}${BOLD}  Load Configuration Profile${NC}"
    echo -e "${CYAN}${BOLD}═══════════════════════════════════════════════════${NC}"
    echo

    mkdir -p "$PROFILE_DIR"

    local profiles=("$PROFILE_DIR"/*.conf)

    if [ ! -e "${profiles[0]}" ]; then
        echo -e "${YELLOW}No saved profiles found${NC}"
        return
    fi

    echo "Available profiles:"
    echo

    local count=0
    for profile in "${profiles[@]}"; do
        count=$((count + 1))
        local name=$(basename "$profile" .conf)
        echo "  [$count] $name"
    done

    echo
    read -p "Select profile number: " choice

    if ! [[ "$choice" =~ ^[0-9]+$ ]] || [ "$choice" -lt 1 ] || [ "$choice" -gt $count ]; then
        echo -e "${RED}✗ Invalid selection${NC}"
        return
    fi

    local selected_profile="${profiles[$((choice - 1))]}"

    # Clear current selections
    for key in "${!DEVICE_ENABLED[@]}"; do
        DEVICE_ENABLED[$key]=0
    done
    for key in "${!FRONTEND_ENABLED[@]}"; do
        FRONTEND_ENABLED[$key]=0
    done
    for key in "${!TUNER_ENABLED[@]}"; do
        TUNER_ENABLED[$key]=0
    done

    # Load profile
    source "$selected_profile"

    echo -e "${GREEN}✓ Profile loaded: $(basename "$selected_profile" .conf)${NC}"
}

#######################################
# Download kernel source
#######################################
download_kernel_source() {
    echo -e "${CYAN}${BOLD}═══════════════════════════════════════════════════${NC}"
    echo -e "${CYAN}${BOLD}  Download Vanilla Kernel Source${NC}"
    echo -e "${CYAN}${BOLD}═══════════════════════════════════════════════════${NC}"
    echo

    # Check for required tools
    if ! command -v wget &> /dev/null && ! command -v curl &> /dev/null; then
        echo -e "${RED}✗ Neither wget nor curl found${NC}"
        echo "  Please install wget or curl first:"
        echo "  sudo apt install wget"
        return
    fi

    # Get current kernel version as suggestion
    local current_ver=$(uname -r | grep -oP '^\d+\.\d+\.\d+')

    echo "Enter kernel version to download:"
    echo "  Current kernel: $current_ver"
    echo "  Suggested: $current_ver (press Enter)"
    echo "  Or enter specific version (e.g., 6.16.12, 6.15.11)"
    echo
    read -p "Kernel version [$current_ver]: " kver

    # Use current version if empty
    if [ -z "$kver" ]; then
        kver="$current_ver"
    fi

    # Validate version format
    if ! [[ "$kver" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
        echo -e "${RED}✗ Invalid version format${NC}"
        echo "  Expected: X.Y.Z (e.g., 6.16.12)"
        return
    fi

    # Determine major version for URL
    local major_ver=$(echo "$kver" | cut -d. -f1)

    # Set destination
    local dest_dir="/usr/src/linux-$kver"
    local tarball="linux-$kver.tar.xz"
    local url="https://cdn.kernel.org/pub/linux/kernel/v${major_ver}.x/$tarball"

    echo
    echo "Download details:"
    echo "  Version: $kver"
    echo "  URL: $url"
    echo "  Destination: $dest_dir"
    echo

    # Check if already exists
    if [ -d "$dest_dir" ]; then
        echo -e "${YELLOW}⚠ Directory already exists: $dest_dir${NC}"
        read -p "Use existing directory? (y/n): " use_existing
        if [ "$use_existing" = "y" ] || [ "$use_existing" = "Y" ]; then
            EXTERNAL_SOURCE_TREE="$dest_dir"
            echo -e "${GREEN}✓ Using existing kernel source${NC}"
            return
        fi
    fi

    # Check if we need sudo for /usr/src
    if [ ! -w "/usr/src" ]; then
        echo -e "${YELLOW}⚠ /usr/src is not writable, sudo required${NC}"
        NEED_SUDO=1
    else
        NEED_SUDO=0
    fi

    read -p "Download and extract kernel source? (y/n): " confirm
    if [ "$confirm" != "y" ] && [ "$confirm" != "Y" ]; then
        echo "Cancelled"
        return
    fi

    echo
    echo "Downloading kernel $kver..."
    echo

    # Download
    local download_cmd
    if command -v wget &> /dev/null; then
        download_cmd="wget -c -O /tmp/$tarball $url"
    else
        download_cmd="curl -C - -o /tmp/$tarball $url"
    fi

    if ! eval "$download_cmd"; then
        echo -e "${RED}✗ Download failed${NC}"
        echo "  Check version exists at: https://www.kernel.org/"
        return
    fi

    echo
    echo "Extracting..."
    echo

    # Extract
    if [ $NEED_SUDO -eq 1 ]; then
        if ! sudo tar xf /tmp/$tarball -C /usr/src/; then
            echo -e "${RED}✗ Extraction failed${NC}"
            return
        fi
    else
        if ! tar xf /tmp/$tarball -C /usr/src/; then
            echo -e "${RED}✗ Extraction failed${NC}"
            return
        fi
    fi

    # Clean up tarball
    rm /tmp/$tarball

    echo -e "${GREEN}✓ Kernel source extracted to: $dest_dir${NC}"
    echo

    # Ask about configuration
    echo "Kernel source downloaded but not configured."
    echo
    echo "Options:"
    echo "  [1] Use as-is (may work for headers-only build)"
    echo "  [2] Configure now (opens menuconfig)"
    echo "  [3] Use default config (defconfig)"
    echo
    read -p "Select [1-3]: " config_choice

    case $config_choice in
        2)
            echo "Opening kernel configuration..."
            echo "IMPORTANT: Disable CONFIG_DVB_CORE to avoid conflicts"
            sleep 2
            (cd "$dest_dir" && make menuconfig)
            ;;
        3)
            echo "Generating default config..."
            (cd "$dest_dir" && make defconfig)
            # Try to disable DVB
            if [ -f "$dest_dir/.config" ]; then
                sed -i 's/^CONFIG_DVB_CORE=.*/# CONFIG_DVB_CORE is not set/' "$dest_dir/.config"
                echo -e "${GREEN}✓ Disabled DVB in kernel config${NC}"
            fi
            ;;
        *)
            echo "Skipping configuration"
            ;;
    esac

    EXTERNAL_SOURCE_TREE="$dest_dir"
    echo
    echo -e "${GREEN}✓ Kernel source ready: $EXTERNAL_SOURCE_TREE${NC}"
}

#######################################
# Browse kernel source tree
#######################################
browse_source_tree() {
    echo -e "${CYAN}${BOLD}═══════════════════════════════════════════════════${NC}"
    echo -e "${CYAN}${BOLD}  Kernel Source Tree Browser${NC}"
    echo -e "${CYAN}${BOLD}═══════════════════════════════════════════════════${NC}"
    echo

    if [ -n "$EXTERNAL_SOURCE_TREE" ]; then
        echo -e "${YELLOW}Current kernel source: $EXTERNAL_SOURCE_TREE${NC}"
        echo
        read -p "Change kernel source? (y/n): " change_choice
        if [ "$change_choice" != "y" ] && [ "$change_choice" != "Y" ]; then
            return
        fi
        echo
    fi

    echo "Select kernel source tree to build against:"
    echo
    echo "Options:"
    echo "  [1] Current running kernel (default)"
    echo "      /lib/modules/$(uname -r)/build"
    echo
    echo "  [2] Specific kernel version"
    echo "      /lib/modules/<version>/build"
    echo
    echo "  [3] Vanilla kernel source"
    echo "      /usr/src/linux-<version>"
    echo
    echo "  [4] Custom path"
    echo "      (enter full path)"
    echo
    echo "  [5] Download vanilla kernel source"
    echo "      (download from kernel.org)"
    echo
    echo "  [0] Use default (current kernel)"
    echo

    read -p "Select option [0-5]: " option

    local tree_path=""

    case $option in
        1|0|"")
            tree_path="/lib/modules/$(uname -r)/build"
            ;;
        2)
            echo
            echo "Available kernel versions in /lib/modules/:"
            ls -1 /lib/modules/ 2>/dev/null | grep -v "$(uname -r)" | head -10
            echo
            read -p "Enter kernel version: " kver
            if [ -n "$kver" ]; then
                tree_path="/lib/modules/$kver/build"
            else
                echo -e "${RED}✗ No version entered${NC}"
                return
            fi
            ;;
        3)
            echo
            echo "Available vanilla kernel sources in /usr/src/:"
            ls -1d /usr/src/linux-* 2>/dev/null | xargs -n1 basename | head -10
            echo
            read -p "Enter kernel version (e.g., 6.16.12): " kver
            if [ -n "$kver" ]; then
                tree_path="/usr/src/linux-$kver"
            else
                echo -e "${RED}✗ No version entered${NC}"
                return
            fi
            ;;
        4)
            echo
            read -p "Enter full path to kernel source/build directory: " tree_path
            ;;
        5)
            download_kernel_source
            return
            ;;
        *)
            echo -e "${RED}✗ Invalid option${NC}"
            return
            ;;
    esac

    # Expand tilde
    tree_path="${tree_path/#\~/$HOME}"

    # Check if directory exists
    if [ ! -d "$tree_path" ]; then
        echo -e "${RED}✗ Directory does not exist: $tree_path${NC}"
        return
    fi

    # Check if it's a valid kernel source/build directory
    if [ ! -f "$tree_path/Makefile" ]; then
        echo -e "${RED}✗ Not a valid kernel source directory${NC}"
        echo "  Missing Makefile"
        return
    fi

    # Try to detect kernel version
    local kversion=""
    if [ -f "$tree_path/include/config/kernel.release" ]; then
        kversion=$(cat "$tree_path/include/config/kernel.release" 2>/dev/null)
    elif [ -f "$tree_path/include/linux/version.h" ]; then
        kversion=$(grep "LINUX_VERSION_CODE" "$tree_path/include/linux/version.h" | head -1 | awk '{print $3}')
    elif [ -L "$tree_path" ]; then
        # If it's a symlink, try to get version from path
        kversion=$(readlink -f "$tree_path" | grep -oP '\d+\.\d+\.\d+' | head -1)
    fi

    EXTERNAL_SOURCE_TREE="$tree_path"
    echo
    echo -e "${GREEN}✓ Kernel source tree set: $EXTERNAL_SOURCE_TREE${NC}"

    if [ -n "$kversion" ]; then
        echo -e "${GREEN}  Kernel version: $kversion${NC}"
    fi

    echo

    # Show kernel build tree info
    echo "Kernel build tree information:"
    echo

    if [ -d "$tree_path/include/linux" ]; then
        echo -e "  ${GREEN}✓${NC} Kernel headers available"
    else
        echo -e "  ${RED}✗${NC} Kernel headers missing"
    fi

    if [ -f "$tree_path/.config" ]; then
        echo -e "  ${GREEN}✓${NC} Kernel .config present"

        # Check for DVB support in kernel
        if grep -q "CONFIG_DVB_CORE=y" "$tree_path/.config" 2>/dev/null; then
            echo -e "  ${YELLOW}⚠${NC} DVB built into kernel (may conflict)"
        elif grep -q "CONFIG_DVB_CORE=m" "$tree_path/.config" 2>/dev/null; then
            echo -e "  ${YELLOW}⚠${NC} DVB as module in kernel (may conflict)"
        else
            echo -e "  ${GREEN}✓${NC} No DVB in kernel (clean build)"
        fi
    else
        echo -e "  ${YELLOW}⚠${NC} No .config (unconfigured kernel)"
    fi

    if [ -d "$tree_path/scripts" ]; then
        echo -e "  ${GREEN}✓${NC} Build scripts available"
    fi

    echo
    echo "Note: Generated Makefile will use KDIR=$EXTERNAL_SOURCE_TREE"
    echo "      This affects which kernel the drivers will be built for."
}

#######################################
# Main loop
#######################################
main_loop() {
    hide_cursor

    while true; do
        render

        local key=$(read_key)

        if ! handle_input "$key"; then
            break
        fi
    done

    show_cursor
}

#######################################
# Cleanup on exit
#######################################
cleanup() {
    show_cursor
    clear_screen
    echo "Driver selection tool exited."
}

trap cleanup EXIT INT TERM

#######################################
# Main entry point
#######################################
main() {
    # Check directory
    if [ ! -f "$SCRIPT_DIR/Makefile" ] || [ ! -d "$SCRIPT_DIR/dvb-core" ]; then
        echo "Error: Must be run from lsdvb-driver directory"
        exit 1
    fi

    # Detect hardware
    detect_hardware

    # Auto-enable detected devices
    for dev in "${!DEVICE_DETECTED[@]}"; do
        DEVICE_ENABLED[$dev]=1
    done

    # Auto-enable modules required by detected hardware
    auto_enable_modules

    # Get terminal size
    get_terminal_size

    # Run main loop
    main_loop
}

# Only run main if script is executed directly (not sourced)
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    main
fi
