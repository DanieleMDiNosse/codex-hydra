#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="${HOME}/.codex"
BASE_DIR="${ROOT_DIR}/profiles"
SHARED_DIR="${ROOT_DIR}/shared"
LEGACY_BASE_DIR="${HOME}/.codex-profiles"

LAST_USED_FILE="${BASE_DIR}/.last_used"
INIT_MARKER_FILE="${BASE_DIR}/.initialized"
SHARED_MIGRATION_MARKER="${SHARED_DIR}/.migration_complete"
LEGACY_LAST_USED_FILE="${LEGACY_BASE_DIR}/.last_used"
LEGACY_INIT_MARKER_FILE="${LEGACY_BASE_DIR}/.initialized"
BACKUPS_DIR="${BASE_DIR}/.backups"
ARCHIVE_DIR="${BASE_DIR}/.archive"
ACTIVE_DIR="${BASE_DIR}/.active"

DEFAULT_PROFILES=("codex-1m" "codex-12m")
APP_NAME="CODEX HYDRA"
APP_SUBTITLE="Switch Codex accounts while sharing chats and memories"

readonly -a HYDRA_ART=(
  '  ⠄⠄⣴⣶⣤⡤⠦⣤⣀⣤⠆⠄⠄⠄⠄⠄⣈⣭⣭⣿⣶⣿⣦⣼⣆⠄⠄⠄⠄⠄⠄⠄⠄'
  '  ⠄⠄⠄⠉⠻⢿⣿⠿⣿⣿⣶⣦⠤⠄⡠⢾⣿⣿⡿⠋⠉⠉⠻⣿⣿⡛⣦⠄⠄⠄⠄⠄⠄'
  '  ⠄⠄⠄⠄⠄⠈⠄⠄⠄⠈⢿⣿⣟⠦⠄⣾⣿⣿⣷⠄⠄⠄⠄⠻⠿⢿⣿⣧⣄⠄⠄⠄⠄'
  '  ⠄⠄⠄⠄⠄⠄⠄⠄⠄⠄⣸⣿⣿⢧⠄⢻⠻⣿⣿⣷⣄⣀⠄⠢⣀⡀⠈⠙⠿⠄⠄⠄⠄'
  '  ⠄⠄⢀⠄⠄⠄⠄⠄⠄⢠⣿⣿⣿⠈⠄⠄⠡⠌⣻⣿⣿⣿⣿⣿⣿⣿⣛⣳⣤⣀⣀⠄⠄'
  '  ⠄⠄⢠⣧⣶⣥⡤⢄⠄⣸⣿⣿⠘⠄⠄⢀⣴⣿⣿⡿⠛⣿⣿⣧⠈⢿⠿⠟⠛⠻⠿⠄⠄'
  '  ⠄⣰⣿⣿⠛⠻⣿⣿⡦⢹⣿⣷⠄⠄⠄⢊⣿⣿⡏⠄⠄⢸⣿⣿⡇⠄⢀⣠⣄⣾⠄⠄⠄'
  '  ⣠⣿⠿⠛⠄⢀⣿⣿⣷⠘⢿⣿⣦⡀⠄⢸⢿⣿⣿⣄⠄⣸⣿⣿⡇⣪⣿⡿⠿⣿⣷⡄⠄'
  '  ⠙⠃⠄⠄⠄⣼⣿⡟⠌⠄⠈⠻⣿⣿⣦⣌⡇⠻⣿⣿⣷⣿⣿⣿⠐⣿⣿⡇⠄⠛⠻⢷⣄'
  '  ⠄⠄⠄⠄⠄⢻⣿⣿⣄⠄⠄⠄⠈⠻⣿⣿⣿⣷⣿⣿⣿⣿⣿⡟⠄⠫⢿⣿⡆⠄⠄⠄⠁'
  '  ⠄⠄⠄⠄⠄⠄⠻⣿⣿⣿⣿⣶⣶⣾⣿⣿⣿⣿⣿⣿⣿⣿⡟⢀⣀⣤⣾⡿⠃⠄⠄⠄⠄'
)

readonly -a SHARED_FILE_NAMES=(
  "AGENTS.md"
  "history.jsonl"
  "session_index.jsonl"
  "state_5.sqlite"
)

readonly -a SHARED_DIR_NAMES=(
  "agents"
  "memories"
  "sessions"
  "shell_snapshots"
)

readonly -a CHAT_STATE_NAMES=(
  "sessions"
  "shell_snapshots"
  "history.jsonl"
  "session_index.jsonl"
  "state_5.sqlite"
)

readonly -a TOOL_LABELS=(
  "Open Codex with selected profile"
  "Open tmux with selected profile"
  "Inspect a profile"
  "Repair shared links"
  "Activate profile shell"
  "Migrate shared chats and memories"
  "Add a new profile"
  "Rename a profile"
  "Archive a profile"
  "Quit"
)

declare -a PROFILES=()
BOLD=""
DIM=""
ACCENT=""
PANEL=""
MUTED=""
SUCCESS=""
WARN=""
ERROR_COLOR=""
RESET=""

setup_theme() {
  local colors=0

  if [[ -t 1 ]] && command -v tput >/dev/null 2>&1; then
    colors="$(tput colors 2>/dev/null || printf '0')"
    if [[ "$colors" =~ ^[0-9]+$ ]] && (( colors >= 8 )); then
      BOLD="$(tput bold 2>/dev/null || true)"
      DIM="$(tput dim 2>/dev/null || true)"
      RESET="$(tput sgr0 2>/dev/null || true)"

      if (( colors >= 256 )); then
        ACCENT="$(tput setaf 39 2>/dev/null || true)"
        PANEL="$(tput setaf 244 2>/dev/null || true)"
        MUTED="$(tput setaf 245 2>/dev/null || true)"
        SUCCESS="$(tput setaf 42 2>/dev/null || true)"
        WARN="$(tput setaf 214 2>/dev/null || true)"
        ERROR_COLOR="$(tput setaf 203 2>/dev/null || true)"
      else
        ACCENT="$(tput setaf 6 2>/dev/null || true)"
        PANEL="$ACCENT"
        MUTED="$DIM"
        SUCCESS="$(tput setaf 2 2>/dev/null || true)"
        WARN="$(tput setaf 3 2>/dev/null || true)"
        ERROR_COLOR="$(tput setaf 1 2>/dev/null || true)"
      fi
    fi
  fi
}

get_term_cols() {
  local cols=80

  if command -v tput >/dev/null 2>&1 && [[ -t 1 ]]; then
    cols="$(tput cols 2>/dev/null || printf '80')"
  fi

  if [[ ! "$cols" =~ ^[0-9]+$ ]] || (( cols < 60 )); then
    cols=60
  fi

  printf '%s\n' "$cols"
}

repeat_char() {
  local count="$1"
  local char="${2:--}"
  local out=""
  local i

  for ((i = 0; i < count; i++)); do
    out+="$char"
  done

  printf '%s' "$out"
}

get_panel_width() {
  local cols width

  cols="$(get_term_cols)"
  width=$((cols - 4))

  if (( width > 92 )); then
    width=92
  elif (( width < 56 )); then
    width=56
  fi

  printf '%s\n' "$width"
}

