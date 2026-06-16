#!/bin/bash
# filepath: /home/cpereda/programs/scripts/bin/eclipse_installer.sh

# Eclipse Installer Manager
# Script para instalar y desinstalar el Eclipse Installer

# Cargar utilidades y colores
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/utils.sh"

# Configuración
ECLIPSE_INSTALLER_URL="https://www.eclipse.org/downloads/download.php?file=/oomph/epp/2024-06/R/eclipse-inst-jre-linux64.tar.gz&r=1"
ECLIPSE_INSTALLER_FILE="eclipse-inst-jre-linux64.tar.gz"
INSTALL_DIR="/opt/eclipse-installer"
DESKTOP_FILE="/usr/share/applications/eclipse-installer.desktop"
TEMP_DIR="/tmp/eclipse-installer-setup"

# Función para mostrar ayuda
show_help() {
  print_header "Eclipse Installer Manager"
  echo ""
  echo "Uso: $0 [ACCIÓN]"
  echo ""
  print_warning "ACCIONES:"
  echo "  install     - Descargar e instalar Eclipse Installer"
  echo "  uninstall   - Desinstalar Eclipse Installer"
  echo "  reinstall   - Desinstalar y volver a instalar"
  echo "  status      - Ver estado de la instalación"
  echo "  update      - Actualizar a la última versión"
  echo ""
  print_warning "EJEMPLOS:"
  echo "  $0 install"
  echo "  $0 uninstall"
  echo "  $0 status"
}

