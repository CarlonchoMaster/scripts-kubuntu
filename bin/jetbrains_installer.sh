#!/bin/bash

# JetBrains Products Installation/Uninstallation Script for Linux
# Usage: ./jetbrains_installer.sh [product] [install|uninstall|status|help]
# Supported products: webstorm, phpstorm, pycharm, intellij-idea, rider, android-studio, datagrip

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/utils.sh"

# Product configurations
declare -A PRODUCTS=(
  ["webstorm"]="WebStorm"
  ["phpstorm"]="PhpStorm"
  ["pycharm"]="PyCharm-Professional"
  ["intellij-idea"]="IntelliJ-IDEA-Ultimate"
  ["rider"]="Rider"
  ["android-studio"]="Android-Studio"
  ["datagrip"]="DataGrip"
)

declare -A PRODUCT_COMMENTS=(
  ["webstorm"]="The smartest JavaScript IDE"
  ["phpstorm"]="Lightning-smart PHP IDE"
  ["pycharm"]="Python IDE for Professional Developers"
  ["intellij-idea"]="Capable and Ergonomic IDE for JVM"
  ["rider"]="Fast & powerful cross-platform .NET IDE"
  ["android-studio"]="The official IDE for Android development"
  ["datagrip"]="Many databases, one tool"
)

declare -A PRODUCT_CATEGORIES=(
  ["webstorm"]="Development;IDE;WebDevelopment;"
  ["phpstorm"]="Development;IDE;"
  ["pycharm"]="Development;IDE;"
  ["intellij-idea"]="Development;IDE;"
  ["rider"]="Development;IDE;"
  ["android-studio"]="Development;IDE;"
  ["datagrip"]="Development;Database;"
)

declare -A EXECUTABLE_NAMES=(
  ["webstorm"]="webstorm"
  ["phpstorm"]="phpstorm"
  ["pycharm"]="pycharm"
  ["intellij-idea"]="idea"
  ["rider"]="rider"
  ["android-studio"]="studio"
  ["datagrip"]="datagrip"
)

declare -A WM_CLASS_NAMES=(
  ["webstorm"]="jetbrains-webstorm"
  ["phpstorm"]="jetbrains-phpstorm"
  ["pycharm"]="jetbrains-pycharm"
  ["intellij-idea"]="jetbrains-idea"
  ["rider"]="jetbrains-rider"
  ["android-studio"]="android-studio"
  ["datagrip"]="jetbrains-datagrip"
)

# Global variables (set by validate_product function)
PRODUCT=""
PRODUCT_NAME=""
INSTALL_DIR=""
SYMLINK_PATH=""
DESKTOP_FILE=""
EXECUTABLE_NAME=""

# Function to validate and set product configuration
validate_product() {
  local product_key="$1"

  if [ -z "$product_key" ]; then
    print_error "No product specified"
    show_usage
    exit 1
  fi

  # Convert to lowercase for lookup
  product_key=$(echo "$product_key" | tr '[:upper:]' '[:lower:]')

  if [ -z "${PRODUCTS[$product_key]}" ]; then
    print_error "Unsupported product: $product_key"
    print_info "Supported products: ${!PRODUCTS[*]}"
    exit 1
  fi

  # Set global variables
  PRODUCT="$product_key"
  PRODUCT_NAME="${PRODUCTS[$product_key]}"
  INSTALL_DIR="/opt/$product_key"
  SYMLINK_PATH="/usr/local/bin/$product_key"
  DESKTOP_FILE="$HOME/.local/share/applications/$product_key.desktop"
  EXECUTABLE_NAME="${EXECUTABLE_NAMES[$product_key]}"

  print_info "Selected product: $PRODUCT_NAME"
}

# Function to check if running as root
check_root() {
  if [ "$EUID" -eq 0 ]; then
    print_error "This script should not be run as root. Please run as regular user."
    exit 1
  fi
}