truncate_text() {
  local text="$1"
  local max_width="$2"
  local keep_width

  if (( max_width <= 0 )); then
    return 0
  fi

  if (( ${#text} <= max_width )); then
    printf '%s' "$text"
  elif (( max_width <= 3 )); then
    printf '%s' "${text:0:max_width}"
  else
    keep_width=$((max_width - 3))
    printf '%s...' "${text:0:keep_width}"
  fi
}

print_box_border() {
  local width="$1"
  local variant="${2:-top}"
  local left='+'
  local right='+'

  case "$variant" in
    middle|bottom)
      left='+'
      right='+'
      ;;
  esac

  printf '%s%s%s%s%s\n' "$PANEL" "$left" "$(repeat_char "$((width - 2))" '-')" "$right" "$RESET"
}

print_box_empty() {
  local width="$1"

  printf '%s|%s%s%s|%s\n' "$PANEL" "$RESET" "$(repeat_char "$((width - 2))" ' ')" "$PANEL" "$RESET"
}

print_box_centered() {
  local text="$1"
  local width="$2"
  local color="${3:-}"
  local content_width=$((width - 4))
  local visible_text left_pad right_pad

  visible_text="$(truncate_text "$text" "$content_width")"
  left_pad=$(((content_width - ${#visible_text}) / 2))
  right_pad=$((content_width - ${#visible_text} - left_pad))

  printf '%s|%s %s%s%s%s%s %s|%s\n' \
    "$PANEL" "$RESET" \
    "$(repeat_char "$left_pad" ' ')" "$color" "$visible_text" "$RESET" "$(repeat_char "$right_pad" ' ')" \
    "$PANEL" "$RESET"
}

print_box_key_value() {
  local label="$1"
  local value="$2"
  local width="$3"
  local content_width=$((width - 4))
  local label_width=14
  local value_width=$((content_width - label_width - 1))
  local visible_value padding

  visible_value="$(truncate_text "$value" "$value_width")"
  padding=$((value_width - ${#visible_value}))

  printf '%s|%s %s%-*s%s %s%s%s%s %s|%s\n' \
    "$PANEL" "$RESET" \
    "$MUTED" "$label_width" "$label" "$RESET" \
    "$BOLD" "$visible_value" "$RESET" "$(repeat_char "$padding" ' ')" \
    "$PANEL" "$RESET"
}

print_hydra_art() {
  local line cols line_width indent

  cols="$(get_term_cols)"

  for line in "${HYDRA_ART[@]}"; do
    line_width="${#line}"
    indent=0

    if (( line_width < cols )); then
      indent=$(((cols - line_width) / 2))
    fi

    printf '%s%s%s%s\n' "$ACCENT" "$(repeat_char "$indent" ' ')" "$line" "$RESET"
  done
}

print_section_title() {
  local title="$1"

  printf '%s>%s %s%s%s\n' "$ACCENT" "$RESET" "$BOLD" "$title" "$RESET"
}

prompt_text() {
  local text="$1"

  printf '%s>%s %s' "$ACCENT" "$RESET" "$text"
}

print_info_message() {
  printf '%s  %s%s\n' "$MUTED" "$1" "$RESET"
}

print_success_message() {
  printf '%sOK%s %s\n' "$SUCCESS" "$RESET" "$1"
}

print_warning_message() {
  printf '%sWARN%s %s\n' "$WARN" "$RESET" "$1"
}

print_error_message() {
  printf '%sERROR%s %s\n' "$ERROR_COLOR" "$RESET" "$1" >&2
}

timestamp() {
  date +%Y%m%d%H%M%S
}

ensure_directory() {
  local path="$1"

  mkdir -p "$path"
}

ensure_parent_directory() {
  local path="$1"
  local parent

  parent="$(dirname -- "$path")"
  mkdir -p "$parent"
}

canonicalize_path() {
  local path="$1"
  local absolute_path parent existing_parent remainder

  if command -v realpath >/dev/null 2>&1 && realpath -m -- / >/dev/null 2>&1; then
    realpath -m -- "$path"
    return 0
  fi

  if command -v readlink >/dev/null 2>&1 && readlink -f -- / >/dev/null 2>&1; then
    if readlink -f -- "$path" 2>/dev/null; then
      return 0
    fi
  fi

  case "$path" in
    /*)
      absolute_path="$path"
      ;;
    *)
      absolute_path="${PWD}/${path}"
      ;;
  esac

  parent="$(dirname -- "$absolute_path")"
  existing_parent="$parent"
  remainder="$(basename -- "$absolute_path")"

  while [[ ! -d "$existing_parent" && "$existing_parent" != "/" ]]; do
    remainder="$(basename -- "$existing_parent")/$remainder"
    existing_parent="$(dirname -- "$existing_parent")"
  done

  if [[ -d "$existing_parent" ]]; then
    (
      cd "$existing_parent"
      printf '%s/%s\n' "$(pwd -P)" "$remainder"
    )
  else
    printf '%s\n' "$absolute_path"
  fi
}

path_is_within_dir() {
  local path="$1"
  local dir="$2"
  local canonical_path canonical_dir

  [[ -n "$path" ]] || return 1

  canonical_path="$(canonicalize_path "$path")"
  canonical_dir="$(canonicalize_path "$dir")"

  [[ "$canonical_path" == "$canonical_dir" || "$canonical_path" == "$canonical_dir"/* ]]
}

is_valid_profile_name() {
  local name="$1"

  [[ -n "$name" ]] || return 1
  [[ "$name" =~ ^[A-Za-z0-9][A-Za-z0-9._-]{0,63}$ ]] || return 1
  [[ "$name" != "." && "$name" != ".." ]] || return 1
  [[ "$name" != .* ]] || return 1
  [[ "$name" != */* ]] || return 1
}

validate_profile_name() {
  local name="$1"

  if ! is_valid_profile_name "$name"; then
    print_error_message 'Profile names must be 1-64 characters, start with a letter or number, and use only letters, numbers, dot, underscore, or dash.'
    return 1
  fi
}

profile_dir_for() {
  local profile="$1"
  local profile_dir canonical_base canonical_profile

  validate_profile_name "$profile" || return 1

  profile_dir="${BASE_DIR}/${profile}"
  canonical_base="$(canonicalize_path "$BASE_DIR")"
  canonical_profile="$(canonicalize_path "$profile_dir")"

  if [[ "$canonical_profile" != "$canonical_base"/* ]]; then
    print_error_message "Profile '$profile' resolves outside $BASE_DIR."
    return 1
  fi

  printf '%s\n' "$canonical_profile"
}

has_visible_profile_dirs() {
  local dir="${1:-$BASE_DIR}"
  local path profile

  shopt -s nullglob
  for path in "$dir"/*; do
    [[ -d "$path" ]] || continue
    profile="$(basename -- "$path")"
    if is_valid_profile_name "$profile"; then
      shopt -u nullglob
      return 0
    fi
  done
  shopt -u nullglob

  return 1
}

legacy_layout_present() {
  [[ -d "$LEGACY_BASE_DIR" ]] || return 1

  if has_visible_profile_dirs "$LEGACY_BASE_DIR"; then
    return 0
  fi

  [[ -f "$LEGACY_LAST_USED_FILE" || -f "$LEGACY_INIT_MARKER_FILE" ]]
}

profile_has_tmux_sessions() {
  local profile="$1"
  local session

  if ! command -v tmux >/dev/null 2>&1; then
    return 1
  fi

  while IFS= read -r session; do
    [[ -n "$session" ]] || continue
    if [[ "$session" == "$profile" || "$session" == "$profile"-* ]]; then
      return 0
    fi
  done < <(tmux list-sessions -F '#{session_name}' 2>/dev/null || true)

  return 1
}

marker_pid() {
  local marker="$1"
  local key value

  [[ -f "$marker" ]] || return 1

  while IFS='=' read -r key value; do
    if [[ "$key" == "pid" ]]; then
      printf '%s\n' "$value"
      return 0
    fi
  done < "$marker"

  return 1
}

marker_is_live() {
  local marker="$1"
  local pid

  pid="$(marker_pid "$marker" 2>/dev/null || true)"
  [[ "$pid" =~ ^[0-9]+$ ]] || return 1
  kill -0 "$pid" 2>/dev/null
}

profile_has_active_marker() {
  local profile="$1"
  local cleanup="${2:-no}"
  local marker

  shopt -s nullglob
  for marker in "$ACTIVE_DIR/${profile}".*.active; do
    if marker_is_live "$marker"; then
      shopt -u nullglob
      return 0
    fi
    if [[ "$cleanup" == "yes" ]]; then
      rm -f -- "$marker"
    fi
  done
  shopt -u nullglob

  return 1
}

profile_is_active_in_current_env() {
  local profile="$1"
  local current_home expected_home profile_dir

  current_home="${CODEX_HOME:-}"
  [[ -n "$current_home" ]] || return 1

  profile_dir="$(profile_dir_for "$profile")" || return 1
  expected_home="$(canonicalize_path "$profile_dir")"
  current_home="$(canonicalize_path "$current_home")"

  [[ "$current_home" == "$expected_home" ]]
}

profile_is_active() {
  local profile="$1"
  local cleanup="${2:-no}"

  if profile_is_active_in_current_env "$profile"; then
    return 0
  fi

  if profile_has_active_marker "$profile" "$cleanup"; then
    return 0
  fi

  if profile_has_tmux_sessions "$profile"; then
    return 0
  fi

  return 1
}

write_active_marker() {
  local profile="$1"
  local marker

  mkdir -p "$ACTIVE_DIR"
  marker="${ACTIVE_DIR}/${profile}.$$.active"
  {
    printf 'profile=%s\n' "$profile"
    printf 'pid=%s\n' "$$"
    printf 'codex_home=%s\n' "$CODEX_HOME"
    printf 'created_at=%s\n' "$(date +%s)"
  } > "$marker"

  export CODEX_PROFILE_NAME="$profile"
  export CODEX_PROFILE_MARKER="$marker"
}

migrate_legacy_profiles() {
  local path profile moved_any=0

  legacy_layout_present || return 0

  if path_is_within_dir "${CODEX_HOME:-}" "$LEGACY_BASE_DIR"; then
    print_warning_message "Legacy profiles are still stored in $LEGACY_BASE_DIR."
    print_warning_message "Current shell is using CODEX_HOME=${CODEX_HOME:-}, so automatic migration is deferred."
    print_info_message "Open the profile manager from a neutral shell, then rerun it to move profiles into $BASE_DIR."
    printf '\n'
    exit 1
  fi

  mkdir -p "$BASE_DIR"

  shopt -s nullglob
  for path in "$LEGACY_BASE_DIR"/*; do
    [[ -d "$path" ]] || continue
    profile="$(basename -- "$path")"
    validate_profile_name "$profile" || exit 1

    if profile_has_tmux_sessions "$profile"; then
      print_warning_message "Legacy profile '$profile' still has a running tmux session."
      print_info_message "Close that session and rerun the profile manager from a neutral shell to move profiles into $BASE_DIR."
      printf '\n'
      shopt -u nullglob
      exit 1
    fi

    if [[ -e "$BASE_DIR/$profile" ]]; then
      print_warning_message "Cannot migrate because $BASE_DIR/$profile already exists."
      print_info_message "Resolve that conflict, then rerun the profile manager from a neutral shell."
      printf '\n'
      shopt -u nullglob
      exit 1
    fi
  done
  shopt -u nullglob

  shopt -s nullglob
  for path in "$LEGACY_BASE_DIR"/*; do
    [[ -d "$path" ]] || continue
    profile="$(basename -- "$path")"
    mv -- "$path" "$BASE_DIR/$profile"
    moved_any=1
  done
  shopt -u nullglob

  if [[ -f "$LEGACY_LAST_USED_FILE" && ! -f "$LAST_USED_FILE" ]]; then
    mv -- "$LEGACY_LAST_USED_FILE" "$LAST_USED_FILE"
    moved_any=1
  fi

  if [[ -f "$LEGACY_INIT_MARKER_FILE" && ! -f "$INIT_MARKER_FILE" ]]; then
    mv -- "$LEGACY_INIT_MARKER_FILE" "$INIT_MARKER_FILE"
  fi

  if (( moved_any )); then
    print_success_message "Migrated legacy profiles from $LEGACY_BASE_DIR into $BASE_DIR."
    printf '\n'
  fi

  rmdir "$LEGACY_BASE_DIR" 2>/dev/null || true
}

load_profiles() {
  local path profile
  PROFILES=()

  [[ -d "$BASE_DIR" ]] || return 0

  shopt -s nullglob
  for path in "$BASE_DIR"/*; do
    [[ -d "$path" ]] || continue
    profile="$(basename -- "$path")"
    is_valid_profile_name "$profile" || continue
    PROFILES+=("$profile")
  done
  shopt -u nullglob
}

get_last_used_profile() {
  if [[ -f "$LAST_USED_FILE" ]]; then
    cat "$LAST_USED_FILE"
  fi
}

profile_exists() {
  local profile="$1"
  local profile_dir

  profile_dir="$(profile_dir_for "$profile" 2>/dev/null)" || return 1
  [[ -d "$profile_dir" ]]
}

require_profile() {
  local profile="$1"

  validate_profile_name "$profile" || return 1

  if ! profile_exists "$profile"; then
    print_error_message "Profile '$profile' does not exist."
    return 1
  fi

  printf '%s\n' "$profile"
}

require_last_used_profile() {
  local profile

  profile="$(get_last_used_profile)"

  if [[ -z "$profile" ]]; then
    print_error_message 'No last-used profile is recorded yet.'
    return 1
  fi

  require_profile "$profile"
}

first_available_profile() {
  local last_used

  load_profiles
  last_used="$(get_last_used_profile)"
  if [[ -n "$last_used" ]] && profile_exists "$last_used"; then
    printf '%s\n' "$last_used"
    return 0
  fi

  if (( ${#PROFILES[@]} > 0 )); then
    printf '%s\n' "${PROFILES[0]}"
    return 0
  fi

  return 1
}

shared_path_for() {
  local name="$1"

  printf '%s/%s\n' "$SHARED_DIR" "$name"
}

ensure_empty_file() {
  local path="$1"

  ensure_parent_directory "$path"
  if [[ ! -e "$path" && ! -L "$path" ]]; then
    : > "$path"
  fi
}

ensure_empty_sqlite_db() {
  local path="$1"

  ensure_parent_directory "$path"
  if [[ -e "$path" || -L "$path" ]]; then
    return 0
  fi

  if command -v sqlite3 >/dev/null 2>&1; then
    sqlite3 "$path" 'PRAGMA user_version;' >/dev/null
  else
    : > "$path"
  fi
}

merge_directory_contents() {
  local source_dir="$1"
  local destination_dir="$2"
  local origin="$3"
  local source_path destination_path conflict_path base suffix

  [[ -d "$source_dir" ]] || return 0
  mkdir -p "$destination_dir"

  shopt -s dotglob nullglob
  for source_path in "$source_dir"/*; do
    base="$(basename -- "$source_path")"
    [[ "$base" == "." || "$base" == ".." ]] && continue
    destination_path="${destination_dir}/${base}"

    if [[ -d "$source_path" && ! -L "$source_path" ]]; then
      if [[ ! -e "$destination_path" && ! -L "$destination_path" ]]; then
        mkdir -p "$destination_path"
      fi
      if [[ -d "$destination_path" && ! -L "$destination_path" ]]; then
        merge_directory_contents "$source_path" "$destination_path" "$origin"
      else
        suffix="$(timestamp)"
        conflict_path="${destination_path}.${origin}.conflict.${suffix}"
        cp -a -- "$source_path" "$conflict_path"
        print_warning_message "Directory conflict copied to $conflict_path"
      fi
    else
      if [[ ! -e "$destination_path" && ! -L "$destination_path" ]]; then
        cp -a -- "$source_path" "$destination_path"
      elif [[ -f "$source_path" && -f "$destination_path" ]] && cmp -s -- "$source_path" "$destination_path"; then
        true
      else
        suffix="$(timestamp)"
        conflict_path="${destination_path}.${origin}.conflict.${suffix}"
        cp -a -- "$source_path" "$conflict_path"
        print_warning_message "File conflict copied to $conflict_path"
      fi
    fi
  done
  shopt -u dotglob nullglob
}

ensure_shared_store() {
  local name source_path destination_path

  mkdir -p "$SHARED_DIR"

  for name in "${SHARED_DIR_NAMES[@]}"; do
    mkdir -p "$(shared_path_for "$name")"
  done

  if [[ ! -e "$SHARED_DIR/AGENTS.md" && ! -L "$SHARED_DIR/AGENTS.md" ]]; then
    if [[ -f "$ROOT_DIR/AGENTS.md" ]]; then
      cp -p -- "$ROOT_DIR/AGENTS.md" "$SHARED_DIR/AGENTS.md"
    else
      : > "$SHARED_DIR/AGENTS.md"
    fi
  fi

  if [[ -d "$ROOT_DIR/agents" ]]; then
    merge_directory_contents "$ROOT_DIR/agents" "$SHARED_DIR/agents" root
  fi

  if [[ -d "$ROOT_DIR/memories" ]]; then
    merge_directory_contents "$ROOT_DIR/memories" "$SHARED_DIR/memories" root
  fi

  for name in "history.jsonl" "session_index.jsonl"; do
    ensure_empty_file "$(shared_path_for "$name")"
  done

  ensure_empty_sqlite_db "$SHARED_DIR/state_5.sqlite"

  for source_path in "$SHARED_DIR/state_5.sqlite-wal" "$SHARED_DIR/state_5.sqlite-shm"; do
    destination_path="$source_path"
    [[ -e "$destination_path" || -L "$destination_path" ]] || true
  done
}

backup_destination_for() {
  local path="$1"
  local backup_root="${2:-}"
  local relative backup_path suffix

  suffix="$(timestamp)"

  if [[ -n "$backup_root" ]]; then
    if [[ "$path" == "$ROOT_DIR"/* ]]; then
      relative="${path#$ROOT_DIR/}"
    else
      relative="$(basename -- "$path")"
    fi
    backup_path="${backup_root}/${relative}"
    ensure_parent_directory "$backup_path"
    if [[ -e "$backup_path" || -L "$backup_path" ]]; then
      backup_path="${backup_path}.${suffix}"
    fi
  else
    backup_path="${path}.backup.${suffix}"
  fi

  printf '%s\n' "$backup_path"
}

move_existing_to_backup() {
  local path="$1"
  local backup_root="${2:-}"
  local backup_path

  if [[ ! -e "$path" && ! -L "$path" ]]; then
    return 0
  fi

  backup_path="$(backup_destination_for "$path" "$backup_root")"
  ensure_parent_directory "$backup_path"
  mv -- "$path" "$backup_path"
  print_warning_message "Existing local state moved to $backup_path"
}

backup_existing_copy() {
  local path="$1"
  local backup_root="$2"
  local backup_path

  if [[ ! -e "$path" && ! -L "$path" ]]; then
    return 0
  fi

  backup_path="$(backup_destination_for "$path" "$backup_root")"
  ensure_parent_directory "$backup_path"
  cp -a -- "$path" "$backup_path"
}

link_shared_path() {
  local label="$1"
  local source_path="$2"
  local destination_path="$3"
  local backup_root="${4:-}"
  local canonical_source canonical_destination link_target

  if [[ ! -e "$source_path" && ! -L "$source_path" ]]; then
    print_error_message "$label source is missing: $source_path"
    return 1
  fi

  ensure_parent_directory "$destination_path"
  canonical_source="$(canonicalize_path "$source_path")"

  if [[ -L "$destination_path" ]]; then
    canonical_destination="$(canonicalize_path "$destination_path")"
    if [[ "$canonical_destination" == "$canonical_source" ]]; then
      return 0
    fi
    link_target="$(readlink "$destination_path" 2>/dev/null || printf 'unknown')"
    print_warning_message "$label linked to $link_target, expected $source_path"
    rm -f -- "$destination_path"
  elif [[ -e "$destination_path" ]]; then
    move_existing_to_backup "$destination_path" "$backup_root"
  fi

  ln -s "$source_path" "$destination_path"
}

cleanup_profile_sqlite_sidecars() {
  local profile_dir="$1"
  local backup_root="${2:-}"
  local sidecar

  for sidecar in "$profile_dir/state_5.sqlite-wal" "$profile_dir/state_5.sqlite-shm"; do
    if [[ -e "$sidecar" || -L "$sidecar" ]]; then
      move_existing_to_backup "$sidecar" "$backup_root"
    fi
  done
}

ensure_profile_shared_files() {
  local profile="$1"
  local backup_root="${2:-}"
  local profile_dir name

  profile_dir="$(profile_dir_for "$profile")" || return 1
  mkdir -p "$profile_dir"
  ensure_shared_store

  for name in "${SHARED_FILE_NAMES[@]}"; do
    link_shared_path "$name" "$(shared_path_for "$name")" "$profile_dir/$name" "$backup_root"
  done

  for name in "${SHARED_DIR_NAMES[@]}"; do
    link_shared_path "$name" "$(shared_path_for "$name")" "$profile_dir/$name" "$backup_root"
  done

  cleanup_profile_sqlite_sidecars "$profile_dir" "$backup_root"
}

codex_home_has_local_chat_state() {
  local codex_home="$1"
  local path name

  [[ -d "$codex_home" ]] || return 1

  for name in "${CHAT_STATE_NAMES[@]}"; do
    path="$codex_home/$name"
    [[ -L "$path" ]] && continue

    if [[ -d "$path" ]]; then
      if [[ -n "$(find "$path" -mindepth 1 -print -quit 2>/dev/null)" ]]; then
        return 0
      fi
    elif [[ -s "$path" ]]; then
      return 0
    fi
  done

  for path in "$codex_home/state_5.sqlite-wal" "$codex_home/state_5.sqlite-shm"; do
    [[ -L "$path" ]] && continue
    [[ -s "$path" ]] && return 0
  done

  return 1
}

root_has_local_chat_state() {
  codex_home_has_local_chat_state "$ROOT_DIR"
}

profile_has_local_chat_state() {
  local profile="$1"
  local profile_dir

  profile_dir="$(profile_dir_for "$profile" 2>/dev/null)" || return 1
  codex_home_has_local_chat_state "$profile_dir"
}

shared_migration_needed() {
  local profile

  if [[ -f "$SHARED_MIGRATION_MARKER" ]]; then
    return 1
  fi

  if root_has_local_chat_state; then
    return 0
  fi

  load_profiles
  for profile in "${PROFILES[@]}"; do
    if profile_has_local_chat_state "$profile"; then
      return 0
    fi
  done

  return 1
}

print_shared_migration_notice_if_needed() {
  shared_migration_needed || return 0

  printf '\n'
  print_warning_message 'Existing Codex chat state was found, but shared-state migration has not been run.'
  print_info_message "Run $(basename "$0") --migrate-shared-state once before launching profile-backed Codex sessions."
  print_info_message "Backups will be written under $BACKUPS_DIR."
  printf '\n'
}

guard_shared_migration_for_profile() {
  local profile="$1"

  if [[ -f "$SHARED_MIGRATION_MARKER" ]]; then
    return 0
  fi

  if root_has_local_chat_state; then
    print_error_message "The default Codex home has local chat state in $ROOT_DIR."
    print_info_message "Run $(basename "$0") --migrate-shared-state before launching profiles."
    return 1
  fi

  if profile_has_local_chat_state "$profile"; then
    print_error_message "Profile '$profile' has profile-local chat state."
    print_info_message "Run $(basename "$0") --migrate-shared-state before launching or repairing this profile."
    return 1
  fi
}

init_default_profiles() {
  local profile

  mkdir -p "$BASE_DIR"

  if [[ -f "$INIT_MARKER_FILE" ]]; then
    return 0
  fi

  if ! has_visible_profile_dirs; then
    for profile in "${DEFAULT_PROFILES[@]}"; do
      mkdir -p "$BASE_DIR/$profile"
      ensure_profile_shared_files "$profile"
    done
  fi

  touch "$INIT_MARKER_FILE"
}

ensure_manager_initialized() {
  mkdir -p "$BASE_DIR"
  migrate_legacy_profiles
  init_default_profiles
  load_profiles
}

print_detail() {
  local label="$1"
  local value="$2"

  printf '  %s%-16s%s %s\n' "$MUTED" "$label" "$RESET" "$value"
}

print_shared_status() {
  local label="$1"
  local source_path="$2"
  local destination_path="$3"
  local canonical_source canonical_destination link_target

  if [[ ! -e "$source_path" && ! -L "$source_path" ]]; then
    if [[ -e "$destination_path" || -L "$destination_path" ]]; then
      print_warning_message "$label: shared source is missing; profile path exists at $destination_path"
    else
      print_info_message "$label: not configured because the shared source is missing."
    fi
    return 0
  fi

  if [[ -L "$destination_path" ]]; then
    canonical_source="$(canonicalize_path "$source_path")"
    canonical_destination="$(canonicalize_path "$destination_path")"
    if [[ "$canonical_destination" == "$canonical_source" ]]; then
      print_success_message "$label: linked to $source_path"
    else
      link_target="$(readlink "$destination_path" 2>/dev/null || printf 'unknown')"
      print_warning_message "$label: linked to $link_target, expected $source_path"
    fi
  elif [[ -e "$destination_path" ]]; then
    print_warning_message "$label: profile-local item exists at $destination_path"
  else
    print_warning_message "$label: missing; expected link to $source_path"
  fi
}

inspect_profile() {
  local profile="$1"
  local profile_dir last_used last_used_status active_status tmux_status marker_status local_chat_status name

  if ! profile_exists "$profile"; then
    print_error_message "Profile '$profile' does not exist."
    return 1
  fi

  profile_dir="$(profile_dir_for "$profile")" || return 1
  last_used="$(get_last_used_profile)"
  last_used_status='no'
  active_status='no'
  tmux_status='no'
  marker_status='no'
  local_chat_status='no'

  if [[ "$last_used" == "$profile" ]]; then
    last_used_status='yes'
  fi

  if profile_is_active_in_current_env "$profile"; then
    active_status='yes'
  fi

  if profile_has_active_marker "$profile" no; then
    marker_status='yes'
  fi

  if command -v tmux >/dev/null 2>&1; then
    if profile_has_tmux_sessions "$profile"; then
      tmux_status='yes'
    fi
  else
    tmux_status='tmux not available'
  fi

  if profile_has_local_chat_state "$profile"; then
    local_chat_status='yes'
  fi

  printf '\n'
  print_section_title 'Profile Details'
  print_detail 'Name' "$profile"
  print_detail 'Path' "$profile_dir"
  print_detail 'Shared store' "$SHARED_DIR"
  print_detail 'Last used' "$last_used_status"
  print_detail 'Active here' "$active_status"
  print_detail 'Active marker' "$marker_status"
  print_detail 'tmux sessions' "$tmux_status"
  print_detail 'Local chats' "$local_chat_status"

  printf '\n'
  print_section_title 'Shared Links'
  for name in "${SHARED_FILE_NAMES[@]}"; do
    print_shared_status "$name" "$(shared_path_for "$name")" "$profile_dir/$name"
  done
  for name in "${SHARED_DIR_NAMES[@]}"; do
    print_shared_status "$name" "$(shared_path_for "$name")" "$profile_dir/$name"
  done
  printf '\n'
}

repair_profile() {
  local profile="$1"

  if ! profile_exists "$profile"; then
    print_error_message "Profile '$profile' does not exist."
    return 1
  fi

  guard_shared_migration_for_profile "$profile" || return 1

  printf '\n'
  print_section_title 'Repair Shared Links'
  ensure_profile_shared_files "$profile"
  print_success_message "Shared links repaired for '$profile'."
  printf '\n'

  inspect_profile "$profile"
}

sqlite_quote_literal() {
  local value="$1"

  printf '%s' "$value" | sed "s/'/''/g"
}

sqlite_quote_identifier() {
  local value="$1"

  printf '"%s"' "$(printf '%s' "$value" | sed 's/"/""/g')"
}

sqlite_integrity_ok() {
  local db_path="$1"
  local result

  result="$(sqlite3 "$db_path" 'PRAGMA integrity_check;' 2>/dev/null || true)"
  [[ "$result" == "ok" ]]
}

sqlite_table_count() {
  local db_path="$1"

  sqlite3 "$db_path" "SELECT count(*) FROM sqlite_master WHERE type='table' AND name NOT LIKE 'sqlite_%';" 2>/dev/null || printf '0\n'
}

sqlite_thread_count() {
  local db_path="$1"

  sqlite3 "$db_path" "SELECT count(*) FROM threads;" 2>/dev/null || printf '0\n'
}

sqlite_schema_dump() {
  local db_path="$1"

  sqlite3 "$db_path" ".schema" 2>/dev/null || true
}

sqlite_backup_to() {
  local source_db="$1"
  local destination_db="$2"
  local escaped_destination

  escaped_destination="$(sqlite_quote_literal "$destination_db")"
  sqlite3 "$source_db" ".backup '${escaped_destination}'"
}

sqlite_merge_into() {
  local source_db="$1"
  local destination_db="$2"
  local table quoted_table escaped_source

  escaped_source="$(sqlite_quote_literal "$source_db")"

  {
    printf "PRAGMA foreign_keys=OFF;\n"
    printf "ATTACH '%s' AS src;\n" "$escaped_source"
    printf "BEGIN IMMEDIATE;\n"
    while IFS= read -r table; do
      [[ -n "$table" ]] || continue
      quoted_table="$(sqlite_quote_identifier "$table")"
      printf 'INSERT OR IGNORE INTO main.%s SELECT * FROM src.%s;\n' "$quoted_table" "$quoted_table"
    done < <(sqlite3 "$destination_db" "SELECT name FROM sqlite_master WHERE type='table' AND name NOT LIKE 'sqlite_%' ORDER BY name;")
    printf "COMMIT;\n"
    printf "DETACH src;\n"
    printf "PRAGMA foreign_keys=ON;\n"
  } | sqlite3 "$destination_db"
}

collect_state_db_candidates() {
  local profile profile_dir db_path

  if [[ -f "$SHARED_DIR/state_5.sqlite" && ! -L "$SHARED_DIR/state_5.sqlite" ]]; then
    printf '%s\n' "$SHARED_DIR/state_5.sqlite"
  fi

  if [[ -f "$ROOT_DIR/state_5.sqlite" && ! -L "$ROOT_DIR/state_5.sqlite" ]]; then
    printf '%s\n' "$ROOT_DIR/state_5.sqlite"
  fi

  load_profiles
  for profile in "${PROFILES[@]}"; do
    profile_dir="$(profile_dir_for "$profile")" || continue
    db_path="$profile_dir/state_5.sqlite"
    if [[ -f "$db_path" && ! -L "$db_path" ]]; then
      printf '%s\n' "$db_path"
    fi
  done
}

migrate_sqlite_state() {
  local backup_root="$1"
  local candidate seed_db candidate_schema seed_schema tmp_db final_db table_count thread_count best_score score
  local integrity foreign_key_errors
  local candidates=()

  final_db="$SHARED_DIR/state_5.sqlite"
  mapfile -t candidates < <(collect_state_db_candidates)

  if (( ${#candidates[@]} == 0 )); then
    ensure_empty_sqlite_db "$final_db"
    return 0
  fi

  if ! command -v sqlite3 >/dev/null 2>&1; then
    print_error_message "sqlite3 is required to merge existing Codex chat state."
    return 1
  fi

  seed_db=""
  best_score=-1

  for candidate in "${candidates[@]}"; do
    if ! sqlite_integrity_ok "$candidate"; then
      print_error_message "SQLite integrity check failed for $candidate."
      return 1
    fi

    table_count="$(sqlite_table_count "$candidate")"
    thread_count="$(sqlite_thread_count "$candidate")"
    score=$((thread_count * 1000 + table_count))
    if (( score > best_score )); then
      best_score="$score"
      seed_db="$candidate"
    fi
  done

  if [[ -z "$seed_db" ]]; then
    print_error_message "No usable SQLite state database was found."
    return 1
  fi

  seed_schema="$(sqlite_schema_dump "$seed_db")"
  for candidate in "${candidates[@]}"; do
    table_count="$(sqlite_table_count "$candidate")"
    if (( table_count == 0 )); then
      continue
    fi
    candidate_schema="$(sqlite_schema_dump "$candidate")"
    if [[ "$candidate_schema" != "$seed_schema" ]]; then
      print_error_message "SQLite schemas differ between $seed_db and $candidate."
      print_info_message "Backups were created under $backup_root. Resolve the schema mismatch manually before relinking shared state."
      return 1
    fi
  done

  tmp_db="${SHARED_DIR}/state_5.sqlite.tmp.$(timestamp)"
  rm -f -- "$tmp_db" "$tmp_db-wal" "$tmp_db-shm"
  sqlite_backup_to "$seed_db" "$tmp_db"

  for candidate in "${candidates[@]}"; do
    [[ "$candidate" == "$seed_db" ]] && continue
    table_count="$(sqlite_table_count "$candidate")"
    (( table_count > 0 )) || continue
    sqlite_merge_into "$candidate" "$tmp_db"
  done

  integrity="$(sqlite3 "$tmp_db" 'PRAGMA integrity_check;')"
  if [[ "$integrity" != "ok" ]]; then
    print_error_message "Merged SQLite integrity check failed: $integrity"
    return 1
  fi

  foreign_key_errors="$(sqlite3 "$tmp_db" 'PRAGMA foreign_key_check;')"
  if [[ -n "$foreign_key_errors" ]]; then
    print_error_message "Merged SQLite foreign key check failed."
    print_info_message "$foreign_key_errors"
    return 1
  fi

  sqlite3 "$tmp_db" 'PRAGMA wal_checkpoint(FULL); PRAGMA journal_mode=DELETE;' >/dev/null

  move_existing_to_backup "$final_db" "$backup_root"
  move_existing_to_backup "$final_db-wal" "$backup_root"
  move_existing_to_backup "$final_db-shm" "$backup_root"
  mv -- "$tmp_db" "$final_db"
  rm -f -- "$tmp_db-wal" "$tmp_db-shm"
}

merge_jsonl_files() {
  local destination="$1"
  local backup_root="$2"
  local tmp_file
  shift 2

  ensure_parent_directory "$destination"
  tmp_file="${destination}.tmp.$(timestamp)"

  if (( $# == 0 )); then
    : > "$tmp_file"
  else
    awk 'length($0) && !seen[$0]++ { print }' "$@" > "$tmp_file"
  fi

  move_existing_to_backup "$destination" "$backup_root"
  mv -- "$tmp_file" "$destination"
}

collect_file_candidates() {
  local name="$1"
  local profile profile_dir path

  path="$SHARED_DIR/$name"
  [[ -f "$path" && ! -L "$path" ]] && printf '%s\n' "$path"

  path="$ROOT_DIR/$name"
  [[ -f "$path" && ! -L "$path" ]] && printf '%s\n' "$path"

  load_profiles
  for profile in "${PROFILES[@]}"; do
    profile_dir="$(profile_dir_for "$profile")" || continue
    path="$profile_dir/$name"
    [[ -f "$path" && ! -L "$path" ]] && printf '%s\n' "$path"
  done
}

copy_first_file_candidate() {
  local name="$1"
  local destination="$2"
  local backup_root="$3"
  local candidate tmp_file selected_candidate=""
  local candidates=()

  mapfile -t candidates < <(collect_file_candidates "$name")
  ensure_parent_directory "$destination"

  for candidate in "${candidates[@]}"; do
    if [[ -s "$candidate" || "$name" == "AGENTS.md" ]]; then
      selected_candidate="$candidate"
      break
    fi
  done

  tmp_file="${destination}.tmp.$(timestamp)"
  if [[ -n "$selected_candidate" ]]; then
    cp -p -- "$selected_candidate" "$tmp_file"
  else
    : > "$tmp_file"
  fi

  move_existing_to_backup "$destination" "$backup_root"
  mv -- "$tmp_file" "$destination"
}

merge_directory_resource() {
  local name="$1"
  local destination="$2"
  local profile profile_dir source_dir

  mkdir -p "$destination"

  source_dir="$ROOT_DIR/$name"
  if [[ -d "$source_dir" && ! -L "$source_dir" ]]; then
    merge_directory_contents "$source_dir" "$destination" root
  fi

  load_profiles
  for profile in "${PROFILES[@]}"; do
    profile_dir="$(profile_dir_for "$profile")" || continue
    source_dir="$profile_dir/$name"
    if [[ -d "$source_dir" && ! -L "$source_dir" ]]; then
      merge_directory_contents "$source_dir" "$destination" "$profile"
    fi
  done
}

backup_all_shared_candidates() {
  local backup_root="$1"
  local profile profile_dir name path

  for name in "${SHARED_FILE_NAMES[@]}" "${SHARED_DIR_NAMES[@]}"; do
    path="$SHARED_DIR/$name"
    backup_existing_copy "$path" "$backup_root"
    path="$ROOT_DIR/$name"
    backup_existing_copy "$path" "$backup_root"
  done

  backup_existing_copy "$SHARED_DIR/state_5.sqlite-wal" "$backup_root"
  backup_existing_copy "$SHARED_DIR/state_5.sqlite-shm" "$backup_root"
  backup_existing_copy "$ROOT_DIR/state_5.sqlite-wal" "$backup_root"
  backup_existing_copy "$ROOT_DIR/state_5.sqlite-shm" "$backup_root"

  load_profiles
  for profile in "${PROFILES[@]}"; do
    profile_dir="$(profile_dir_for "$profile")" || continue
    for name in "${SHARED_FILE_NAMES[@]}" "${SHARED_DIR_NAMES[@]}"; do
      backup_existing_copy "$profile_dir/$name" "$backup_root"
    done
    backup_existing_copy "$profile_dir/state_5.sqlite-wal" "$backup_root"
    backup_existing_copy "$profile_dir/state_5.sqlite-shm" "$backup_root"
  done
}

abort_if_profiles_active() {
  local profile active_any=0

  load_profiles
  for profile in "${PROFILES[@]}"; do
    if profile_is_active "$profile" yes; then
      print_error_message "Profile '$profile' appears active. Close Codex/shell/tmux sessions before migration."
      active_any=1
    fi
  done

  (( active_any == 0 ))
}

migrate_shared_state() {
  local backup_root name profile profile_dir
  local history_candidates=()
  local index_candidates=()

  mkdir -p "$BASE_DIR" "$SHARED_DIR" "$BACKUPS_DIR"
  load_profiles
  abort_if_profiles_active || return 1

  backup_root="${BACKUPS_DIR}/shared-migration-$(timestamp)"
  mkdir -p "$backup_root"
  backup_all_shared_candidates "$backup_root"

  printf '\n'
  print_section_title 'Migrate Shared State'
  print_info_message "Backup directory: $backup_root"

  copy_first_file_candidate "AGENTS.md" "$SHARED_DIR/AGENTS.md" "$backup_root"

  for name in "agents" "memories" "sessions" "shell_snapshots"; do
    merge_directory_resource "$name" "$SHARED_DIR/$name"
  done

  mapfile -t history_candidates < <(collect_file_candidates "history.jsonl")
  merge_jsonl_files "$SHARED_DIR/history.jsonl" "$backup_root" "${history_candidates[@]}"

  mapfile -t index_candidates < <(collect_file_candidates "session_index.jsonl")
  merge_jsonl_files "$SHARED_DIR/session_index.jsonl" "$backup_root" "${index_candidates[@]}"

  migrate_sqlite_state "$backup_root"

  touch "$SHARED_MIGRATION_MARKER"

  load_profiles
  for profile in "${PROFILES[@]}"; do
    profile_dir="$(profile_dir_for "$profile")" || continue
    mkdir -p "$profile_dir"
    ensure_profile_shared_files "$profile" "$backup_root"
  done

  print_success_message "Shared chats, memories, and profile links migrated into $SHARED_DIR."
  printf '\n'
}

set_profile_env() {
  local profile="$1"
  local profile_dir

  profile_dir="$(profile_dir_for "$profile")" || return 1
  guard_shared_migration_for_profile "$profile" || return 1

  export CODEX_HOME="$profile_dir"
  mkdir -p "$CODEX_HOME"
  ensure_profile_shared_files "$profile"
  printf '%s' "$profile" > "$LAST_USED_FILE"
  write_active_marker "$profile"
}

add_profile() {
  local name

  read -r -p "$(prompt_text 'New profile name: ')" name
  validate_profile_name "$name" || return 1

  if [[ -e "$BASE_DIR/$name" || -L "$BASE_DIR/$name" ]]; then
    print_error_message "Profile '$name' already exists."
    printf '\n'
    return 1
  fi

  mkdir -p "$BASE_DIR/$name"
  ensure_profile_shared_files "$name"
  load_profiles
  print_success_message "Profile '$name' created."
  printf '\n'
}

rename_profile() {
  local old_name new_name last_used="" old_dir new_dir

  old_name="$(choose_profile 'Choose profile to rename: ')" || return 1

  if profile_is_active "$old_name" yes; then
    print_error_message "Cannot rename '$old_name' while it appears active."
    print_info_message 'Close related Codex, shell, or tmux sessions, then retry.'
    printf '\n'
    return 1
  fi

  read -r -p "$(prompt_text "New name for '$old_name': ")" new_name
  validate_profile_name "$new_name" || return 1

  if [[ "$new_name" == "$old_name" ]]; then
    print_error_message 'New name is the same as the old one.'
    printf '\n'
    return 1
  fi

  if [[ -e "$BASE_DIR/$new_name" || -L "$BASE_DIR/$new_name" ]]; then
    print_error_message "Profile '$new_name' already exists."
    printf '\n'
    return 1
  fi

  old_dir="$(profile_dir_for "$old_name")" || return 1
  new_dir="$(profile_dir_for "$new_name")" || return 1
  last_used="$(get_last_used_profile)"

  mv -- "$old_dir" "$new_dir"
  ensure_profile_shared_files "$new_name"

  if [[ "$last_used" == "$old_name" ]]; then
    printf '%s' "$new_name" > "$LAST_USED_FILE"
  fi

  load_profiles
  print_success_message "Renamed '$old_name' -> '$new_name'."
  printf '\n'
}

archive_profile() {
  local name confirm last_used="" profile_dir archive_path suffix

  name="$(choose_profile 'Choose profile to archive: ')" || return 1

  if profile_is_active "$name" yes; then
    print_error_message "Cannot archive '$name' while it appears active."
    print_info_message 'Close related Codex, shell, or tmux sessions, then retry.'
    printf '\n'
    return 1
  fi

  profile_dir="$(profile_dir_for "$name")" || return 1
  suffix="$(timestamp)"
  archive_path="${ARCHIVE_DIR}/${name}.${suffix}"

  print_warning_message "This will move the profile to: $archive_path"
  read -r -p "$(prompt_text 'Type the profile name to confirm: ')" confirm

  if [[ "$confirm" != "$name" ]]; then
    print_info_message 'Archive cancelled.'
    printf '\n'
    return 1
  fi

  mkdir -p "$ARCHIVE_DIR"
  last_used="$(get_last_used_profile)"
  mv -- "$profile_dir" "$archive_path"

  if [[ "$last_used" == "$name" ]]; then
    rm -f -- "$LAST_USED_FILE"
  fi

  load_profiles
  print_success_message "Profile '$name' archived at $archive_path."
  printf '\n'
}

session_exists_in_home() {
  local codex_home="$1"
  local session_id="$2"
  local path
  local matches=()

  shopt -s nullglob
  matches=("$codex_home"/sessions/*/*/*/rollout-*-"$session_id".jsonl)
  shopt -u nullglob

  for path in "${matches[@]}"; do
    [[ -f "$path" ]] || continue
    return 0
  done

  return 1
}

find_legacy_profile_for_session() {
  local session_id="$1"
  local path rel profile sessions_dir
  local found_profile=""
  local matches=()

  shopt -s nullglob
  for sessions_dir in "$BASE_DIR"/*/sessions; do
    [[ -L "$sessions_dir" ]] && continue
    matches=("$sessions_dir"/*/*/*/rollout-*-"$session_id".jsonl)
    for path in "${matches[@]}"; do
      [[ -f "$path" ]] || continue
      rel="${path#$BASE_DIR/}"
      profile="${rel%%/*}"

      if [[ -n "$found_profile" && "$found_profile" != "$profile" ]]; then
        print_error_message "Session ID '$session_id' matched multiple legacy profiles: $found_profile and $profile."
        return 2
      fi

      found_profile="$profile"
    done
  done
  shopt -u nullglob

  [[ -n "$found_profile" ]] || return 1
  printf '%s\n' "$found_profile"
}

launch_codex_default_home() {
  export CODEX_HOME="$ROOT_DIR"

  printf '\n'
  print_success_message 'Launching Codex with default home'
  print_info_message "CODEX_HOME=$CODEX_HOME"
  if (( $# > 0 )); then
    print_info_message "codex arguments: $*"
  fi
  printf '\n'

  exec codex "$@"
}

resume_codex_by_session() {
  local session_id="$1"
  local profile status
  shift

  ensure_manager_initialized
  print_shared_migration_notice_if_needed

  if session_exists_in_home "$SHARED_DIR" "$session_id"; then
    profile="$(first_available_profile)" || {
      print_error_message 'No profile exists for resuming the shared session.'
      exit 1
    }
    launch_codex "$profile" resume "$session_id" "$@"
  fi

  if profile="$(find_legacy_profile_for_session "$session_id")"; then
    print_warning_message "Session was found in legacy profile-local storage. Consider running --migrate-shared-state."
    launch_codex "$profile" resume "$session_id" "$@"
  else
    status=$?
    if (( status == 2 )); then
      exit 1
    fi
  fi

  if session_exists_in_home "$ROOT_DIR" "$session_id"; then
    launch_codex_default_home resume "$session_id" "$@"
  fi

  print_error_message "No saved session found with ID '$session_id' in $SHARED_DIR, $BASE_DIR, or $ROOT_DIR/sessions."
  print_info_message 'Run --migrate-shared-state if the session belongs to an older profile layout.'
  exit 1
}

launch_codex() {
  local profile="$1"
  shift

  set_profile_env "$profile"

  printf '\n'
  print_success_message "Launching Codex with profile: $profile"
  print_info_message "CODEX_HOME=$CODEX_HOME"
  print_info_message "Shared store=$SHARED_DIR"
  if (( $# > 0 )); then
    print_info_message "codex arguments: $*"
  fi
  printf '\n'

  exec codex "$@"
}

open_shell() {
  local profile="$1"
  set_profile_env "$profile"

  printf '\n'
  print_success_message "Activating profile shell: $profile"
  print_info_message "CODEX_HOME=$CODEX_HOME"
  print_info_message "Shared store=$SHARED_DIR"
  printf '\n'

  exec "${SHELL:-/bin/bash}"
}

open_tmux() {
  local profile="$1"
  local session_name suffix

  set_profile_env "$profile"

  if ! command -v tmux >/dev/null 2>&1; then
    print_error_message 'tmux is not installed or not in PATH.'
    exit 1
  fi

  session_name="$profile"
  suffix=1

  while tmux has-session -t "$session_name" >/dev/null 2>&1; do
    session_name="${profile}-${suffix}"
    suffix=$((suffix + 1))
  done

  printf '\n'
  print_success_message "Opening tmux session: $session_name"
  print_info_message "CODEX_HOME=$CODEX_HOME"
  print_info_message "Shared store=$SHARED_DIR"
  printf '\n'

  exec tmux new-session -s "$session_name"
}

print_header() {
  local last_used=""
  local width

  last_used="$(get_last_used_profile)"
  width="$(get_panel_width)"

  printf '\n'
  print_hydra_art
  printf '\n'
  print_box_border "$width" top
  print_box_empty "$width"
  print_box_centered "$APP_NAME" "$width" "$BOLD$ACCENT"
  print_box_centered "$APP_SUBTITLE" "$width" "$DIM"
  print_box_empty "$width"
  print_box_border "$width" middle
  print_box_key_value 'Base' "$BASE_DIR" "$width"
  print_box_key_value 'Shared' "$SHARED_DIR" "$width"
  print_box_key_value 'Profiles' "${#PROFILES[@]}" "$width"
  print_box_key_value 'Last used' "${last_used:-none}" "$width"
  print_box_border "$width" bottom
  printf '\n'
}

print_profiles() {
  local i profile marker="" last_used="" bullet=""

  last_used="$(get_last_used_profile)"

  print_section_title 'Profiles'

  if (( ${#PROFILES[@]} == 0 )); then
    print_info_message 'No profiles yet.'
  else
    for i in "${!PROFILES[@]}"; do
      profile="${PROFILES[$i]}"
      marker=""
      bullet="o"
      if [[ "$last_used" == "$profile" ]]; then
        marker=' last used'
        bullet="*"
      fi
      printf '  %s%s%s  %s%-24s%s %s%s%s\n' \
        "$ACCENT" "$bullet" "$RESET" \
        "$BOLD" "$profile" "$RESET" \
        "$MUTED" "$marker" "$RESET"
    done
  fi

  printf '\n'
  print_section_title 'Actions'
  for i in "${!TOOL_LABELS[@]}"; do
    printf '  %s[%d]%s %s\n' "$ACCENT" "$((i + 1))" "$RESET" "${TOOL_LABELS[$i]}"
  done
  printf '\n'
}

choose_profile() {
  local prompt="${1:-Choose profile number (Enter to cancel): }"
  local choice i marker="" last_used=""

  if (( ${#PROFILES[@]} == 0 )); then
    print_error_message 'No profiles available.'
    return 1
  fi

  last_used="$(get_last_used_profile)"

  while true; do
    {
      printf '\n'
      print_section_title 'Select Profile'
      for i in "${!PROFILES[@]}"; do
        marker=""
        if [[ "$last_used" == "${PROFILES[$i]}" ]]; then
          marker=' last used'
        fi
        printf '  %s[%d]%s %s%s%s %s%s%s\n' \
          "$ACCENT" "$((i + 1))" "$RESET" \
          "$BOLD" "${PROFILES[$i]}" "$RESET" \
          "$MUTED" "$marker" "$RESET"
      done
      printf '\n'
      print_info_message 'Press Enter to cancel.'
      printf '\n'
    } >&2

    read -r -p "$(prompt_text "$prompt")" choice >&2

    if [[ -z "$choice" ]]; then
      return 1
    fi

    if [[ "$choice" =~ ^[0-9]+$ ]] && (( choice >= 1 && choice <= ${#PROFILES[@]} )); then
      printf '%s\n' "${PROFILES[$((choice - 1))]}"
      return 0
    fi

    print_error_message 'Invalid selection.'
  done
}

print_usage() {
  local script_name

  script_name="$(basename "$0")"

  cat <<USAGE
Usage:
  $script_name                              Open the interactive menu
  $script_name --last [CODEX_ARGS...]       Launch Codex with the last-used profile
  $script_name --codex PROFILE [ARGS]       Launch Codex with PROFILE
  $script_name --resume SESSION_ID [ARGS]   Resume a saved shared session
  $script_name --tmux PROFILE               Open tmux with PROFILE
  $script_name --shell PROFILE              Enter a shell with PROFILE active
  $script_name --inspect PROFILE            Show profile status and shared links
  $script_name --repair PROFILE             Repair shared links, then inspect PROFILE
  $script_name --migrate-shared-state       Merge old local chats into ~/.codex/shared
  $script_name --help                       Show this help

Profiles keep account-local auth/config files, while chats, memories, sessions,
and thread state are shared through:
  $SHARED_DIR
USAGE
}

handle_cli_args() {
  local option="${1:-}"
  local profile session_id

  if (( $# == 0 )); then
    return 0
  fi

  case "$option" in
    -h|--help)
      if (( $# != 1 )); then
        print_error_message '--help does not accept extra arguments.'
        exit 2
      fi
      print_usage
      exit 0
      ;;
    --migrate-shared-state)
      if (( $# != 1 )); then
        print_error_message '--migrate-shared-state does not accept extra arguments.'
        print_info_message "Run $(basename "$0") --help for usage."
        exit 2
      fi
      ensure_manager_initialized
      migrate_shared_state
      exit 0
      ;;
    --last)
      shift
      ensure_manager_initialized
      print_shared_migration_notice_if_needed
      profile="$(require_last_used_profile)" || exit 1
      launch_codex "$profile" "$@"
      ;;
    --resume)
      if (( $# < 2 )); then
        print_error_message '--resume requires a session ID.'
        print_info_message "Run $(basename "$0") --help for usage."
        exit 2
      fi
      session_id="$2"
      shift 2
      resume_codex_by_session "$session_id" "$@"
      ;;
    --codex)
      if (( $# < 2 )); then
        print_error_message '--codex requires a profile name.'
        print_info_message "Run $(basename "$0") --help for usage."
        exit 2
      fi

      ensure_manager_initialized
      print_shared_migration_notice_if_needed
      profile="$(require_profile "$2")" || exit 1
      shift 2
      launch_codex "$profile" "$@"
      ;;
    --tmux|--shell|--repair)
      if (( $# != 2 )); then
        print_error_message "$option requires exactly one profile name."
        print_info_message "Run $(basename "$0") --help for usage."
        exit 2
      fi

      ensure_manager_initialized
      print_shared_migration_notice_if_needed
      profile="$(require_profile "$2")" || exit 1

      case "$option" in
        --tmux)
          open_tmux "$profile"
          ;;
        --shell)
          open_shell "$profile"
          ;;
        --repair)
          repair_profile "$profile"
          exit 0
          ;;
      esac
      ;;
    --inspect)
      if (( $# != 2 )); then
        print_error_message '--inspect requires exactly one profile name.'
        print_info_message "Run $(basename "$0") --help for usage."
        exit 2
      fi

      load_profiles
      profile="$(require_profile "$2")" || exit 1
      inspect_profile "$profile"
      exit 0
      ;;
    *)
      print_error_message "Unknown option: $option"
      print_info_message "Run $(basename "$0") --help for usage."
      exit 2
      ;;
  esac
}

main_menu() {
  local selected_profile choice
  local codex_option tmux_option inspect_option repair_option shell_option migrate_option add_option rename_option archive_option quit_option

  ensure_manager_initialized
  print_shared_migration_notice_if_needed

  while true; do
    load_profiles
    print_header
    print_profiles

    read -r -p "$(prompt_text 'Choose an option: ')" choice

    codex_option=1
    tmux_option=2
    inspect_option=3
    repair_option=4
    shell_option=5
    migrate_option=6
    add_option=7
    rename_option=8
    archive_option=9
    quit_option=10

    case "$choice" in
      "$codex_option")
        selected_profile="$(choose_profile 'Choose profile for Codex: ')" || continue
        launch_codex "$selected_profile"
        ;;
      "$tmux_option")
        selected_profile="$(choose_profile 'Choose profile for tmux: ')" || continue
        open_tmux "$selected_profile"
        ;;
      "$inspect_option")
        selected_profile="$(choose_profile 'Choose profile to inspect: ')" || continue
        inspect_profile "$selected_profile" || true
        ;;
      "$repair_option")
        selected_profile="$(choose_profile 'Choose profile to repair: ')" || continue
        repair_profile "$selected_profile" || true
        ;;
      "$shell_option")
        selected_profile="$(choose_profile 'Choose profile to activate in shell: ')" || continue
        open_shell "$selected_profile"
        ;;
      "$migrate_option")
        migrate_shared_state || true
        ;;
      "$add_option")
        add_profile || true
        ;;
      "$rename_option")
        rename_profile || true
        ;;
      "$archive_option")
        archive_profile || true
        ;;
      "$quit_option")
        print_info_message 'Bye.'
        exit 0
        ;;
      *)
        print_error_message 'Invalid option.'
        printf '\n'
        ;;
    esac
  done
}

setup_theme
handle_cli_args "$@"
main_menu
