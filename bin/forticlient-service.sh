#!/bin/bash

# FortiClient Service Manager
# Script para gestionar el servicio de FortiClient

# Cargar utilidades y colores
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/utils.sh"

# Configuración
SERVICE_NAME="forticlient"

# Función para mostrar ayuda
show_help() {
  print_header "FortiClient Service Manager"
  echo ""
  echo "Uso: $0 [ACCIÓN]"
  echo ""
  print_warning "ACCIONES:"
  echo "  start       - Iniciar FortiClient"
  echo "  stop        - Detener FortiClient"
  echo "  restart     - Reiniciar FortiClient"
  echo "  enable      - Habilitar FortiClient (autostart)"
  echo "  disable     - Deshabilitar FortiClient (no autostart)"
  echo "  status      - Ver estado del servicio"
  echo "  toggle      - Alternar entre iniciar/detener"
  echo ""
  print_warning "EJEMPLOS:"
  echo "  $0 start"
  echo "  $0 stop"
  echo "  $0 status"
  echo "  $0 toggle"
}

# Función para verificar estado del servicio
check_service_status() {
  systemctl is-active --quiet "$SERVICE_NAME"
}

# Función para mostrar estado detallado
show_status() {
  print_warning "=== Estado de FortiClient ==="
  echo ""

  if systemctl is-active --quiet "$SERVICE_NAME"; then
    print_success "Servicio: ACTIVO"
  else
    print_info "Servicio: INACTIVO"
  fi

  if systemctl is-enabled --quiet "$SERVICE_NAME" 2>/dev/null; then
    print_success "Autostart: HABILITADO"
  else
    print_info "Autostart: DESHABILITADO"
  fi

  echo ""
  print_info "Estado detallado:"
  sudo systemctl status "$SERVICE_NAME" --no-pager -l
}

# Función para iniciar el servicio
start_service() {
  print_info "Iniciando FortiClient..."

  if check_service_status; then
    print_warning "FortiClient ya está en ejecución"
    return 0
  fi

  if sudo systemctl start "$SERVICE_NAME"; then
    print_success "FortiClient iniciado correctamente"
  else
    print_error "Error al iniciar FortiClient"
    exit 1
  fi
}

# Función para detener el servicio
stop_service() {
  print_info "Deteniendo FortiClient..."

  if ! check_service_status; then
    print_warning "FortiClient ya está detenido"
    return 0
  fi

  if sudo systemctl stop "$SERVICE_NAME"; then
    print_success "FortiClient detenido correctamente"
  else
    print_error "Error al detener FortiClient"
    exit 1
  fi
}

# Función para reiniciar el servicio
restart_service() {
  print_info "Reiniciando FortiClient..."

  if sudo systemctl restart "$SERVICE_NAME"; then
    print_success "FortiClient reiniciado correctamente"
  else
    print_error "Error al reiniciar FortiClient"
    exit 1
  fi
}

# Función para habilitar el servicio
enable_service() {
  print_info "Habilitando FortiClient para inicio automático..."

  if sudo systemctl enable "$SERVICE_NAME"; then
    print_success "FortiClient habilitado para inicio automático"
  else
    print_error "Error al habilitar FortiClient"
    exit 1
  fi
}

# Función para deshabilitar el servicio
disable_service() {
  print_info "Deshabilitando FortiClient del inicio automático..."

  if sudo systemctl disable "$SERVICE_NAME"; then
    print_success "FortiClient deshabilitado del inicio automático"
  else
    print_error "Error al deshabilitar FortiClient"
    exit 1
  fi
}

# Función para alternar (toggle) el servicio
toggle_service() {
  if check_service_status; then
    print_info "FortiClient está activo, procediendo a detener..."
    stop_service
  else
    print_info "FortiClient está inactivo, procediendo a iniciar..."
    start_service
  fi
}

# Función principal
main() {
  local action=$1

  # Verificar argumentos
  if [ $# -eq 0 ] || [ "$action" = "help" ] || [ "$action" = "-h" ] || [ "$action" = "--help" ]; then
    show_help
    exit 0
  fi

  # Verificar permisos sudo para acciones que lo requieren
  case $action in
  "start" | "stop" | "restart" | "enable" | "disable" | "toggle")
    require_passwordless_sudo || exit 1
    ;;
  "status")
    # status puede ejecutarse sin sudo, pero con sudo muestra más info
    ;;
  esac

  # Ejecutar acción
  case $action in
  "start")
    start_service
    ;;
  "stop")
    stop_service
    ;;
  "restart")
    restart_service
    ;;
  "enable")
    enable_service
    ;;
  "disable")
    disable_service
    ;;
  "status")
    show_status
    ;;
  "toggle")
    toggle_service
    ;;
  *)
    print_error "Acción '$action' no válida"
    show_help
    exit 1
    ;;
  esac

  # Mostrar estado final (excepto si ya fue status)
  if [ "$action" != "status" ]; then
    echo ""
    if systemctl is-active --quiet "$SERVICE_NAME"; then
      print_success "Estado actual: FortiClient está ACTIVO"
    else
      print_info "Estado actual: FortiClient está INACTIVO"
    fi
  fi
}

# Ejecutar función principal con todos los argumentos
main "$@"
