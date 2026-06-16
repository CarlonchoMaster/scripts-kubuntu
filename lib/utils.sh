#!/usr/bin/bash

# Color codes for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

# Function to print colored output
print_info() {
  echo -e "${BLUE}[INFO]${NC} $1"
}

print_success() {
  echo -e "${GREEN}[SUCCESS]${NC} $1"
}

print_warning() {
  echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
  echo -e "${RED}[ERROR]${NC} $1"
}

print_header() {
  echo -e "${CYAN}[DOCKER]${NC} $1"
}

require_passwordless_sudo() {
  local error_message="${1:-Se requieren permisos de sudo para ejecutar este script}"

  if ! sudo -n true 2>/dev/null; then
    print_error "$error_message"
    return 1
  fi
}

find_first_matching_file_in_standard_dirs() {
  local real_home="$HOME"
  local dir
  local pattern
  local found_file

  if [ -n "${SUDO_USER:-}" ] && [ -d "/home/$SUDO_USER" ]; then
    real_home="/home/$SUDO_USER"
  fi

  local search_dirs=("$PWD" "$real_home/Downloads" "$real_home/Desktop" "$real_home/Documents")

  for dir in "${search_dirs[@]}"; do
    [ -d "$dir" ] || continue

    for pattern in "$@"; do
      found_file=$(find "$dir" -maxdepth 1 -iname "$pattern" -type f 2>/dev/null | head -1)
      if [ -n "$found_file" ]; then
        echo "$found_file"
        return 0
      fi
    done
  done

  return 1
}

# Función de logging
log_message() {
  echo "$(date '+%Y-%m-%d %H:%M:%S') - $1" | tee -a "$LOG_FILE"
}