# Function to check if product is installed
is_product_installed() {
  [ -d "$INSTALL_DIR" ] && [ -f "$SYMLINK_PATH" ]
}

# Function to find product tar file
find_product_tar() {
  # Patrones de búsqueda mejorados para incluir variaciones de nombres
  local search_patterns=(
    "${PRODUCT_NAME}-*.tar.gz"
    "${PRODUCT}-*.tar.gz"
    "*${PRODUCT}*.tar.gz"
    "*${PRODUCT_NAME}*.tar.gz"
    # Patrones específicos para IntelliJ IDEA
    "ideaIU-*.tar.gz" # IntelliJ IDEA Ultimate
    "ideaIC-*.tar.gz" # IntelliJ IDEA Community
    "idea-*.tar.gz"   # Genérico IntelliJ
    # Patrones para otros productos con nomenclatura específica
    "WebStorm-*.tar.gz"
    "PhpStorm-*.tar.gz"
    "PyCharm-*.tar.gz"
    "DataGrip-*.tar.gz"
    "Rider-*.tar.gz"
    "android-studio-*.tar.gz"
    # Patrones más genéricos
    "*webstorm*.tar.gz"
    "*phpstorm*.tar.gz"
    "*pycharm*.tar.gz"
    "*datagrip*.tar.gz"
    "*rider*.tar.gz"
    "*android-studio*.tar.gz"
  )

  find_first_matching_file_in_standard_dirs "${search_patterns[@]}"
}

# Function to install product
install_product() {
  print_info "Starting $PRODUCT_NAME installation..."

  # Check if already installed
  if is_product_installed; then
    print_warning "$PRODUCT_NAME is already installed. Use 'uninstall' first to reinstall."
    exit 1
  fi

  # Find product tar file
  local tar_file
  tar_file=$(find_product_tar)
  if [ $? -ne 0 ]; then
    print_error "$PRODUCT_NAME tar.gz file not found in current directory, ~/Downloads, ~/Desktop, or ~/Documents"
    print_info "Please download $PRODUCT_NAME and place it in one of these locations"
    print_info "Expected filename patterns: ${PRODUCT_NAME}-*.tar.gz or ${PRODUCT}-*.tar.gz"
    exit 1
  fi

  print_info "Found $PRODUCT_NAME archive: $tar_file"

  # Create temporary directory
  local temp_dir
  temp_dir=$(mktemp -d)
  print_info "Extracting $PRODUCT_NAME to temporary directory..."

  # Extract the archive
  tar -xzf "$tar_file" -C "$temp_dir"
  if [ $? -ne 0 ]; then
    print_error "Failed to extract $PRODUCT_NAME archive"
    rm -rf "$temp_dir"
    exit 1
  fi

  # Find the extracted directory
  local extracted_dir
  extracted_dir=$(find "$temp_dir" -maxdepth 1 -type d ! -path "$temp_dir" | head -1)
  if [ -z "$extracted_dir" ]; then
    print_error "Could not find extracted $PRODUCT_NAME directory"
    rm -rf "$temp_dir"
    exit 1
  fi

  print_info "Moving $PRODUCT_NAME to $INSTALL_DIR..."

  # Move to installation directory
  sudo mv "$extracted_dir" "$INSTALL_DIR"
  if [ $? -ne 0 ]; then
    print_error "Failed to move $PRODUCT_NAME to installation directory"
    rm -rf "$temp_dir"
    exit 1
  fi

  # Set proper permissions
  sudo chown -R root:root "$INSTALL_DIR"

  # Find and set executable permissions for the main script
  local main_executable
  main_executable=$(find "$INSTALL_DIR" -name "$EXECUTABLE_NAME" -type f 2>/dev/null | head -1)

  # Si no encuentra el ejecutable nativo, buscar el script .sh como fallback
  if [ -z "$main_executable" ]; then
    main_executable=$(find "$INSTALL_DIR" -name "$EXECUTABLE_NAME.sh" -type f 2>/dev/null | head -1)
    if [ -n "$main_executable" ]; then
      print_warning "Native executable not found, using script launcher: $main_executable"
    fi
  fi

  if [ -n "$main_executable" ]; then
    sudo chmod +x "$main_executable"

    # Create symlink
    print_info "Creating symbolic link..."
    sudo ln -s "$main_executable" "$SYMLINK_PATH"
  else
    print_warning "Could not find main executable $EXECUTABLE_NAME"
    print_info "You may need to run the application manually from $INSTALL_DIR"
  fi

  # Create desktop entry
  create_desktop_entry

  # Cleanup
  rm -rf "$temp_dir"

  print_success "$PRODUCT_NAME installed successfully!"
  print_info "You can now:"
  print_info "  - Run '$PRODUCT' from terminal"
  print_info "  - Find $PRODUCT_NAME in your applications menu"
  if [ -n "$main_executable" ]; then
    print_info "  - Run '$main_executable' directly"
  fi
}