# Función para verificar dependencias
check_dependencies() {
  local deps=("wget" "tar")
  local missing=()

  for dep in "${deps[@]}"; do
    if ! command -v "$dep" &>/dev/null; then
      missing+=("$dep")
    fi
  done

  if [ ${#missing[@]} -ne 0 ]; then
    print_error "Dependencias faltantes: ${missing[*]}"
    print_info "Instala con: sudo apt update && sudo apt install ${missing[*]}"
    exit 1
  fi
}

# Función para crear directorio temporal
create_temp_dir() {
  if [ -d "$TEMP_DIR" ]; then
    print_info "Limpiando directorio temporal..."
    rm -rf "$TEMP_DIR"
  fi
  mkdir -p "$TEMP_DIR"
}

# Función para limpiar archivos temporales
cleanup() {
  if [ -d "$TEMP_DIR" ]; then
    print_info "Limpiando archivos temporales..."
    rm -rf "$TEMP_DIR"
  fi
}

# Función para buscar el archivo de Eclipse Installer
find_eclipse_installer() {
  # Patrones de búsqueda para Eclipse Installer
  local search_patterns=(
    "eclipse-inst-*.tar.gz"
    "eclipse-inst-jre-*.tar.gz"
    "eclipse-installer-*.tar.gz"
    "*eclipse-inst*.tar.gz"
    "*eclipse-installer*.tar.gz"
    "*eclipse*.tar.gz"
  )

  find_first_matching_file_in_standard_dirs "${search_patterns[@]}"
}

# Función para descargar Eclipse Installer
download_eclipse() {
  # Primero buscar si ya existe el archivo localmente
  local local_file
  local_file=$(find_eclipse_installer)

  if [ $? -eq 0 ]; then
    print_success "Encontrado archivo local de Eclipse Installer: $local_file"
    # Copiar el archivo al directorio temporal
    cp "$local_file" "$TEMP_DIR/$ECLIPSE_INSTALLER_FILE"
    if [ $? -eq 0 ]; then
      print_success "Archivo copiado al directorio temporal"
      return 0
    else
      print_error "Error al copiar el archivo local"
      # Continuar con la descarga
    fi
  fi

  # Si no se encuentra localmente, descargar
  print_info "No se encontró archivo local, descargando Eclipse Installer..."
  print_info "Ubicaciones de búsqueda: $PWD, ~/Downloads, ~/Desktop, ~/Documents"
  print_info "Patrones esperados: eclipse-inst-*.tar.gz, eclipse-inst-jre-*.tar.gz"

  cd "$TEMP_DIR" || exit 1

  if wget -O "$ECLIPSE_INSTALLER_FILE" "$ECLIPSE_INSTALLER_URL"; then
    print_success "Descarga completada"
  else
    print_error "Error al descargar Eclipse Installer"
    cleanup
    exit 1
  fi
}

# Función para extraer el archivo
extract_eclipse() {
  print_info "Extrayendo archivo..."
  cd "$TEMP_DIR" || exit 1

  if tar -xzf "$ECLIPSE_INSTALLER_FILE"; then
    print_success "Extracción completada"
  else
    print_error "Error al extraer el archivo"
    cleanup
    exit 1
  fi
}

# Función para instalar Eclipse Installer
install_eclipse() {
  print_info "Instalando Eclipse Installer en $INSTALL_DIR..."

  # Crear directorio de instalación
  sudo mkdir -p "$INSTALL_DIR"

  # Copiar archivos
  if sudo cp -r "$TEMP_DIR/eclipse-installer"/* "$INSTALL_DIR/"; then
    print_success "Archivos copiados correctamente"
  else
    print_error "Error al copiar archivos"
    cleanup
    exit 1
  fi

  # Hacer ejecutable
  sudo chmod +x "$INSTALL_DIR/eclipse-inst"

  # Crear enlace simbólico en /usr/local/bin
  sudo ln -sf "$INSTALL_DIR/eclipse-inst" /usr/local/bin/eclipse-installer

  print_success "Eclipse Installer instalado correctamente"
}

# Función para crear archivo .desktop
create_desktop_file() {
  print_info "Creando acceso directo en el menú..."

  sudo tee "$DESKTOP_FILE" >/dev/null <<EOF
[Desktop Entry]
Version=1.0
Type=Application
Name=Eclipse Installer
Comment=Eclipse IDE Installer
Exec=$INSTALL_DIR/eclipse-inst
Icon=$INSTALL_DIR/eclipse.png
Terminal=false
StartupWMClass=Eclipse
Categories=Development;IDE;
EOF

  sudo chmod 644 "$DESKTOP_FILE"
  print_success "Acceso directo creado"
}

# Función para desinstalar Eclipse Installer
uninstall_eclipse() {
  print_warning "Desinstalando Eclipse Installer..."

  # Remover directorio de instalación
  if [ -d "$INSTALL_DIR" ]; then
    sudo rm -rf "$INSTALL_DIR"
    print_success "Directorio de instalación eliminado"
  fi

  # Remover enlace simbólico
  if [ -L "/usr/local/bin/eclipse-installer" ]; then
    sudo rm /usr/local/bin/eclipse-installer
    print_success "Enlace simbólico eliminado"
  fi

  # Remover archivo .desktop
  if [ -f "$DESKTOP_FILE" ]; then
    sudo rm "$DESKTOP_FILE"
    print_success "Acceso directo eliminado"
  fi

  print_success "Eclipse Installer desinstalado completamente"
}

# Función para verificar estado de instalación
check_status() {
  print_warning "=== Estado de Eclipse Installer ==="
  echo ""

  if [ -d "$INSTALL_DIR" ]; then
    print_success "Directorio de instalación: EXISTE ($INSTALL_DIR)"
  else
    print_info "Directorio de instalación: NO EXISTE"
  fi

  if [ -L "/usr/local/bin/eclipse-installer" ]; then
    print_success "Enlace simbólico: EXISTE"
  else
    print_info "Enlace simbólico: NO EXISTE"
  fi

  if [ -f "$DESKTOP_FILE" ]; then
    print_success "Acceso directo: EXISTE"
  else
    print_info "Acceso directo: NO EXISTE"
  fi

  if [ -x "$INSTALL_DIR/eclipse-inst" ]; then
    print_success "Ejecutable: FUNCIONAL"
    echo ""
    print_info "Versión instalada:"
    "$INSTALL_DIR/eclipse-inst" -version 2>/dev/null || print_warning "No se pudo obtener la versión"
  else
    print_info "Ejecutable: NO FUNCIONAL"
  fi

  # Buscar archivo local (sin sudo)
  echo ""
  local local_file
  local_file=$(find_eclipse_installer)
  if [ $? -eq 0 ]; then
    print_success "Archivo local encontrado: $local_file"
  else
    print_info "No se encontró archivo local de Eclipse Installer"
    print_info "Ubicaciones de búsqueda: $PWD, ~/Downloads, ~/Desktop, ~/Documents"
    print_info "Patrones esperados: eclipse-inst-*.tar.gz, eclipse-inst-jre-*.tar.gz"
  fi

  echo ""
  print_info "Para ejecutar: eclipse-installer"
}

# Función para realizar instalación completa
do_install() {
  print_header "Iniciando instalación de Eclipse Installer..."

  check_dependencies
  create_temp_dir

  # Trap para limpiar en caso de error
  trap cleanup EXIT

  download_eclipse
  extract_eclipse
  install_eclipse
  create_desktop_file

  cleanup

  echo ""
  print_success "¡Instalación completada exitosamente!"
  print_info "Puedes ejecutar Eclipse Installer con: eclipse-installer"
  print_info "O buscarlo en el menú de aplicaciones"
}

# Función para actualizar
do_update() {
  print_header "Actualizando Eclipse Installer..."

  if [ ! -d "$INSTALL_DIR" ]; then
    print_error "Eclipse Installer no está instalado"
    print_info "Usa '$0 install' para instalarlo"
    exit 1
  fi

  print_info "Desinstalando versión actual..."
  uninstall_eclipse

  echo ""
  print_info "Instalando nueva versión..."
  do_install
}

# Función principal
main() {
  local action=$1

  # Verificar argumentos
  if [ $# -eq 0 ] || [ "$action" = "help" ] || [ "$action" = "-h" ] || [ "$action" = "--help" ]; then
    show_help
    exit 0
  fi

  # Verificar permisos sudo SOLO para acciones que lo requieren
  case $action in
  "install" | "uninstall" | "reinstall" | "update")
    require_passwordless_sudo || exit 1
    ;;
  "status")
    # No requiere sudo, ejecutar directamente
    ;;
  esac

  # Ejecutar acción
  case $action in
  "install")
    if [ -d "$INSTALL_DIR" ]; then
      print_warning "Eclipse Installer ya está instalado"
      print_info "Usa '$0 reinstall' para reinstalar o '$0 update' para actualizar"
      exit 1
    fi
    do_install
    ;;
  "uninstall")
    if [ ! -d "$INSTALL_DIR" ]; then
      print_warning "Eclipse Installer no está instalado"
      exit 0
    fi
    uninstall_eclipse
    ;;
  "reinstall")
    print_header "Reinstalando Eclipse Installer..."
    if [ -d "$INSTALL_DIR" ]; then
      uninstall_eclipse
      echo ""
    fi
    do_install
    ;;
  "update")
    do_update
    ;;
  "status")
    check_status
    ;;
  *)
    print_error "Acción '$action' no válida"
    show_help
    exit 1
    ;;
  esac
}

# Ejecutar función principal con todos los argumentos
main "$@"
