#!/bin/bash

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/utils.sh"

SCRIPT_NAME="$(basename "$0")"
DESKTOP_FILE_NAME="open-kitty-here.desktop"
USER_KIO_DIR="$HOME/.local/share/kio/servicemenus"
USER_KSERVICES5_DIR="$HOME/.local/share/kservices5/ServiceMenus"

show_help() {
  print_header "Open Kitty Here - KDE/Dolphin Service Menu"
  echo ""
  echo "Usage: $SCRIPT_NAME [COMMAND]"
  echo ""
  print_warning "COMMANDS:"
  echo "  install    - Install Open Kitty Here context menu (user scope)"
  echo "  uninstall  - Remove Open Kitty Here context menu"
  echo "  status     - Show current installation status"
  echo "  help       - Show this help"
  echo ""
  print_warning "EXAMPLES:"
  echo "  $SCRIPT_NAME install"
  echo "  $SCRIPT_NAME status"
  echo "  $SCRIPT_NAME uninstall"
}

check_kitty_installed() {
  if ! command -v kitty >/dev/null 2>&1; then
    print_error "Kitty is not installed or not in PATH"
    print_info "Install it with: sudo apt install kitty"
    return 1
  fi

  return 0
}

warn_if_not_kde() {
  if [[ "${XDG_CURRENT_DESKTOP:-}" != *KDE* ]] && [[ "${DESKTOP_SESSION:-}" != *plasma* ]]; then
    print_warning "KDE/Plasma session not detected. The entry is intended for Dolphin."
  fi
}

resolve_target_dir() {
  if [ -d "$USER_KIO_DIR" ] || [ -d "/usr/share/kio/servicemenus" ]; then
    echo "$USER_KIO_DIR"
  else
    echo "$USER_KSERVICES5_DIR"
  fi
}

desktop_file_content() {
  cat <<'EOF'
[Desktop Entry]
Type=Service
ServiceTypes=KonqPopupMenu/Plugin
X-KDE-ServiceTypes=KonqPopupMenu/Plugin
MimeType=inode/directory;
Actions=OpenKittyHere;

[Desktop Action OpenKittyHere]
Name=Open Kitty Here
Icon=utilities-terminal
X-KDE-RequiredNumberOfUrls=0
Exec=kitty --directory %f
EOF
}

validate_desktop_file() {
  local desktop_path="$1"

  if [ ! -r "$desktop_path" ]; then
    print_error "Desktop file is not readable: $desktop_path"
    return 1
  fi

  if [ ! -x "$desktop_path" ]; then
    print_error "Desktop file is not executable: $desktop_path"
    print_info "Dolphin may show 'You are not authorized to execute this file' without +x"
    return 1
  fi

  if command -v desktop-file-validate >/dev/null 2>&1; then
    # KDE service-menu files use keys desktop-file-validate treats as non-standard.
    if ! desktop-file-validate "$desktop_path" >/dev/null 2>&1; then
      print_warning "desktop-file-validate reported warnings for KDE service format."
    fi
    print_info "Validation command executed: desktop-file-validate"
  else
    print_warning "desktop-file-validate not found; skipping syntax validation."
  fi

  print_info "Desktop file metadata: $(stat -c '%a %U:%G' "$desktop_path")"
  return 0
}

set_desktop_file_permissions() {
  local desktop_path="$1"

  chmod 755 "$desktop_path"
}

find_existing_installations() {
  local file

  file="$USER_KIO_DIR/$DESKTOP_FILE_NAME"
  if [ -f "$file" ]; then
    echo "$file"
  fi

  file="$USER_KSERVICES5_DIR/$DESKTOP_FILE_NAME"
  if [ -f "$file" ]; then
    echo "$file"
  fi
}

install_service_menu() {
  local target_dir
  local target_file
  local legacy_file
  local temp_file
  local current_content
  local new_content

  if ! check_kitty_installed; then
    exit 1
  fi

  warn_if_not_kde

  target_dir="$(resolve_target_dir)"
  target_file="$target_dir/$DESKTOP_FILE_NAME"
  if [ "$target_dir" = "$USER_KIO_DIR" ]; then
    legacy_file="$USER_KSERVICES5_DIR/$DESKTOP_FILE_NAME"
  else
    legacy_file="$USER_KIO_DIR/$DESKTOP_FILE_NAME"
  fi

  if [ -f "$legacy_file" ]; then
    rm -f "$legacy_file"
    print_info "Removed legacy duplicate install: $legacy_file"
  fi

  mkdir -p "$target_dir"

  temp_file="$(mktemp)"
  desktop_file_content >"$temp_file"

  if [ -f "$target_file" ]; then
    current_content="$(cat "$target_file")"
    new_content="$(cat "$temp_file")"

    if [ "$current_content" = "$new_content" ]; then
      rm -f "$temp_file"

      set_desktop_file_permissions "$target_file"

      if ! validate_desktop_file "$target_file"; then
        exit 1
      fi

      print_info "Open Kitty Here is already installed at: $target_file"
      print_info "If the menu is not visible, restart Dolphin."
      return 0
    fi

    cp "$temp_file" "$target_file"
    set_desktop_file_permissions "$target_file"
    rm -f "$temp_file"

    if ! validate_desktop_file "$target_file"; then
      exit 1
    fi

    print_success "Open Kitty Here menu updated at: $target_file"
  else
    cp "$temp_file" "$target_file"
    set_desktop_file_permissions "$target_file"
    rm -f "$temp_file"

    if ! validate_desktop_file "$target_file"; then
      exit 1
    fi

    print_success "Open Kitty Here menu installed at: $target_file"
  fi

  print_info "If it does not appear immediately, run: kquitapp6 dolphin && dolphin &"
}

uninstall_service_menu() {
  local removed=0
  local file

  while IFS= read -r file; do
    if [ -n "$file" ] && [ -f "$file" ]; then
      rm -f "$file"
      print_success "Removed: $file"
      removed=1
    fi
  done < <(find_existing_installations)

  if [ "$removed" -eq 0 ]; then
    print_info "Open Kitty Here menu is not installed."
  else
    print_info "If the menu still appears, restart Dolphin."
  fi
}

show_status() {
  local kitty_state
  local target_dir
  local found=0
  local file

  if command -v kitty >/dev/null 2>&1; then
    kitty_state="installed"
  else
    kitty_state="missing"
  fi

  target_dir="$(resolve_target_dir)"

  print_header "Status"
  echo ""
  echo "Kitty: $kitty_state"
  echo "Preferred target dir: $target_dir"
  echo ""

  print_warning "Detected installations:"
  while IFS= read -r file; do
    if [ -n "$file" ]; then
      echo "  - $file"
      echo "    metadata: $(stat -c '%a %U:%G' "$file")"

      if [ -x "$file" ]; then
        echo "    authorized flag: executable (ok)"
      else
        echo "    authorized flag: not executable (may fail in Dolphin)"
      fi

      found=1
    fi
  done < <(find_existing_installations)

  if [ "$found" -eq 0 ]; then
    echo "  (none)"
  fi
}

main() {
  local command="${1:-help}"

  case "$command" in
  install)
    install_service_menu
    ;;
  uninstall)
    uninstall_service_menu
    ;;
  status)
    show_status
    ;;
  help | -h | --help)
    show_help
    ;;
  *)
    print_error "Unknown command: $command"
    echo "Use '$SCRIPT_NAME help' to see available commands."
    exit 1
    ;;
  esac
}

main "$@"