# Function to create desktop entry
create_desktop_entry() {
  print_info "Creating desktop entry..."
  mkdir -p "$(dirname "$DESKTOP_FILE")"

  # Find icon file
  local icon_file
  icon_file=$(find "$INSTALL_DIR" -name "*.svg" -o -name "*.png" | grep -i "$PRODUCT" | head -1)
  if [ -z "$icon_file" ]; then
    # Fallback to any icon in bin directory
    icon_file=$(find "$INSTALL_DIR/bin" -name "*.svg" -o -name "*.png" | head -1)
  fi
  if [ -z "$icon_file" ]; then
    icon_file="$INSTALL_DIR/bin/idea.png" # Generic fallback
  fi

  # Find main executable
  local main_executable
  main_executable=$(find "$INSTALL_DIR" -name "$EXECUTABLE_NAME" -type f 2>/dev/null | head -1)

  cat >"$DESKTOP_FILE" <<EOF
[Desktop Entry]
Version=1.0
Type=Application
Name=$PRODUCT_NAME
Icon=$icon_file
Exec="$main_executable" %f
Comment=${PRODUCT_COMMENTS[$PRODUCT]}
Categories=${PRODUCT_CATEGORIES[$PRODUCT]}
Terminal=false
StartupWMClass=${WM_CLASS_NAMES[$PRODUCT]}
EOF

  chmod +x "$DESKTOP_FILE"
}

# Function to uninstall product
uninstall_product() {
  print_info "Starting $PRODUCT_NAME uninstallation..."

  # Check if installed
  if ! is_product_installed; then
    print_warning "$PRODUCT_NAME is not installed"
    exit 1
  fi

  # Confirm uninstallation
  read -p "Are you sure you want to uninstall $PRODUCT_NAME? (y/N): " -n 1 -r
  echo
  if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    print_info "Uninstallation cancelled"
    exit 0
  fi

  # Remove installation directory
  print_info "Removing installation directory..."
  sudo rm -rf "$INSTALL_DIR"

  # Remove symlink
  print_info "Removing symbolic link..."
  sudo rm -f "$SYMLINK_PATH"

  # Remove desktop entry
  print_info "Removing desktop entry..."
  rm -f "$DESKTOP_FILE"

  # Remove user configuration (optional)
  read -p "Do you want to remove user configuration files? (y/N): " -n 1 -r
  echo
  if [[ $REPLY =~ ^[Yy]$ ]]; then
    print_info "Removing user configuration..."
    rm -rf "$HOME/.config/JetBrains/$PRODUCT_NAME*"
    rm -rf "$HOME/.cache/JetBrains/$PRODUCT_NAME*"
    rm -rf "$HOME/.local/share/JetBrains/$PRODUCT_NAME*"
    # Also try with product key
    rm -rf "$HOME/.config/JetBrains/$PRODUCT*"
    rm -rf "$HOME/.cache/JetBrains/$PRODUCT*"
    rm -rf "$HOME/.local/share/JetBrains/$PRODUCT*"
    print_success "User configuration removed"
  else
    print_info "User configuration preserved"
  fi

  print_success "$PRODUCT_NAME uninstalled successfully!"
}

