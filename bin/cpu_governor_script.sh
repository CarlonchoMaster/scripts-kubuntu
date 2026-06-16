#!/bin/bash

# Script mejorado para cambiar CPU governor según VMs Windows
# Versión optimizada para WinApps
# Uso: ./vm-governor.sh [auto|performance|powersave|status]

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/utils.sh"

LOG_FILE="$HOME/.vm-governor.log"
CURRENT_GOVERNOR=$(cat /sys/devices/system/cpu/cpu0/cpufreq/scaling_governor 2>/dev/null)

# Función para cambiar governor (requiere configuración sudoers)
change_governor() {
  local target_governor=$1

  if [ "$CURRENT_GOVERNOR" = "$target_governor" ]; then
    return 0
  fi

  if sudo -n cpupower frequency-set -g "$target_governor" 2>/dev/null; then
    log_message "Governor cambiado a: $target_governor"
    return 0
  else
    log_message "ERROR: No se pudo cambiar governor a $target_governor"
    return 1
  fi
}

# Detectar VMs Windows específicamente
detect_windows_vms() {
  # Buscar procesos qemu con características de Windows
  local windows_vms=0

  # Método 1: buscar VMs con nombres que contengan "win" o "windows"
  windows_vms=$((windows_vms + $(pgrep -f "qemu.*[Ww]in" | wc -l)))

  # Método 2: verificar VMs activas de libvirt que sean Windows
  if command -v virsh >/dev/null 2>&1; then
    # Obtener lista de VMs corriendo y filtrar por OS Windows
    local running_vms
    running_vms=$(virsh list --state-running --name 2>/dev/null)
    for vm in $running_vms; do
      if [ -n "$vm" ]; then
        # Verificar si la VM tiene características de Windows en su XML
        local vm_info
        vm_info=$(virsh dumpxml "$vm" 2>/dev/null | grep -i "windows\|win10\|win11" | wc -l)
        if [ "$vm_info" -gt 0 ]; then
          windows_vms=$((windows_vms + 1))
        fi
      fi
    done
  fi

  # Método 3: buscar procesos RDP activos (indicativo de WinApps)
  local rdp_processes
  rdp_processes=$(pgrep -f "xfreerdp\|remmina.*rdp" | wc -l)

  echo $((windows_vms + rdp_processes))
}

# Función principal
main() {
  local mode=${1:-auto}

  case $mode in
  "auto")
    local windows_vms
    windows_vms=$(detect_windows_vms)

    if [ $windows_vms -gt 0 ]; then
      log_message "Detectadas $windows_vms VMs/conexiones Windows - Cambiando a performance"
      change_governor "performance"
    else
      log_message "Sin VMs Windows activas - Cambiando a powersave"
      change_governor "powersave"
    fi
    ;;

  "performance")
    log_message "Modo manual: forzando performance"
    change_governor "performance"
    ;;

  "powersave")
    log_message "Modo manual: forzando powersave"
    change_governor "powersave"
    ;;

  "status")
    local windows_vms
    windows_vms=$(detect_windows_vms)
    echo "=== Estado actual ==="
    echo "Governor: $CURRENT_GOVERNOR"
    echo "VMs/conexiones Windows: $windows_vms"
    echo "Procesos QEMU: $(pgrep qemu-kvm | wc -l)"
    echo "Procesos RDP: $(pgrep -f "xfreerdp\|remmina.*rdp" | wc -l)"
    echo "Log: $LOG_FILE"
    ;;

  *)
    echo "Uso: $0 [auto|performance|powersave|status]"
    echo ""
    echo "auto        - Cambiar automáticamente según VMs Windows"
    echo "performance - Forzar performance"
    echo "powersave   - Forzar powersave"
    echo "status      - Mostrar estado actual"
    exit 1
    ;;
  esac
}

# Verificar que existe cpupower
if ! command -v cpupower >/dev/null 2>&1; then
  echo "ERROR: cpupower no está instalado"
  echo "Instala con: sudo apt install linux-cpupower"
  exit 1
fi

# Ejecutar función principal
main "$@"
