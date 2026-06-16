#!/bin/bash

# Docker and Containerd Service Manager
# Script para gestionar los servicios de Docker y containerd

# Cargar utilidades y colores
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/utils.sh"

# Función para mostrar ayuda
show_help() {
  print_header "Docker y Containerd Service Manager"
  echo ""
  echo "Uso: $0 [ACCIÓN] [SERVICIO]"
  echo ""
  print_warning "ACCIONES:"
  echo "  start     - Iniciar servicio"
  echo "  stop      - Detener servicio"
  echo "  restart   - Reiniciar servicio"
  echo "  enable    - Habilitar servicio (autostart)"
  echo "  disable   - Deshabilitar servicio (no autostart)"
  echo "  status    - Ver estado del servicio"
  echo ""
  print_warning "SERVICIOS:"
  echo "  docker       - Solo Docker"
  echo "  containerd   - Solo containerd"
  echo "  both         - Ambos servicios"
  echo ""
  print_warning "EJEMPLOS:"
  echo "  $0 start docker"
  echo "  $0 stop both"
  echo "  $0 status containerd"
  echo "  $0 enable both"
}

# Función para manejar Docker
manage_docker() {
  local action=$1
  print_header "[Docker] Ejecutando: systemctl $action docker"

  case $action in
  "start" | "stop" | "restart" | "enable" | "disable")
    sudo systemctl "$action" docker
    # También manejar docker.socket si es necesario
    if [ "$action" = "disable" ]; then
      print_info "Deshabilitando también docker.socket..."
      sudo systemctl disable docker.socket 2>/dev/null || true
    elif [ "$action" = "enable" ]; then
      sudo systemctl enable docker.socket 2>/dev/null || true
    fi
    ;;
  "status")
    sudo systemctl status docker --no-pager
    ;;
  esac
}

# Función para manejar containerd
manage_containerd() {
  local action=$1
  print_header "[Containerd] Ejecutando: systemctl $action containerd"

  case $action in
  "start" | "stop" | "restart" | "enable" | "disable")
    sudo systemctl "$action" containerd
    ;;
  "status")
    sudo systemctl status containerd --no-pager
    ;;
  esac
}

# Función para verificar estado de servicios
check_services_status() {
  print_warning "=== Estado de Servicios ==="
  echo ""

  # Docker status
  if systemctl is-active --quiet docker; then
    print_success "Docker: ACTIVO"
  else
    print_info "Docker: INACTIVO"
  fi

  if systemctl is-enabled --quiet docker; then
    print_success "Docker autostart: HABILITADO"
  else
    print_info "Docker autostart: DESHABILITADO"
  fi

  echo ""

  # Containerd status
  if systemctl is-active --quiet containerd; then
    print_success "Containerd: ACTIVO"
  else
    print_info "Containerd: INACTIVO"
  fi

  if systemctl is-enabled --quiet containerd; then
    print_success "Containerd autostart: HABILITADO"
  else
    print_info "Containerd autostart: DESHABILITADO"
  fi
}

# Función principal
main() {
  local action=$1
  local service=$2

  # Verificar argumentos
  if [ $# -eq 0 ] || [ "$action" = "help" ] || [ "$action" = "-h" ] || [ "$action" = "--help" ]; then
    show_help
    exit 0
  fi

  if [ $# -lt 2 ]; then
    print_error "Se requieren 2 argumentos"
    echo "Usa '$0 help' para ver la ayuda"
    exit 1
  fi

  # Verificar permisos sudo
  require_passwordless_sudo || exit 1

  # Validar acción
  case $action in
  "start" | "stop" | "restart" | "enable" | "disable" | "status") ;;
  *)
    print_error "Acción '$action' no válida"
    show_help
    exit 1
    ;;
  esac

  # Validar servicio
  case $service in
  "docker")
    manage_docker "$action"
    ;;
  "containerd")
    manage_containerd "$action"
    ;;
  "both")
    if [ "$action" = "status" ]; then
      check_services_status
    else
      # Para containerd y docker, el orden importa
      if [ "$action" = "start" ] || [ "$action" = "enable" ]; then
        # Primero containerd, luego docker
        manage_containerd "$action"
        echo ""
        manage_docker "$action"
      elif [ "$action" = "stop" ] || [ "$action" = "disable" ]; then
        # Primero docker, luego containerd
        manage_docker "$action"
        echo ""
        manage_containerd "$action"
      else
        # restart
        manage_docker "$action"
        echo ""
        manage_containerd "$action"
      fi
    fi
    ;;
  *)
    print_error "Servicio '$service' no válido"
    show_help
    exit 1
    ;;
  esac

  echo ""
  print_success "Operación completada"

  # Mostrar estado final si no es una consulta de status
  if [ "$action" != "status" ]; then
    echo ""
    check_services_status
  fi
}

# Ejecutar función principal con todos los argumentos
main "$@"