# Function to check installation status
check_status() {
  print_info "Checking $PRODUCT_NAME installation status..."

  if is_product_installed; then
    print_success "$PRODUCT_NAME is installed"
    print_info "Installation directory: $INSTALL_DIR"
    print_info "Symbolic link: $SYMLINK_PATH"
    print_info "Desktop entry: $DESKTOP_FILE"

    # Check if files actually exist and get version info
    local main_executable
    main_executable=$(find "$INSTALL_DIR" -name "$EXECUTABLE_NAME" -type f 2>/dev/null | head -1)
    if [ -n "$main_executable" ] && [ -f "$main_executable" ]; then
      print_info "Main executable: $main_executable"
      # Try to get version (some JetBrains products support --version)
      local version_info
      version_info=$("$main_executable" --version 2>/dev/null | head -1)
      if [ -n "$version_info" ]; then
        print_info "Version: $version_info"
      fi
    fi
  else
    print_warning "$PRODUCT_NAME is not installed"

    # Check for tar file
    local tar_file
    tar_file=$(find_product_tar)
    if [ $? -eq 0 ]; then
      print_info "Found $PRODUCT_NAME archive: $tar_file"
    else
      print_info "No $PRODUCT_NAME archive found in common locations"
      print_info "Expected filename patterns: ${PRODUCT_NAME}-*.tar.gz or ${PRODUCT}-*.tar.gz"
    fi
  fi
}

# Function to list all supported products
list_products() {
  print_info "Supported JetBrains products:"
  echo ""
  for product in "${!PRODUCTS[@]}"; do
    printf "  %-15s - %s\n" "$product" "${PRODUCTS[$product]}"
  done
  echo ""
}

# Function to show usage
show_usage() {
  echo "JetBrains Products Installation Manager for Linux"
  echo ""
  echo "Usage: $0 [product] [command]"
  echo ""
  echo "Products:"
  for product in "${!PRODUCTS[@]}"; do
    printf "  %-15s - %s\n" "$product" "${PRODUCTS[$product]}"
  done
  echo ""
  echo "Commands:"
  echo "  install    Install product from tar.gz file"
  echo "  uninstall  Remove product installation"
  echo "  status     Check installation status"
  echo "  help       Show this help message"
  echo ""
  echo "Examples:"
  echo "  $0 phpstorm install"
  echo "  $0 webstorm uninstall"
  echo "  $0 intellij-idea status"
  echo "  $0 list                    # List all supported products"
  echo ""
  echo "Note: Archive files should be placed in current directory, ~/Downloads, ~/Desktop, or ~/Documents"
}

# Main script logic
main() {
  check_root

  # Handle special commands that don't require product specification
  case "${1:-help}" in
  "list" | "-l" | "--list")
    list_products
    exit 0
    ;;
  "help" | "-h" | "--help")
    show_usage
    exit 0
    ;;
  esac

  # For all other commands, we need a product and command
  if [ $# -lt 2 ]; then
    if [ $# -eq 1 ] && [ "$1" != "help" ]; then
      print_error "Missing command for product '$1'"
    else
      print_error "Missing product and command"
    fi
    echo ""
    show_usage
    exit 1
  fi

  local product="$1"
  local command="$2"

  # Validate and configure product
  validate_product "$product"

  # Execute command
  case "$command" in
  "install")
    install_product
    ;;
  "uninstall")
    uninstall_product
    ;;
  "status")
    check_status
    ;;
  "help" | "-h" | "--help")
    show_usage
    ;;
  *)
    print_error "Unknown command: $command"
    echo ""
    show_usage
    exit 1
    ;;
  esac
}

# Run main function with all arguments
main "$@"
