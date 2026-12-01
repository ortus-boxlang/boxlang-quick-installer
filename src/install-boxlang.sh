#!/bin/sh
# IMPORTANT: This script intentionally targets POSIX /bin/sh.
# Do not change the shebang back to Bash or reintroduce Bash-only syntax.
# It must remain compatible with Alpine BusyBox ash and standard /bin/sh.

# BoxLang Installer Script
# This script helps install BoxLang® runtime and tools on your system.
# Author: BoxLang Team
# Version: @build.version@
# License: Apache License, Version 2.0

# Only enable exit-on-error after the non-critical colorization stuff,
# which may fail on systems lacking tput or terminfo
set -e

# We need this in case the target OS we are installing in does not have a `TERM` implementation declared
# or when TERM is set to problematic values like "unknown" (common in CI environments like GitHub Actions)
if [ -z "$TERM" ] || [ "$TERM" = "unknown" ] || [ "$TERM" = "dumb" ]; then
	export TERM="xterm-256color"
fi

###########################################################################
# Global Variables + Helpers
###########################################################################

# Global Variables
INSTALLER_VERSION="@build.version@"
TEMP_DIR="${TMPDIR:-/tmp}"
SCRIPT_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
# prompt = ask, automatic = install, skip = require Java without installing it
INSTALL_COMMANDBOX=true
JAVA_INSTALL_MODE="automatic"
NON_INTERACTIVE=false
# local paths to skip downloads (empty = download from remote)
BOXLANG_PATH=""
MINISERVER_PATH=""
INSTALLER_SCRIPTS_PATH=""

# UI state
VERBOSE=false
INTERACTIVE=false
PROMPT_DEVICE=""
RICH_TERMINAL=false
LOG_FILE=""
TASK_OUTPUT_FILE=""
TASK_STATUS_FILE=""
ACTIVE_PID=""
MENU_KEY=""
MENU_LABELS=""
MENU_HINTS=""
MENU_CHOICES=""
MENU_RESULT=""
TASK_PROGRESS=no
TASK_OUTPUT=quiet
CUSTOM_VERSION=""
INSTALL_DECISION=""
INSTALL_HOME=""
INSTALL_BIN=""
COLOR_LAYER_ONE="" COLOR_LAYER_TWO="" COLOR_ORANGE=""
ESC=$(printf '\033')
CR=$(printf '\r')

###########################################################################
# Strata-style UI helpers (POSIX sh)
###########################################################################

detect_terminal() {
	COLOR_GREEN="$GREEN" COLOR_CYAN="$CYAN" COLOR_YELLOW="$YELLOW" COLOR_RED="$RED"
	COLOR_LAYER_ONE="$BLUE" COLOR_LAYER_TWO="$MAGENTA"
	COLOR_ORANGE="$(printf '\033[38;5;208m')"
	DIM=""
	PROMPT_DEVICE=""
	if [ -r /dev/tty ] && [ -w /dev/tty ] && ( : < /dev/tty ) 2>/dev/null; then
		PROMPT_DEVICE=/dev/tty
	fi
	if [ "$NON_INTERACTIVE" = true ]; then
		INTERACTIVE=false
	elif [ -n "$PROMPT_DEVICE" ]; then
		INTERACTIVE=true
	else
		INTERACTIVE=false
		NON_INTERACTIVE=true
	fi
	if [ -t 1 ] && [ "${TERM:-dumb}" != dumb ] && [ -z "${NO_COLOR:-}" ]; then
		if [ -n "$PROMPT_DEVICE" ] && command -v stty >/dev/null 2>&1; then
			ui_rows=$(stty size < "$PROMPT_DEVICE" 2>/dev/null | awk '{print $1}')
			ui_cols=$(stty size < "$PROMPT_DEVICE" 2>/dev/null | awk '{print $2}')
			if [ "${ui_rows:-0}" -ge 24 ] 2>/dev/null && [ "${ui_cols:-0}" -ge 64 ] 2>/dev/null; then
				RICH_TERMINAL=true
			fi
		fi
	fi
}

ui_info() {
	printf '  %s✓%s  %s\n' "$COLOR_GREEN" "$NORMAL" "$*"
}

ui_note() {
	printf '  %s!%s  %s\n' "$COLOR_YELLOW" "$NORMAL" "$*" >&2
}

ui_warn() {
	printf '  %s!%s  %s\n' "$COLOR_YELLOW" "$NORMAL" "$*" >&2
	[ -z "$LOG_FILE" ] || printf 'warning: %s\n' "$*" >> "$LOG_FILE"
}

ui_section() {
	printf '\n  %s%s%s%s\n\n' "$COLOR_CYAN" "$BOLD" "$*" "$NORMAL"
}

ui_divider() {
	if [ "$RICH_TERMINAL" = true ]; then
		printf '  %s────────────────────────────────────────────────────────────%s\n' "$DIM" "$NORMAL"
	fi
}

show_banner() {
	ui_logo_plain=$(cat <<'BOXPLAIN'
             ⠈⠑⠲⣤⡀
        ⢀⣴⣿⣿⣷⣦⣄ ⠈⠻⣷⣄
      ⢠⣾⣿⣿⣿⣿⣿⣿⣿⣷⡄ ⠈⢿⣷⡄
        ⠈⠙⠻⣿⣿⣿⣿⣿⣿⡆ ⠘⣿⣿⡄
           ⠈⢿⣿⣿⣿⣿⣿  ⢻⣿⣿
            ⠸⣿⣿⣿⣿⣿  ⣸⣿⣿⡆
            ⢠⣿⣿⣿⣿⡏  ⣿⣿⣿⠇
            ⣼⣿⣿⣿⠏  ⣼⣿⣿⡿
         ⢀⣠⣾⣿⡿⠟⠁ ⢀⣾⣿⣿⣿⠃
⢠⣿⣿⠄    ⠚⠛⠛⠉⠁ ⢀⣠⣶⣿⣿⣿⡿⠁
 ⠉⠉⢾⣿⣶⣦⣤⣤⣤⣤⣤⣶⣾⣿⣿⣿⣿⠿⠋
    ⠈⠛⠻⠿⣿⣿⣿⣿⣿⣿⠿⠟⠋⠁
BOXPLAIN
	)
	ui_logo_color=$(cat <<'BOXCOLOR'
             [38;2;0;239;177m⠈[38;2;0;241;171m⠑[38;2;0;242;165m⠲[38;2;0;244;159m⣤[38;2;0;246;153m⡀
        [38;2;0;232;207m⢀[38;2;0;233;201m⣴[38;2;0;235;195m⣿[38;2;0;236;189m⣿[38;2;0;238;183m⣷[38;2;0;239;177m⣦[38;2;0;241;171m⣄ [38;2;0;244;159m⠈[38;2;0;246;153m⠻[38;2;0;247;147m⣷[38;2;0;249;141m⣄
      [38;2;0;228;219m⢠[38;2;0;230;213m⣾[38;2;0;232;207m⣿[38;2;0;233;201m⣿[38;2;0;235;195m⣿[38;2;0;236;189m⣿[38;2;0;238;183m⣿[38;2;0;239;177m⣿[38;2;0;241;171m⣿[38;2;0;242;165m⣷[38;2;0;244;159m⡄ [38;2;0;247;147m⠈[38;2;0;249;141m⢿[38;2;0;250;135m⣷[38;2;0;252;129m⡄
        [38;2;0;232;207m⠈[38;2;0;233;201m⠙[38;2;0;235;195m⠻[38;2;0;236;189m⣿[38;2;0;238;183m⣿[38;2;0;239;177m⣿[38;2;0;241;171m⣿[38;2;0;242;165m⣿[38;2;0;244;159m⣿[38;2;0;246;153m⡆ [38;2;0;249;141m⠘[38;2;0;250;135m⣿[38;2;0;252;129m⣿[38;2;0;253;123m⡄
           [38;2;0;236;189m⠈[38;2;0;238;183m⢿[38;2;0;239;177m⣿[38;2;0;241;171m⣿[38;2;0;242;165m⣿[38;2;0;244;159m⣿[38;2;0;246;153m⣿  [38;2;0;250;135m⢻[38;2;0;252;129m⣿[38;2;0;253;123m⣿
            [38;2;0;238;183m⠸[38;2;0;239;177m⣿[38;2;0;241;171m⣿[38;2;0;242;165m⣿[38;2;0;244;159m⣿[38;2;0;246;153m⣿  [38;2;0;250;135m⣸[38;2;0;252;129m⣿[38;2;0;253;123m⣿[38;2;0;255;117m⡆
            [38;2;0;238;183m⢠[38;2;0;239;177m⣿[38;2;0;241;171m⣿[38;2;0;242;165m⣿[38;2;0;244;159m⣿[38;2;0;246;153m⡏  [38;2;0;250;135m⣿[38;2;0;252;129m⣿[38;2;0;253;123m⣿[38;2;0;255;117m⠇
            [38;2;0;238;183m⣼[38;2;0;239;177m⣿[38;2;0;241;171m⣿[38;2;0;242;165m⣿[38;2;0;244;159m⠏  [38;2;0;249;141m⣼[38;2;0;250;135m⣿[38;2;0;252;129m⣿[38;2;0;253;123m⡿
         [38;2;0;233;201m⢀[38;2;0;235;195m⣠[38;2;0;236;189m⣾[38;2;0;238;183m⣿[38;2;0;239;177m⡿[38;2;0;241;171m⠟[38;2;0;242;165m⠁ [38;2;0;246;153m⢀[38;2;0;247;147m⣾[38;2;0;249;141m⣿[38;2;0;250;135m⣿[38;2;0;252;129m⣿[38;2;0;253;123m⠃
[38;2;0;219;255m⢠[38;2;0;221;249m⣿[38;2;0;222;243m⣿[38;2;0;224;237m⠄    [38;2;0;232;207m⠚[38;2;0;233;201m⠛[38;2;0;235;195m⠛[38;2;0;236;189m⠉[38;2;0;238;183m⠁ [38;2;0;241;171m⢀[38;2;0;242;165m⣠[38;2;0;244;159m⣶[38;2;0;246;153m⣿[38;2;0;247;147m⣿[38;2;0;249;141m⣿[38;2;0;250;135m⡿[38;2;0;252;129m⠁
 [38;2;0;221;249m⠉[38;2;0;222;243m⠉[38;2;0;224;237m⢾[38;2;0;225;231m⣿[38;2;0;227;225m⣶[38;2;0;228;219m⣦[38;2;0;230;213m⣤[38;2;0;232;207m⣤[38;2;0;233;201m⣤[38;2;0;235;195m⣤[38;2;0;236;189m⣤[38;2;0;238;183m⣶[38;2;0;239;177m⣾[38;2;0;241;171m⣿[38;2;0;242;165m⣿[38;2;0;244;159m⣿[38;2;0;246;153m⣿[38;2;0;247;147m⠿[38;2;0;249;141m⠋
    [38;2;0;225;231m⠈[38;2;0;227;225m⠛[38;2;0;228;219m⠻[38;2;0;230;213m⠿[38;2;0;232;207m⣿[38;2;0;233;201m⣿[38;2;0;235;195m⣿[38;2;0;236;189m⣿[38;2;0;238;183m⣿[38;2;0;239;177m⣿[38;2;0;241;171m⠿[38;2;0;242;165m⠟[38;2;0;244;159m⠋[38;2;0;246;153m⠁
BOXCOLOR
	)
	ui_banner_text=$(cat <<'BOXTEXT'

  B O X L A N G

  The software productivity platform

  www.boxlang.io


  BoxLang Quick Installer




BOXTEXT
	)
	ui_lines="$ui_logo_plain"
	if [ -t 1 ] && [ "${TERM:-dumb}" != dumb ] && [ -z "${NO_COLOR:-}" ]; then
		ui_lines="$ui_logo_color"
	fi
	ui_i=1
	printf '
'
	while [ "$ui_i" -le 12 ]; do
		ui_line=$(printf '%s
' "$ui_lines" | sed -n "${ui_i}p")
		ui_text=$(printf '%s
' "$ui_banner_text" | sed -n "${ui_i}p")
		printf '%b%s%b
' "$ui_line" "$ui_text" "$NORMAL"
		ui_i=$((ui_i + 1))
	done
	printf '
'
}

show_system() {
	ui_system="Unknown system"
	if [ -r /etc/os-release ]; then
		# shellcheck disable=SC1091
		. /etc/os-release
		ui_system="${PRETTY_NAME:-${ID:-Unknown system}}"
	elif command -v sw_vers >/dev/null 2>&1; then
		ui_system="macOS $(sw_vers -productVersion 2>/dev/null)"
	fi
	ui_arch="$(uname -m 2>/dev/null)"
	case "$ui_arch" in
		x86_64|amd64) ui_arch=x64 ;;
		arm64|aarch64) ui_arch=arm64 ;;
	esac
	ui_shell="${SHELL##*/}"
	printf '  %s%s · %s · shell: %s%s\n' "$DIM" "$ui_system" "$ui_arch" "$ui_shell" "$NORMAL"
}

menu_at() {
	printf '%s\n' "$1" | sed -n "$2p"
}

menu_count() {
	printf '%s\n' "$1" | wc -l | tr -d ' '
}

menu_set_choice() {
	ui_idx=1
	ui_out=""
	ui_count=$(menu_count "$MENU_CHOICES")
	while [ "$ui_idx" -le "$ui_count" ]; do
		ui_value=$(menu_at "$MENU_CHOICES" "$ui_idx")
		if [ "$ui_idx" -eq "$1" ]; then ui_value="$2"; fi
		if [ -z "$ui_out" ]; then ui_out="$ui_value"; else ui_out="$ui_out
$ui_value"; fi
		ui_idx=$((ui_idx + 1))
	done
	MENU_CHOICES="$ui_out"
}

read_menu_key() {
	MENU_KEY=""
	if [ -z "$PROMPT_DEVICE" ]; then return 1; fi
	if command -v stty >/dev/null 2>&1 && command -v dd >/dev/null 2>&1; then
		ui_stty=$(stty -g < "$PROMPT_DEVICE" 2>/dev/null) || return 1
		stty raw -echo min 1 time 0 < "$PROMPT_DEVICE" 2>/dev/null || return 1
		ui_first=$(dd bs=1 count=1 2>/dev/null < "$PROMPT_DEVICE")
		if [ "$ui_first" = "$ESC" ]; then
			stty raw -echo min 0 time 1 < "$PROMPT_DEVICE" 2>/dev/null || true
			ui_rest=$(dd bs=1 count=2 2>/dev/null < "$PROMPT_DEVICE")
			MENU_KEY="$ui_first$ui_rest"
		else
			MENU_KEY="$ui_first"
		fi
		stty "$ui_stty" < "$PROMPT_DEVICE" 2>/dev/null || true
	else
		IFS= read -r MENU_KEY < "$PROMPT_DEVICE" || return 1
	fi
	[ -n "$MENU_KEY" ]
}

select_menu() {
	MENU_LABELS="$2"
	MENU_HINTS="$3"
	MENU_CHOICES="$4"
	ui_multiple="$5"
	ui_active=1
	ui_count=$(menu_count "$MENU_LABELS")
	ui_saved=false
	if [ "$RICH_TERMINAL" = true ]; then
		ui_rows=$((ui_count + 12))
		ui_i=0
		while [ "$ui_i" -lt "$ui_rows" ]; do printf '\n'; ui_i=$((ui_i + 1)); done
		printf '\033[%dA\0337\033[?25l' "$ui_rows"
		ui_saved=true
	fi
	while true; do
		if [ "$ui_saved" = true ]; then printf '\0338\033[J'; fi
		ui_section "$1"
		ui_i=1
		while [ "$ui_i" -le "$ui_count" ]; do
			ui_label=$(menu_at "$MENU_LABELS" "$ui_i")
			ui_choice=$(menu_at "$MENU_CHOICES" "$ui_i")
			ui_marker=" "
			ui_color="$NORMAL"
			if [ "$RICH_TERMINAL" != true ]; then
				ui_marker="$ui_i"
			elif [ "$ui_i" -eq "$ui_active" ]; then
				ui_marker='›'; ui_color="$COLOR_CYAN$BOLD"
			elif [ "$ui_multiple" = yes ] && [ "$ui_choice" = yes ]; then
				ui_color="$COLOR_GREEN"
			fi
			if [ "$ui_multiple" = yes ]; then
				ui_check=" "
				[ "$ui_choice" = yes ] && ui_check="✓"
				printf '  %s%s  [%s] %s%s\n' "$ui_color" "$ui_marker" "$ui_check" "$ui_label" "$NORMAL"
			else
				printf '  %s%s  %s%s\n' "$ui_color" "$ui_marker" "$ui_label" "$NORMAL"
			fi
			ui_i=$((ui_i + 1))
		done
		ui_hint=$(menu_at "$MENU_HINTS" "$ui_active")
		printf '\n  %s%s%s\n\n' "$DIM" "$ui_hint" "$NORMAL"
		ui_divider
		if [ "$ui_multiple" = yes ]; then
			printf '  %s↑/↓ move · Space toggle · Enter continue · Esc cancel%s\n' "$DIM" "$NORMAL"
		else
			printf '  %s↑/↓ choose · Enter continue · Esc cancel%s\n' "$DIM" "$NORMAL"
		fi
		if read_menu_key || [ -n "$MENU_KEY" ]; then
			case "$MENU_KEY" in
				"${ESC}[A"|"${ESC}OA"|k) ui_active=$((ui_active - 1)); [ "$ui_active" -lt 1 ] && ui_active="$ui_count" ;;
				"${ESC}[B"|"${ESC}OB"|j) ui_active=$((ui_active + 1)); [ "$ui_active" -gt "$ui_count" ] && ui_active=1 ;;
				" ")
					if [ "$ui_multiple" = yes ]; then
						ui_choice=$(menu_at "$MENU_CHOICES" "$ui_active")
						if [ "$ui_choice" = yes ]; then menu_set_choice "$ui_active" no; else menu_set_choice "$ui_active" yes; fi
					fi
					;;
				""|$CR)
					if [ "$ui_multiple" != yes ]; then menu_set_choice "$ui_active" yes; fi
					if [ "$ui_saved" = true ]; then printf '\0338\033[J\033[?25h'; fi
					MENU_RESULT="$MENU_CHOICES"
					return 0
					;;
				"$ESC"|q|Q) ui_cancel ;;
				[1-9]*) if [ "$ui_multiple" = yes ]; then
						if [ "$MENU_KEY" -le "$ui_count" ]; then ui_active="$MENU_KEY"; fi
					else
						ui_active="$MENU_KEY"
						menu_set_choice "$ui_active" yes
						if [ "$ui_saved" = true ]; then printf '\0338\033[J\033[?25h'; fi
						MENU_RESULT="$MENU_CHOICES"
						return 0
					fi ;;
			esac
		else
			ui_cancel
		fi
	done
}

ui_cancel() {
	if [ "$RICH_TERMINAL" = true ]; then printf '\0338\033[J\033[?25h'; fi
	printf '\n  Installation cancelled.\n\n'
	exit 0
}

prompt_yes_no() {
	[ -n "$PROMPT_DEVICE" ] || return 0
	printf '%s [Y/n] ' "$1" > "$PROMPT_DEVICE"
	IFS= read -r ui_answer < "$PROMPT_DEVICE" || return 0
	case "$ui_answer" in
		n|N|no|NO|No) return 1 ;;
		*) return 0 ;;
	esac
}

# Overall percent of the downloads in the task output. A task can run several curl --progress-bar
# downloads in a row (TASK_DOWNLOADS of them); each one counts from 0 to 100, so a drop in the
# percentage means the next download started. Capped at 99 until the task itself finishes.
download_percent() {
	[ -f "$TASK_OUTPUT_FILE" ] || return 1
	ui_percent=$(tr '\r' '\n' < "$TASK_OUTPUT_FILE" 2>/dev/null | sed -n 's/.*[^0-9]\([0-9][0-9]*\)\.[0-9]*%.*/\1/p; s/^\([0-9][0-9]*\)\.[0-9]*%.*/\1/p' | awk -v total="${TASK_DOWNLOADS:-1}" '
		{ if (seen && $1 < last) done++; last = $1; seen = 1 }
		END { if (!seen) exit 1; p = int((done * 100 + last) / total); if (p > 99) p = 99; print p }')
	[ -n "$ui_percent" ] || return 1
	printf '%s' "$ui_percent"
}

progress_bar() {
	ui_percent="$1"; ui_marker="$2"; ui_label="$3"
	ui_filled=$((ui_percent * 18 / 100))
	ui_ribbon=""
	ui_i=0
	while [ "$ui_i" -lt 18 ]; do
		if [ "$ui_i" -lt "$ui_filled" ]; then
			ui_cell='▓'
			case $((ui_i / 6)) in
				0) ui_color="$COLOR_LAYER_ONE" ;;
				1) ui_color="$COLOR_LAYER_TWO" ;;
				*) ui_color="$COLOR_CYAN" ;;
			esac
			[ "$ui_marker" != '✓' ] || ui_color="$COLOR_GREEN"
		elif [ "$ui_i" -eq "$ui_filled" ] && [ "$ui_percent" -gt 0 ]; then
			ui_cell='▒'; ui_color="$COLOR_CYAN$BOLD"
		else
			ui_cell='░'; ui_color="$DIM"
		fi
		ui_ribbon="$ui_ribbon$ui_color$ui_cell"
		ui_i=$((ui_i + 1))
	done
	ui_marker_color="$COLOR_CYAN"
	[ "$ui_marker" != '✓' ] || ui_marker_color="$COLOR_GREEN"
	printf '\r  %s%s%s  %-34s [%s%s] %s%3s%%%s\033[K' "$ui_marker_color" "$ui_marker" "$NORMAL" "$ui_label" "$ui_ribbon" "$NORMAL" "$ui_marker_color" "$ui_percent" "$NORMAL"
}

run_task() {
	ui_label="$1"; shift
	ui_result=0
	[ -z "$LOG_FILE" ] || printf '\n--- %s ---\n' "$ui_label" >> "$LOG_FILE"
	: > "$TASK_OUTPUT_FILE"
	if [ "$VERBOSE" = true ] || [ "$TASK_OUTPUT" = live ]; then
		printf '  %s→%s  %s\n' "$COLOR_CYAN" "$NORMAL" "$ui_label"
		rm -f "$TASK_STATUS_FILE"
		( "$@" 2>&1; printf '%s\n' "$?" > "$TASK_STATUS_FILE" ) | tee -a "$LOG_FILE" "$TASK_OUTPUT_FILE"
		ui_result=$(cat "$TASK_STATUS_FILE" 2>/dev/null || printf 1)
	else
		"$@" > "$TASK_OUTPUT_FILE" 2>&1 &
		ACTIVE_PID=$!
		if [ "$RICH_TERMINAL" != true ]; then
			printf '  …  %s\n' "$ui_label"
		fi
		ui_frame=0
		ui_frames='
⠋
⠙
⠹
⠸
⠼
⠴
⠦
⠧
⠇
⠏'
		while kill -0 "$ACTIVE_PID" 2>/dev/null; do
			if [ "$RICH_TERMINAL" = true ]; then
				if [ "$TASK_PROGRESS" = yes ] && ui_percent=$(download_percent); then
					progress_bar "$ui_percent" "$(menu_at "$ui_frames" $((ui_frame % 10 + 1)))" "$ui_label"
				else
					progress_bar 0 "$(menu_at "$ui_frames" $((ui_frame % 10 + 1)))" "$ui_label"
				fi
			fi
			ui_frame=$((ui_frame + 1))
			sleep 0.1
		done
		if wait "$ACTIVE_PID"; then ui_result=0; else ui_result=$?; fi
		ACTIVE_PID=""
		[ "$RICH_TERMINAL" != true ] || printf '\r\033[K'
		cat "$TASK_OUTPUT_FILE" >> "$LOG_FILE"
	fi
	if [ "$ui_result" -ne 0 ]; then
		cat "$TASK_OUTPUT_FILE" >&2
		printf '  %s×%s  Failed: %s\n' "$COLOR_RED" "$NORMAL" "$ui_label" >&2
		return "$ui_result"
	fi
	if [ "$RICH_TERMINAL" = true ] && [ "$VERBOSE" != true ]; then
		progress_bar 100 '✓' "$ui_label"
		printf '\n'
	else
		ui_info "$ui_label"
	fi
}

ui_cleanup() {
	ui_status=$?
	[ "$RICH_TERMINAL" != true ] || printf '\033[?25h'
	if [ -n "$ACTIVE_PID" ]; then
		kill "$ACTIVE_PID" 2>/dev/null || true
		wait "$ACTIVE_PID" 2>/dev/null || true
	fi
	if [ "$ui_status" -ne 0 ] && [ -n "$LOG_FILE" ]; then
		printf '  Detailed output: %s\n' "$LOG_FILE" >&2
	elif [ "$ui_status" -eq 0 ] && [ -n "$LOG_FILE" ]; then
		rm -f "$LOG_FILE"
	fi
	exit "$ui_status"
}

###########################################################################
# Get current BoxLang install home
###########################################################################
get_boxlang_install_home(){
	# Check common installation locations
	for location in "/usr/local/boxlang" "$HOME/.local/boxlang" "${BOXLANG_INSTALL_HOME:-}"; do
		if [ -n "$location" ] && [ -d "$location" ]; then
			echo "$location"
			return 0
		fi
	done

	# If not found, return empty
	echo ""
	return 0
}

# Check if helpers exist in BoxLang installation directory
boxlang_home=$(get_boxlang_install_home)
if [ -n "$boxlang_home" ] && [ -f "$boxlang_home/scripts/helpers/helpers.sh" ]; then
	. "$boxlang_home/scripts/helpers/helpers.sh"
elif [ -f "$SCRIPT_DIR/helpers/helpers.sh" ]; then
	# Source helpers from relative path (development/local setup)
	. "$SCRIPT_DIR/helpers/helpers.sh"
else
	# Download helpers.sh if it doesn't exist locally
	printf "${BLUE}⬇️ Downloading helper functions...${NORMAL}\n"
	helpers_url="https://downloads.ortussolutions.com/ortussolutions/boxlang-quick-installer/helpers/helpers.sh"
	# A private directory: a fixed /tmp/helpers.sh breaks the next user when a different user left one behind
	helpers_dir="$(mktemp -d "${TEMP_DIR}/boxlang-helpers.XXXXXX")" || { printf '%s\n' "Could not create a temporary directory in ${TEMP_DIR}" >&2; exit 1; }
	helpers_file="${helpers_dir}/helpers.sh"

	if curl -fsSL --retry 3 --retry-delay 2 "$helpers_url" -o "$helpers_file"; then
		chmod +x "$helpers_file"
		. "$helpers_file"
		rm -rf "$helpers_dir"
		print_success "Helper functions downloaded successfully"
	else
		printf "${RED}🔴 Error: Failed to download helper functions from [$helpers_url] to [${TEMP_DIR}]${NORMAL}\n"
		exit 1
	fi
fi


###########################################################################
# Get current installed BoxLang version
###########################################################################
CURRENT_INSTALL_PATH=""
CURRENT_INSTALL_VERSION=""

# Every place an existing BoxLang can live, one per line. The install target comes first, then
# whatever is on the PATH (this is how a BVM install at ~/.bvm/current/bin is found), then the
# standard system and user locations, then BOXLANG_INSTALL_HOME.
existing_boxlang_candidates() {
	local bin_dir="${1:-}" install_home="${2:-}" on_path=""
	[ -z "$bin_dir" ] || printf '%s\n' "$bin_dir/boxlang"
	[ -z "$install_home" ] || printf '%s\n' "$install_home/bin/boxlang"
	on_path=$(command -v boxlang 2>/dev/null || printf '')
	case "$on_path" in
		/*) printf '%s\n' "$on_path" ;;
	esac
	printf '%s\n' \
		"/usr/local/bin/boxlang" \
		"$HOME/.local/bin/boxlang" \
		"/usr/local/boxlang/bin/boxlang" \
		"$HOME/.local/boxlang/bin/boxlang"
	[ -z "${BOXLANG_INSTALL_HOME:-}" ] || printf '%s\n' "$BOXLANG_INSTALL_HOME/bin/boxlang"
	return 0
}

get_installed_version_at() {
	local install_home="$1"
	local bin_dir="$2"
	local candidate candidates version_output version="" previous_ifs="$IFS"
	CURRENT_INSTALL_PATH=""
	CURRENT_INSTALL_VERSION=""
	candidates=$(existing_boxlang_candidates "$bin_dir" "$install_home")
	# Split on newlines only so a home directory containing spaces stays one candidate
	IFS='
'
	for candidate in $candidates; do
		[ -n "$candidate" ] || continue
		[ -x "$candidate" ] || continue
		version_output=$("$candidate" --version 2>/dev/null || printf '')
		[ -n "$version_output" ] || continue
		version=$(extract_semantic_version "$version_output" | xargs 2>/dev/null || printf '')
		if [ -n "$version" ]; then
			IFS="$previous_ifs"
			CURRENT_INSTALL_PATH="$candidate"
			CURRENT_INSTALL_VERSION="$version"
			printf '%s' "$version"
			return 0
		fi
	done
	IFS="$previous_ifs"
	return 1
}

get_current_version() {
	local current_version=""

	# Try to find BoxLang in common locations
	local boxlang_candidates="boxlang /usr/local/bin/boxlang $HOME/.local/bin/boxlang /usr/local/boxlang/bin/boxlang $HOME/.local/boxlang/bin/boxlang"
	if [ -n "${BOXLANG_INSTALL_HOME:-}" ]; then
		boxlang_candidates="$boxlang_candidates $BOXLANG_INSTALL_HOME/bin/boxlang"
	fi

	for candidate in $boxlang_candidates; do
		if command_exists "$candidate" || [ -x "$candidate" ]; then
			local version_output=$("$candidate" --version 2>/dev/null || echo "")
			if [ -n "$version_output" ]; then
				current_version=$(extract_semantic_version "$version_output" | xargs )
				if [ -n "$current_version" ]; then
					echo "$current_version"
					return 0
				fi
			fi
		fi
	done

	return 1
}

###########################################################################
# Get latest available BoxLang version from remote
###########################################################################
get_latest_version() {
	local version_url="https://downloads.ortussolutions.com/ortussolutions/boxlang/version-latest.properties"
	local version_info

	# Download version info
	version_info=$(curl -s "$version_url" 2>/dev/null || echo "")
	if [ -z "$version_info" ]; then
		return 1
	fi

	# Extract version from properties file (format: version=1.2.3+buildId)
	local latest_version=$(echo "$version_info" | grep "^version=" | cut -d'=' -f2 | head -n1)
	if [ -n "$latest_version" ]; then
		extract_semantic_version "$latest_version"
		return 0
	fi

	return 1
}

###########################################################################
# Check for updates and optionally prompt for installation
###########################################################################
check_for_updates() {
	print_info "🔍 Checking for BoxLang updates..."

	# Get current version
	local current_version
	current_version=$(get_current_version)
	if [ $? -ne 0 ] || [ -z "$current_version" ]; then
		print_warning "⚠️  BoxLang is not currently installed"
		current_version="0.0.0"
	fi

	# Get latest version
	local latest_version
	latest_version=$(get_latest_version)
	if [ $? -ne 0 ] || [ -z "$latest_version" ]; then
		print_error "Failed to fetch latest version information"
		print_warning "Please check your internet connection and try again"
		return 1
	fi

	printf "${GREEN}Current version: ${current_version}${NORMAL}\n"
	printf "${GREEN}Latest version:  ${latest_version}${NORMAL}\n"
	printf "\n"

	# Compare versions
	compare_versions "$current_version" "$latest_version"
	local comparison_result=$?

	case $comparison_result in
		0)
			print_success "You have the latest version of BoxLang"
			return 0
			;;
		1)
			print_info "🔄 You have a newer version than the latest release"
			print_warning "This might be a development or snapshot build"
			return 0
			;;
		2)
			print_warning "🆙 A newer version of BoxLang is available!"
			if [ "$NON_INTERACTIVE" = true ]; then
				response=""
			else
				print_info "Would you like to update to version ${latest_version}? [Y/n]"
				read -r response < /dev/tty
			fi
			case "$response" in
				[nN][oO]|[nN])
					print_warning "Update cancelled"
					return 0
					;;
				*)
					print_info "Starting update to BoxLang ${latest_version}..."
					# Call main installation function with latest version
					exec "$0" "latest"
					;;
			esac
			;;
	esac
}

###########################################################################
# PATH Check and Auto-Update Function
###########################################################################
check_or_set_path() {
	# Incoming args
	local bin_dir="$1"
	local install_home="$2"
	local boxlang_home_bin="${3:-}"
	local current_shell="${SHELL##*/}"
	local is_wsl=false
	if [ -f /proc/version ] && grep -qi microsoft /proc/version; then
		is_wsl=true
	fi
	# Detect the appropriate shell profile file using helper function
	local profile_file=$(get_shell_profile_file)

	# Build PATH string with both bin directories
	local path_value="$bin_dir"
	if [ -n "$boxlang_home_bin" ]; then
		path_value="$bin_dir:$boxlang_home_bin"
	fi

	# Check if the PATH export already exists in the profile
	local path_export="export PATH=\"$path_value:\$PATH\""
	local path_exists=false
	local install_home_exists=false
	local boxlang_home_bin_exists=false

	if [ -f "$profile_file" ]; then
		if grep -Fq "$bin_dir" "$profile_file" 2>/dev/null; then
			path_exists=true
		fi
	fi

	# Check if boxlang home bin is in PATH
	if [ -n "$boxlang_home_bin" ] && [ -f "$profile_file" ]; then
		if grep -Fq "$boxlang_home_bin" "$profile_file" 2>/dev/null; then
			boxlang_home_bin_exists=true
		fi
	fi

	# Check if BOXLANG_INSTALL_HOME is already set in the profile
	if [ -f "$profile_file" ] && grep -Fq "BOXLANG_INSTALL_HOME" "$profile_file"; then
		install_home_exists=true
	fi

	# If all entries exist, we're done
	if [ "$path_exists" = true ] && [ "$install_home_exists" = true ]; then
		if [ -z "$boxlang_home_bin" ] || [ "$boxlang_home_bin_exists" = true ]; then
			print_success "PATH entry and BOXLANG_INSTALL_HOME already exist in $profile_file"
			return 0
		fi
	fi

	# If PATH exists but BOXLANG_INSTALL_HOME doesn't, add only the install home
	if [ "$path_exists" = true ] && [ "$install_home_exists" = false ]; then
		print_info "➕ Adding BOXLANG_INSTALL_HOME to $profile_file (upgrade from older installation)..."
		{
			echo ""
			echo "# BoxLang installation environment setup - added on $(date)"
			if [ "$current_shell" = "fish" ]; then
				echo "set -gx BOXLANG_INSTALL_HOME \"$install_home\""
			else
				echo "export BOXLANG_INSTALL_HOME=\"$install_home\""
			fi
		} >> "$profile_file"
		print_success "Successfully added BOXLANG_INSTALL_HOME to [$profile_file]"
		export BOXLANG_INSTALL_HOME="$install_home"
		return 0
	fi

	# Add PATH to the profile file
	if [ -n "$boxlang_home_bin" ]; then
		print_info "➕ Adding [$bin_dir] and [$boxlang_home_bin] to PATH in [$profile_file]..."
	else
		print_info "➕ Adding [$bin_dir] to PATH in [$profile_file]..."
	fi
	print_info "➕ Adding BOXLANG_INSTALL_HOME [$install_home] in [$profile_file]..."

	{
		echo ""
		echo "# Added by BoxLang installer on $(date)"
		if [ "$current_shell" = "fish" ]; then
			if [ -n "$boxlang_home_bin" ]; then
				echo "set -gx PATH $bin_dir $boxlang_home_bin \$PATH"
			else
				echo "set -gx PATH $bin_dir \$PATH"
			fi
		else
			echo "$path_export"
		fi
		echo ""
		echo "# BoxLang installation environment setup"
		if [ "$current_shell" = "fish" ]; then
			echo "set -gx BOXLANG_INSTALL_HOME \"$install_home\""
		else
			echo "export BOXLANG_INSTALL_HOME=\"$install_home\""
		fi
	} >> "$profile_file"

	if [ -n "$boxlang_home_bin" ]; then
		print_success "Successfully added [$bin_dir] and [$boxlang_home_bin] to PATH in [$profile_file]"
	else
		print_success "Successfully added [$bin_dir] to PATH in [$profile_file]"
	fi
	printf "${RED}─────────────────────────────────────────────────────────────────────────────${NORMAL}\n"

	# Special handling for WSL
	if [ "$is_wsl" = true ]; then
		print_warning "IMPORTANT: You may need to restart your terminal or run:"
		if [ "$current_shell" = "fish" ]; then
			printf "${CYAN}source $profile_file${NORMAL}\n"
		else
			printf "${CYAN}source $profile_file${NORMAL}\n"
		fi
	else
		print_warning "IMPORTANT: Restart your terminal or run the following to use the new PATH:"
		if [ "$current_shell" = "fish" ]; then
			printf "${CYAN}source $profile_file${NORMAL}\n"
		else
			printf "${CYAN}source $profile_file${NORMAL}\n"
		fi
	fi

	printf "${RED}─────────────────────────────────────────────────────────────────────────────${NORMAL}\n"

	# Update current session PATH
	if [ -n "$boxlang_home_bin" ]; then
		export PATH="$bin_dir:$boxlang_home_bin:$PATH"
	else
		export PATH="$bin_dir:$PATH"
	fi
	export BOXLANG_INSTALL_HOME="$install_home"
}

###########################################################################
# Install shell completions (bash, zsh, fish) into BoxLang home
###########################################################################
install_completions() {
	local scripts_dir="$1"
	local completions_src="${scripts_dir}/completions"
	local completions_dest="${BOXLANG_HOME:-$HOME/.boxlang}/completions"
	local marker="BoxLang shell completions"

	if [ ! -d "$completions_src" ]; then
		print_warning "Completions were not found in [$scripts_dir], skipping"
		return 0
	fi

	print_info "⌨️  Installing shell completions to [$completions_dest]..."
	mkdir -p "$completions_dest"
	local item
	for item in bash zsh fish load.sh load.fish; do
		[ -e "${completions_src}/${item}" ] && cp -R "${completions_src}/${item}" "$completions_dest/"
	done

	local profile_file=$(get_shell_profile_file)
	if [ -z "$profile_file" ] || grep -Fq "$marker" "$profile_file" 2>/dev/null; then
		return 0
	fi
	{
		echo ""
		echo "# $marker"
		if [ "${SHELL##*/}" = "fish" ]; then
			echo "set -q BOXLANG_HOME; or set -gx BOXLANG_HOME \$HOME/.boxlang"
			echo "test -s \$BOXLANG_HOME/completions/load.fish; and source \$BOXLANG_HOME/completions/load.fish"
		else
			echo "[ -s \"\${BOXLANG_HOME:-\$HOME/.boxlang}/completions/load.sh\" ] && . \"\${BOXLANG_HOME:-\$HOME/.boxlang}/completions/load.sh\""
		fi
	} >> "$profile_file"
	print_success "Added shell completions to [$profile_file]"
}

###########################################################################
# CommandBox Installation Check and Install Function
###########################################################################
install_commandbox_module() {
	[ "$INSTALL_COMMANDBOX" = true ] || return 0
	local scripts_dir="$1"
	if [ -z "$scripts_dir" ] || [ ! -x "$scripts_dir/bx-module.sh" ]; then
		ui_note "bx-module was not found; skipping CommandBox module install."
		return 0
	fi
	if "$scripts_dir/bx-module.sh" bx-cli; then
		return 0
	fi
	ui_note "CommandBox module install failed. Retry with: bx-module bx-cli"
	return 0
}


###########################################################################
# Installation Verification Function
###########################################################################
verify_installation() {
	local bin_dir="$1"
	local system_bin="$2"
	print_info "🔍 Verifying installation..."

	# Make sure BoxLang binary can emit version information
	if [ ! -x "${bin_dir}/boxlang" ]; then
		print_error "BoxLang installation verification failed"
		return 1
	fi
	local verify_binary=true
	if [ "$JAVA_INSTALL_MODE" = "skip" ]; then
		case "$BOXLANG_PATH" in
			*.jar) verify_binary=false ;;
		esac
	fi
	if [ "$verify_binary" = true ]; then
		if ! "${bin_dir}/boxlang" --version >/dev/null 2>&1; then
			print_error "BoxLang installation verification failed"
			return 1
		fi
	fi

	# Check system symbolic links
	if [ ! -L "${system_bin}/boxlang" ]; then
		print_warning "System symbolic link 'boxlang' was not created properly"
	fi

	if [ ! -L "${system_bin}/bx" ]; then
		print_warning "System symbolic link 'bx' was not created properly"
	fi

	if [ ! -L "${system_bin}/boxlang-miniserver" ]; then
		print_warning "System symbolic link 'boxlang-miniserver' was not created properly"
	fi

	if [ ! -L "${system_bin}/bx-miniserver" ]; then
		print_warning "System symbolic link 'bx-miniserver' was not created properly"
	fi

	# Check helper scripts
	if [ ! -L "${system_bin}/bx-module" ]; then
		print_warning "System symbolic link 'bx-module' was not created properly"
	fi
	if [ ! -L "${system_bin}/install-bx-module" ]; then
		print_warning "System symbolic link 'install-bx-module' was not created properly"
	fi
	if [ ! -L "${system_bin}/install-boxlang" ]; then
		print_warning "System symbolic link 'install-boxlang' was not created properly"
	fi

	# Check CommandBox installation (optional)
	if [ -x "${bin_dir}/box" ]; then
		if [ ! -L "${system_bin}/box" ]; then
			print_warning "CommandBox symbolic link was not created properly"
		else
			print_success "👊 CommandBox is installed and linked"
		fi
	fi

	print_success "👊 Installation verified successfully"
	return 0
}

###########################################################################
# Uninstall BoxLang
###########################################################################
uninstall_boxlang() {
	show_banner
	show_system

	TEMP_DIR=$(mktemp -d "${TMPDIR:-/tmp}/boxlang-uninstall.XXXXXX")
	LOG_FILE=$(mktemp "${TMPDIR:-/tmp}/boxlang-uninstall-log.XXXXXX")
	TASK_OUTPUT_FILE="$TEMP_DIR/task-output"
	TASK_STATUS_FILE="$TEMP_DIR/task-status"
	trap ui_cleanup EXIT
	trap 'exit 130' INT
	trap 'exit 143' TERM

	ui_section "Uninstalling BoxLang"
	run_task "Removed BoxLang installation" uninstall_boxlang_internal || return 1
	ui_section "BoxLang removed"
	ui_info "BoxLang Home directory (~/.boxlang) was preserved"
	ui_info "To remove it completely, run: rm -rf ~/.boxlang"
}

uninstall_boxlang_internal() {

	# Remove symbolic links from system bin directories
	rm -f /usr/local/bin/boxlang
	rm -f /usr/local/bin/bx
	rm -f /usr/local/bin/boxlang-miniserver
	rm -f /usr/local/bin/bx-miniserver
	rm -f /usr/local/bin/bx-module
	rm -f /usr/local/bin/install-bx-module
	rm -f /usr/local/bin/install-boxlang
	rm -f /usr/local/bin/install-bvm

	# Remove BoxLang installation directory
	rm -rf /usr/local/boxlang

	# Remove legacy JAR files if they exist
	rm -f /usr/local/lib/boxlang-*.jar

	# Also check user-local installation
	if [ -d "$HOME/.local/bin" ]; then
		rm -f "$HOME/.local/bin/boxlang"
		rm -f "$HOME/.local/bin/bx"
		rm -f "$HOME/.local/bin/boxlang-miniserver"
		rm -f "$HOME/.local/bin/bx-miniserver"
		rm -f "$HOME/.local/bin/bx-module"
		rm -f "$HOME/.local/bin/install-bx-module"
		rm -f "$HOME/.local/bin/install-boxlang"
		rm -f "$HOME/.local/bin/install-boxlang"
	fi

	# Remove user-local BoxLang installation directory
	if [ -d "$HOME/.local/boxlang" ]; then
		rm -rf "$HOME/.local/boxlang"
	fi

	# Remove legacy user lib files if they exist
	if [ -d "$HOME/.local/lib" ]; then
		rm -f "$HOME/.local/lib/boxlang-*.jar"
	fi

}

###########################################################################
# Help Function
###########################################################################
show_help() {
	printf "${GREEN}📦 BoxLang® Quick Installer v${INSTALLER_VERSION}${NORMAL}\n\n"
	printf "${YELLOW}This script installs the BoxLang® runtime, MiniServer and tools on your system.${NORMAL}\n\n"
	printf "${BOLD}USAGE:${NORMAL}\n"
	printf "  install-boxlang [version] [options]\n"
	printf "  install-boxlang --help\n\n"
	printf "${BOLD}ARGUMENTS:${NORMAL}\n"
	printf "  [version]         (Optional) Specify which version to install\n"
	printf "                    - ${BOLD}'latest' (default)${NORMAL}: Install the latest stable release\n"
	printf "                    - ${BOLD}'snapshot'${NORMAL}: Install the latest development snapshot\n"
	printf "                    - ${BOLD}'1.2.0'${NORMAL}: Install a specific version number\n\n"
	printf "${BOLD}OPTIONS:${NORMAL}\n"
	printf "  --help, -h        	Show this help message\n"
	printf "  --uninstall       	Remove BoxLang from the system\n"
	printf "  --check-update    	Check if a newer version is available\n"
	printf "  --system          	Force system-wide installation (requires sudo)\n"
	printf "  --force           	Force reinstallation even if already installed\n"
	printf "  --with-commandbox 	Install the CommandBox module (default)\n"
	printf "  --without-commandbox 	Skip the CommandBox module\n"
	printf "  --non-interactive 	Never prompt for input; upgrade existing installs automatically\n"
	printf "  --verbose        	Show detailed task output\n"
	printf "  --keep-existing  	Exit cleanly when BoxLang is already installed\n"
	printf "  --with-jre        	Automatically install Java 21 JRE if not found\n"
	printf "  --without-jre     	Skip Java installation (manual installation required)\n"
	printf "  --yes, -y         	Use defaults for all prompts (installs CommandBox and Java)\n"
	printf "  --boxlang-path <path>	Use local BoxLang zip instead of downloading\n"
	printf "  --miniserver-path <path>	Use local MiniServer zip instead of downloading\n"
	printf "  --installer-scripts-path <path>	Use local scripts zip or folder instead of downloading\n\n"
	printf "${BOLD}EXAMPLES:${NORMAL}\n"
	printf "  install-boxlang\n"
	printf "  install-boxlang latest\n"
	printf "  install-boxlang snapshot\n"
	printf "  install-boxlang 1.2.0\n"
	printf "  install-boxlang --force\n"
	printf "  install-boxlang --with-commandbox\n"
	printf "  install-boxlang --without-commandbox\n"
	printf "  install-boxlang --with-jre\n"
	printf "  install-boxlang --without-jre\n"
	printf "  install-boxlang --with-commandbox --with-jre\n"
	printf "  install-boxlang --yes\n"
	printf "  install-boxlang --uninstall\n"
	printf "  install-boxlang --check-update\n"
	printf "  sudo install-boxlang --system\n"
	printf "  install-boxlang --boxlang-path ./boxlang.zip --miniserver-path ./miniserver.zip --installer-scripts-path ./scripts/\n\n"
	printf "${BOLD}NON-INTERACTIVE USAGE:${NORMAL}\n"
	printf "  🌐 Install with CommandBox: ${GREEN}curl -fsSL https://boxlang.io/install.sh | bash -s -- --with-commandbox${NORMAL}\n"
	printf "  🌐 Install without CommandBox: ${GREEN}curl -fsSL https://boxlang.io/install.sh | bash -s -- --without-commandbox${NORMAL}\n"
	printf "  🌐 Install with Java auto-install: ${GREEN}curl -fsSL https://boxlang.io/install.sh | bash -s -- --with-jre${NORMAL}\n"
	printf "  🌐 Full auto-install (Java + CommandBox): ${GREEN}curl -fsSL https://boxlang.io/install.sh | bash -s -- --yes${NORMAL}\n"
	printf "  🌐 Install with defaults: ${GREEN}curl -fsSL https://boxlang.io/install.sh | bash -s -- --yes${NORMAL}\n\n"
	# ... rest of help text remains the same
}

###########################################################################
# Remove Previous Installation Function
###########################################################################
remove_previous_installation() {
	# Remove previous BoxLang installation if it exists
	if [ -d "${SYSTEM_HOME}" ]; then
		print_warning "🗑️ Removing previous BoxLang installation [${SYSTEM_HOME}]..."
		rm -rf "${SYSTEM_HOME}"

		# Remove old symbolic links from the system bin, naming each one so the output shows exactly
		# what was deleted instead of leaving the user to guess.
		for removed_link in boxlang bx boxlang-miniserver bx-miniserver bx-module install-bx-module install-boxlang install-bx-site; do
			if [ -L "${SYSTEM_BIN}/${removed_link}" ] || [ -e "${SYSTEM_BIN}/${removed_link}" ]; then
				print_info "   🗑️ Removing [${SYSTEM_BIN}/${removed_link}]"
				rm -f "${SYSTEM_BIN}/${removed_link}"
			fi
		done
	fi
	# Remove $HOME/.boxlang/classes directory to make sure no old classes remain
	if [ -d "$HOME/.boxlang/classes" ]; then
		print_warning "🗑️ Removing old BoxLang classes from home directory..."
		rm -rf "$HOME/.boxlang/classes"
	fi
}

###########################################################################
# Handle the main installation
###########################################################################
install_boxlang() {
	FORCE_INSTALL=false
	TARGET_VERSION="latest"
	HAS_SYSTEM=false
	FORCE_REASON=""
	install_argument=""

	for arg in "$@"; do
		case "$arg" in
			--force) FORCE_INSTALL=true ;;
			--keep-existing) KEEP_EXISTING=true ;;
			--system) HAS_SYSTEM=true ;;
			--*) ;;
			*) if [ "$TARGET_VERSION" = latest ]; then TARGET_VERSION="$arg"; fi ;;
		esac
	done

	# Record why an existing installation cannot be kept. A forced run removes and re-downloads the
	# runtime, so an unexplained "reinstalling" message leaves no clue what to change.
	if [ "$TARGET_VERSION" = snapshot ]; then
		FORCE_INSTALL=true
		FORCE_REASON="the target version 'snapshot' cannot be compared to the installed version, so it always reinstalls"
	elif [ "$FORCE_INSTALL" = true ]; then
		FORCE_REASON="'--force' was passed on the command line"
	fi
	if [ "$(id -u)" -eq 0 ] || [ "$HAS_SYSTEM" = true ]; then
		INSTALL_HOME="${BOXLANG_INSTALL_HOME:-/usr/local/boxlang}"
		INSTALL_BIN="/usr/local/bin"
	else
		INSTALL_HOME="$HOME/.local/boxlang"
		INSTALL_BIN="$HOME/.local/bin"
	fi

	show_banner
	show_system

	if [ "$INTERACTIVE" = true ]; then
		choose_installation
		case "$CUSTOM_VERSION" in
			""|latest) ;;
			*) TARGET_VERSION="$CUSTOM_VERSION" ;;
		esac
	fi

	show_installation_plan

	TEMP_DIR=$(mktemp -d "${TMPDIR:-/tmp}/boxlang-install.XXXXXX")
	LOG_FILE=$(mktemp "${TMPDIR:-/tmp}/boxlang-install-log.XXXXXX")
	TASK_OUTPUT_FILE="$TEMP_DIR/task-output"
	TASK_STATUS_FILE="$TEMP_DIR/task-status"
	trap ui_cleanup EXIT
	trap 'exit 130' INT
	trap 'exit 143' TERM

	ui_preflight_deps=""
	if [ -z "$BOXLANG_PATH" ] || [ -z "$MINISERVER_PATH" ] || [ -z "$INSTALLER_SCRIPTS_PATH" ]; then
		ui_preflight_deps="curl"
	elif [ "$INSTALL_COMMANDBOX" != false ] || [ "$JAVA_INSTALL_MODE" != skip ]; then
		ui_preflight_deps="curl"
	fi
	ui_need_unzip=false
	case "$BOXLANG_PATH" in ""|*.zip) ui_need_unzip=true ;; esac
	case "$MINISERVER_PATH" in ""|*.zip) ui_need_unzip=true ;; esac
	if [ -z "$INSTALLER_SCRIPTS_PATH" ] || { [ -n "$INSTALLER_SCRIPTS_PATH" ] && [ ! -d "$INSTALLER_SCRIPTS_PATH" ]; }; then ui_need_unzip=true; fi
	if [ "$INSTALL_COMMANDBOX" != false ]; then ui_need_unzip=true; fi
	if [ "$ui_need_unzip" = true ]; then ui_preflight_deps="$ui_preflight_deps unzip"; fi

	if [ -n "$ui_preflight_deps" ]; then
		run_task "Verified installer prerequisites" \
			preflight_check skip -- $ui_preflight_deps || return 1
	else
		run_task "Verified installer prerequisites" true || return 1
	fi

	if [ "$JAVA_INSTALL_MODE" = skip ]; then
		ui_note "Java checks skipped. BoxLang will not run until Java 21+ is installed."
	else
		if ! run_task "Verified Java 21+" check_java_version; then
			if [ "$JAVA_INSTALL_MODE" = automatic ]; then
				# Show the output live only when sudo may ask for a password, so the prompt is not hidden
				ui_java_output=quiet
				[ "$VERBOSE" = true ] || ! java_needs_password || ui_java_output=live
				TASK_OUTPUT="$ui_java_output" TASK_PROGRESS=yes TASK_DOWNLOADS=1 run_task "Installed Java 21+" install_java || return 1
				use_installed_java || { ui_note "Java was installed but could not be found. Open a new terminal and rerun the installer."; return 1; }
			else
				ui_note "Java 21+ is required. Install it and rerun the installer."
				return 1
			fi
		fi
	fi

	# Called directly, not in a command substitution, so CURRENT_INSTALL_PATH survives for the message below
	if get_installed_version_at "$INSTALL_HOME" "$INSTALL_BIN" >/dev/null 2>&1; then
		CURRENT_VERSION="$CURRENT_INSTALL_VERSION"
	else
		CURRENT_VERSION=""
	fi
	if [ -n "$CURRENT_VERSION" ]; then
		handle_existing_installation "$CURRENT_VERSION"
		case "$INSTALL_DECISION" in
			keep) return 0 ;;
			uninstall) uninstall_boxlang; return 0 ;;
		esac
		if [ "$INSTALL_DECISION" = reinstall ] || [ "$FORCE_INSTALL" = true ]; then
			run_task "Removed previous BoxLang installation" remove_previous_installation || return 1
		fi
	fi

	ui_downloads=0
	[ -n "$BOXLANG_PATH" ] || ui_downloads=$((ui_downloads + 1))
	[ -n "$MINISERVER_PATH" ] || ui_downloads=$((ui_downloads + 1))
	[ -n "$INSTALLER_SCRIPTS_PATH" ] || ui_downloads=$((ui_downloads + 1))
	[ "$ui_downloads" -gt 0 ] || ui_downloads=1
	TASK_PROGRESS=yes TASK_DOWNLOADS="$ui_downloads" run_task "Installed BoxLang runtime and tools" install_boxlang_internal "$TARGET_VERSION" || return 1
	restore_user_ownership "${BOXLANG_HOME:-$HOME/.boxlang}" "$HOME/.local/java" "$(get_shell_profile_file 2>/dev/null)"
	show_install_summary "$TARGET_VERSION"
}

choose_installation() {
	select_menu "Choose your setup" \
'Install BoxLang (recommended)
Customize installation' \
'Install the latest BoxLang + MiniServer.
Choose the version, components, and installation behavior.' \
'no
no' no
	ui_custom=$(menu_at "$MENU_RESULT" 2)
	[ "$ui_custom" = yes ] || return 0

	select_menu "Choose a BoxLang version" \
'Latest stable
Snapshot
Exact version' \
'Install the latest stable BoxLang release.
Install the rolling development snapshot.
Type an exact version after the installer.' \
'no
no
no' no
	if [ "$(menu_at "$MENU_RESULT" 2)" = yes ]; then CUSTOM_VERSION=snapshot
	elif [ "$(menu_at "$MENU_RESULT" 3)" = yes ]; then
		printf 'Exact version: ' > "$PROMPT_DEVICE"
		IFS= read -r CUSTOM_VERSION < "$PROMPT_DEVICE"
	else CUSTOM_VERSION=latest; fi

	ui_verbose_default=no
	[ "$VERBOSE" = true ] && ui_verbose_default=yes
	select_menu "Make BoxLang yours" \
'Install MiniServer and shell integration
Install Java 21+ if missing
Install CommandBox
Show verbose task output' \
'Install MiniServer, completions, and PATH integration.
Download Java automatically when it is missing.
Install CommandBox as the BoxLang package manager.
Stream detailed command output during installation.' \
'yes
yes
yes
'"$ui_verbose_default" yes
	if [ "$(menu_at "$MENU_RESULT" 3)" = yes ]; then INSTALL_COMMANDBOX=true; else INSTALL_COMMANDBOX=false; fi
	if [ "$(menu_at "$MENU_RESULT" 2)" = yes ]; then JAVA_INSTALL_MODE=automatic; else JAVA_INSTALL_MODE=skip; fi
	if [ "$(menu_at "$MENU_RESULT" 4)" = yes ]; then VERBOSE=true; else VERBOSE=false; fi
}

handle_existing_installation() {
	INSTALL_DECISION=reinstall
	printf '\n  %s!  Existing BoxLang %s detected at [%s].%s\n\n' "$COLOR_ORANGE" "$1" "${CURRENT_INSTALL_PATH:-$INSTALL_HOME}" "$NORMAL"
	if [ "$KEEP_EXISTING" = true ]; then
		INSTALL_DECISION=keep
		return 0
	fi
	if [ "$FORCE_INSTALL" = true ]; then
		printf '  Reinstalling: %s.\n' "${FORCE_REASON:-a forced reinstall was requested}"
		printf '  Replacing [%s] and the BoxLang links in [%s].\n' "$INSTALL_HOME" "$INSTALL_BIN"
		return 0
	fi
	if [ "$NON_INTERACTIVE" = true ]; then
		printf '  Reinstalling: %s.\n' "the run is non-interactive, so an existing installation cannot be kept"
		printf '  Replacing [%s] and the BoxLang links in [%s].\n' "$INSTALL_HOME" "$INSTALL_BIN"
		return 0
	fi
	select_menu "Existing BoxLang installation" \
'Reinstall / upgrade
Keep current version and exit
Uninstall BoxLang
Choose a different install path' \
"BoxLang $1 found at $INSTALL_HOME. Reinstalling is the recommended choice.
Leave the current BoxLang installation unchanged.
Remove BoxLang and all installed versions.
Install somewhere else." \
'no
no
no
no' no
	if [ "$(menu_at "$MENU_RESULT" 2)" = yes ]; then INSTALL_DECISION=keep; return 0; fi
	if [ "$(menu_at "$MENU_RESULT" 3)" = yes ]; then INSTALL_DECISION=uninstall; return 0; fi
	if [ "$(menu_at "$MENU_RESULT" 4)" = yes ]; then
		printf 'Install path: ' > "$PROMPT_DEVICE"
		IFS= read -r BOXLANG_INSTALL_HOME < "$PROMPT_DEVICE"
		if [ "$(id -u)" -eq 0 ] || [ "$HAS_SYSTEM" = true ]; then
			INSTALL_HOME="${BOXLANG_INSTALL_HOME:-/usr/local/boxlang}"
			INSTALL_BIN="/usr/local/bin"
		else
			INSTALL_HOME="$HOME/.local/boxlang"
			INSTALL_BIN="$HOME/.local/bin"
		fi
	fi
	INSTALL_DECISION=reinstall
}

show_installation_plan() {
	ui_section "Installation plan"
	printf '  Install to %s\n\n' "$INSTALL_HOME"
	if [ "$FORCE_INSTALL" = true ]; then
		printf '  %s!%s  Forced install: %s.\n' "$COLOR_YELLOW" "$NORMAL" "${FORCE_REASON:-a forced reinstall was requested}"
		printf '     Any existing installation at [%s] will be removed first.\n\n' "$INSTALL_HOME"
	fi
	if [ -n "$BOXLANG_PATH" ] || [ -n "$MINISERVER_PATH" ]; then
		printf '  Installing BoxLang® from local artifacts to [%s]\n' "$INSTALL_HOME"
	fi
	printf '  %s+%s  BoxLang runtime: %s\n' "$COLOR_CYAN" "$NORMAL" "$TARGET_VERSION"
	printf '  %s+%s  MiniServer and shell integration\n' "$COLOR_CYAN" "$NORMAL"
	if [ "$JAVA_INSTALL_MODE" = skip ]; then
		printf '  %s+%s  Skip Java checks\n' "$COLOR_CYAN" "$NORMAL"
	else
		printf '  %s+%s  Java 21+ (install if missing)\n' "$COLOR_CYAN" "$NORMAL"
	fi
	if [ "$INSTALL_COMMANDBOX" = true ]; then
		printf '  %s+%s  CommandBox\n' "$COLOR_CYAN" "$NORMAL"
	else
		printf '  %s+%s  Skip CommandBox\n' "$COLOR_CYAN" "$NORMAL"
	fi
	if [ "$VERBOSE" = true ]; then printf '  %s+%s  Verbose task output\n' "$COLOR_CYAN" "$NORMAL"; fi
	if [ "$NON_INTERACTIVE" = true ]; then printf '\n  %sNon-interactive installation.%s\n' "$DIM" "$NORMAL"; fi
}

show_install_summary() {
	ui_section "Ready to explore"
	ui_info "BoxLang $1 installed at $INSTALL_HOME"
	ui_info "MiniServer installed"
	ui_info "Shell completions installed"
	ui_info "Module executable directory: [${BOXLANG_HOME:-$HOME/.boxlang}/bin]"
	printf '\n  %sTo use BoxLang in this terminal:%s\n' "$BOLD" "$NORMAL"
	case "${SHELL##*/}" in
		fish) printf '    source ~/.config/fish/config.fish\n' ;;
		zsh) printf '    source ~/.zshrc\n' ;;
		*) printf '    source ~/.bashrc\n' ;;
	esac
	printf '\n  %sQuick start:%s\n' "$BOLD" "$NORMAL"
	printf '    boxlang --version\n    boxlang-miniserver --help\n'
	printf '\n  %sLearn more: %s%s\n\n' "$DIM" "https://boxlang.io" "$NORMAL"
}

install_boxlang_internal() {
	# Check for --force flag in any position and remove it from args
	local FORCE_INSTALL=false
	local TARGET_VERSION="latest"
	local has_system=false
	for arg in "$@"; do
		if [ "$arg" = "--force" ]; then
			FORCE_INSTALL=true
		elif [ "$arg" = "--system" ]; then
			has_system=true
		elif [ "$TARGET_VERSION" = "latest" ]; then
			TARGET_VERSION="$arg"
		fi
	done

	# Check target version argument, this could be "latest", "snapshot", or a specific version like "1.2.0" or empty for latest
	# If the version is "snapshot", always force it
	if [ "$TARGET_VERSION" = "snapshot" ]; then
		FORCE_INSTALL=true
	fi

	###########################################################################
	# Setup Installation Directories
	###########################################################################
	# These are the system-wide installation directories
	local SYSTEM_HOME="${BOXLANG_INSTALL_HOME:-/usr/local/boxlang}"
	local SYSTEM_BIN="/usr/local/bin"

	###########################################################################
	# Support user-local installation if not running as root and not explicitly system install
	###########################################################################
	if [ "$(id -u)" -ne 0 ] && [ "$has_system" = false ]; then
		printf "${BLUE}─────────────────────────────────────────────────────────────────────────────${NORMAL}\n"
		print_warning "🥸 Installing to user directory (~/.local) since not running as root"
		print_info "💡 Use ${GREEN}'sudo install-boxlang.sh'${BLUE} for system-wide installation"
		printf "${BLUE}─────────────────────────────────────────────────────────────────────────────${NORMAL}\n"
		printf "\n"
		SYSTEM_HOME="$HOME/.local/boxlang"
		SYSTEM_BIN="$HOME/.local/bin"
	fi

	###########################################################################
	# Setup Global Variables
	###########################################################################
	local INSTALLER_URL="https://downloads.ortussolutions.com/ortussolutions/boxlang-quick-installer/boxlang-installer.zip"
	local SNAPSHOT_URL="https://downloads.ortussolutions.com/ortussolutions/boxlang/boxlang-snapshot.zip"
	local SNAPSHOT_URL_MINISERVER="https://downloads.ortussolutions.com/ortussolutions/boxlang-runtimes/boxlang-miniserver/boxlang-miniserver-snapshot.zip"
    local LATEST_URL="https://downloads.ortussolutions.com/ortussolutions/boxlang/boxlang-latest.zip"
	local LATEST_URL_MINISERVER="https://downloads.ortussolutions.com/ortussolutions/boxlang-runtimes/boxlang-miniserver/boxlang-miniserver-latest.zip"
	local VERSIONED_URL="https://downloads.ortussolutions.com/ortussolutions/boxlang/${TARGET_VERSION}/boxlang-${TARGET_VERSION}.zip"
	local VERSIONED_URL_MINISERVER="https://downloads.ortussolutions.com/ortussolutions/boxlang-runtimes/boxlang-miniserver/${TARGET_VERSION}/boxlang-miniserver-${TARGET_VERSION}.zip"

	###########################################################################
	# Determine which URL to use
	###########################################################################
	if [ "${TARGET_VERSION}" = "snapshot" ]; then
		local DOWNLOAD_URL=${SNAPSHOT_URL}
		local DOWNLOAD_URL_MINISERVER=${SNAPSHOT_URL_MINISERVER}
	elif [ "${TARGET_VERSION}" = "latest" ]; then
        local DOWNLOAD_URL=${LATEST_URL}
        local DOWNLOAD_URL_MINISERVER=${LATEST_URL_MINISERVER}
    else
		local DOWNLOAD_URL=${VERSIONED_URL}
		local DOWNLOAD_URL_MINISERVER=${VERSIONED_URL_MINISERVER}
	fi

	###########################################################################
	# BoxLang installation structure
	###########################################################################
	local DESTINATION_BIN="${SYSTEM_HOME}/bin"
	local DESTINATION_LIB="${SYSTEM_HOME}/lib"
	local DESTINATION_ASSETS="${SYSTEM_HOME}/assets"
	local DESTINATION_SCRIPTS="${SYSTEM_HOME}/scripts"
	mkdir -p "$DESTINATION_BIN" "$DESTINATION_LIB" "$DESTINATION_ASSETS" "$DESTINATION_SCRIPTS" "$SYSTEM_BIN" "${TEMP_DIR}"

	###########################################################################
	# Start the installation
	###########################################################################
	local installation_message="🎯 Installing BoxLang® ${GREEN}[${TARGET_VERSION}]${BLUE} to ${GREEN}[${SYSTEM_HOME}]"
	if [ -n "$BOXLANG_PATH" ] || [ -n "$MINISERVER_PATH" ]; then
		installation_message="🎯 Installing BoxLang® from local artifacts to ${GREEN}[${SYSTEM_HOME}]"
	fi
	print_info "$installation_message"

	###########################################################################
	# Get BoxLang (local path or download)
	###########################################################################
	if [ -n "$BOXLANG_PATH" ]; then
		case "$BOXLANG_PATH" in
		*.jar)
			print_info "📦 Using local BoxLang JAR: ${BOXLANG_PATH}"
			mkdir -p "${DESTINATION_LIB}"
			cp "$BOXLANG_PATH" "${DESTINATION_LIB}/"
			;;
		*)
			print_info "📦 Using local BoxLang zip: ${BOXLANG_PATH}"
			cp "$BOXLANG_PATH" "${TEMP_DIR}/boxlang.zip"
			;;
		esac
	else
		print_warning "⌛ Downloading BoxLang..."
		print_info "${DOWNLOAD_URL}"
		rm -f "${TEMP_DIR}"/boxlang.zip
		env curl -L --retry 3 --retry-delay 2 --progress-bar -o "${TEMP_DIR}"/boxlang.zip "${DOWNLOAD_URL}" || {
			print_error "Error: Download of BoxLang® binary failed"
			exit 1
		}
	fi

	###########################################################################
	# Get BoxLang MiniServer (local path or download)
	###########################################################################
	if [ -n "$MINISERVER_PATH" ]; then
		case "$MINISERVER_PATH" in
		*.jar)
			print_info "📦 Using local MiniServer JAR: ${MINISERVER_PATH}"
			mkdir -p "${DESTINATION_LIB}"
			cp "$MINISERVER_PATH" "${DESTINATION_LIB}/"
			;;
		*)
			print_info "📦 Using local MiniServer zip: ${MINISERVER_PATH}"
			cp "$MINISERVER_PATH" "${TEMP_DIR}/boxlang-miniserver.zip"
			;;
		esac
	else
		print_warning "⌛ Downloading BoxLang MiniServer..."
		print_info "${DOWNLOAD_URL_MINISERVER}"
		rm -f "${TEMP_DIR}"/boxlang-miniserver.zip
		env curl -L --retry 3 --retry-delay 2 --progress-bar -o "${TEMP_DIR}"/boxlang-miniserver.zip "${DOWNLOAD_URL_MINISERVER}" || {
			print_error "Error: Download of BoxLang® MiniServer binary failed"
			exit 1
		}
	fi

	###########################################################################
	# Get Installer Scripts (local path or download)
	###########################################################################
	if [ -n "$INSTALLER_SCRIPTS_PATH" ]; then
		print_info "📦 Using local installer scripts: ${INSTALLER_SCRIPTS_PATH}"
		if [ -d "$INSTALLER_SCRIPTS_PATH" ]; then
			# Already extracted directory - will copy directly later
			:
		else
			# Zip file - copy to temp for extraction
			cp "$INSTALLER_SCRIPTS_PATH" "${TEMP_DIR}/boxlang-installer.zip"
		fi
	else
		print_warning "⌛ Downloading installer scripts..."
		print_info "${INSTALLER_URL}"
		rm -f "${TEMP_DIR}"/boxlang-installer.zip
		env curl -L --retry 3 --retry-delay 2 --progress-bar -o "${TEMP_DIR}"/boxlang-installer.zip "${INSTALLER_URL}" || {
			print_error "Error: Download of BoxLang® Installer bundle failed"
			exit 1
		}
	fi

	###########################################################################
	# Extract locally supplied ZIP artifacts when present.
	###########################################################################
	if [ -f "${TEMP_DIR}/boxlang.zip" ] || [ -f "${TEMP_DIR}/boxlang-miniserver.zip" ] || { [ -z "$INSTALLER_SCRIPTS_PATH" ] || [ ! -d "$INSTALLER_SCRIPTS_PATH" ]; }; then
		printf "\n"
		print_info "🛺 Unzipping Assets to ${SYSTEM_HOME}..."
	fi
	if [ -f "${TEMP_DIR}/boxlang.zip" ]; then
		unzip -q -o "${TEMP_DIR}"/boxlang.zip -d "${SYSTEM_HOME}"
	fi
	if [ -f "${TEMP_DIR}/boxlang-miniserver.zip" ]; then
		unzip -q -o "${TEMP_DIR}"/boxlang-miniserver.zip -d "${SYSTEM_HOME}"
	fi
	if [ -n "$INSTALLER_SCRIPTS_PATH" ] && [ -d "$INSTALLER_SCRIPTS_PATH" ]; then
		print_info "📋 Copying installer scripts from directory..."
		mkdir -p "${SYSTEM_HOME}/scripts"
		cp -r "${INSTALLER_SCRIPTS_PATH}/"* "${SYSTEM_HOME}/scripts/"
	else
		unzip -q -o "${TEMP_DIR}"/boxlang-installer.zip -d "${SYSTEM_HOME}/scripts"
	fi
	case "$BOXLANG_PATH" in
	*.jar)
		cat > "${DESTINATION_BIN}/boxlang" <<EOF
#!/bin/sh
exec java -jar "${SYSTEM_HOME}/lib/boxlang.jar" "\$@"
EOF
		;;
	esac
	case "$MINISERVER_PATH" in
	*.jar)
		cat > "${DESTINATION_BIN}/boxlang-miniserver" <<EOF
#!/bin/sh
exec java -jar "${SYSTEM_HOME}/lib/boxlang-miniserver.jar" "\$@"
EOF
		;;
	esac

	###########################################################################
	# Make them executable
	###########################################################################
	print_info "⚡Making Assets Executable..."
	chmod -R 755 "${SYSTEM_HOME}"

	###########################################################################
	# Add internal links within BoxLang home
	###########################################################################
	print_info "🔗 Adding system symbolic links..."
	# BoxLang Binaries with aliases
	ln -sf "${DESTINATION_BIN}/boxlang" "${SYSTEM_BIN}/boxlang"
	ln -sf "${SYSTEM_BIN}/boxlang" "${SYSTEM_BIN}/bx"
	# MiniServer Binaries with aliases
	ln -sf "${DESTINATION_BIN}/boxlang-miniserver" "${SYSTEM_BIN}/boxlang-miniserver"
	ln -sf "${SYSTEM_BIN}/boxlang-miniserver" "${SYSTEM_BIN}/bx-miniserver"
	# Helper scripts
	ln -sf "${DESTINATION_SCRIPTS}/install-boxlang.sh" "${SYSTEM_BIN}/install-boxlang"
	ln -sf "${DESTINATION_SCRIPTS}/bx-module.sh" "${SYSTEM_BIN}/bx-module"
	ln -sf "${DESTINATION_SCRIPTS}/install-bx-module.sh" "${SYSTEM_BIN}/install-bx-module"
	ln -sf "${DESTINATION_SCRIPTS}/install-bx-site.sh" "${SYSTEM_BIN}/install-bx-site"
	ln -sf "${DESTINATION_SCRIPTS}/install-bvm.sh" "${SYSTEM_BIN}/install-bvm"
	ln -sf "${DESTINATION_SCRIPTS}/bvm.sh" "${SYSTEM_BIN}/bvm"

	# CommandBox Installation
	# In the future this will be part of BoxLang
	install_commandbox_module "$DESTINATION_SCRIPTS"

	# Cleanup
	printf "\n"
	print_info "🗑️  Cleaning up..."
	rm -f "${TEMP_DIR}"/boxlang*.zip
	# Remove Windows-specific files that may have been downloaded
	rm -f "${DESTINATION_BIN}"/*.bat "${DESTINATION_BIN}"/*.ps1
	rm -f "${DESTINATION_SCRIPTS}"/*.bat "${DESTINATION_SCRIPTS}"/*.ps1

	# Verify installation
	verify_installation "$DESTINATION_BIN" "$SYSTEM_BIN"

	# Create bin directory in BoxLang home for module executables
	local BOXLANG_HOME="${BOXLANG_HOME:-$HOME/.boxlang}"
	local BOXLANG_HOME_BIN="$BOXLANG_HOME/bin"
	print_info "📁 Creating BoxLang home bin directory..."
	mkdir -p "$BOXLANG_HOME_BIN"
	print_success "BoxLang home bin directory created at [$BOXLANG_HOME_BIN]"

	# Check PATH for local user execution mostly.
	check_or_set_path "$SYSTEM_BIN" "$SYSTEM_HOME" "$BOXLANG_HOME_BIN"

	# Install shell completions
	install_completions "$DESTINATION_SCRIPTS"

	printf "${GREEN}"
	printf "─────────────────────────────────────────────────────────────────────────────\n"
	echo "🥊 BoxLang® Installation Directory: [${SYSTEM_HOME}]"
	echo "🔗 System Links: [${SYSTEM_BIN}]"
	echo "🏠 Module executable directory: [${BOXLANG_HOME_BIN}]"
	echo "${MAGENTA}✅ Remember you can check for updates at any time with: ${GREEN}install-boxlang --check-update${NORMAL}"
	printf "${GREEN}"
	printf "─────────────────────────────────────────────────────────────────────────────\n"
	echo 'BoxLang® - Dynamic : Modular : Productive : https://boxlang.io'
	printf "─────────────────────────────────────────────────────────────────────────────\n"
	echo "BoxLang® is FREE and Open-Source Software under the Apache 2.0 License"
	echo "You can also buy support and enhanced versions at https://boxlang.io/plans"
	echo 'p.s. Follow us at https://x.com/tryboxlang.'
	echo 'p.p.s. Clone us and star us at https://github.com/ortus-boxlang/boxlang'
	echo 'Please support us via Patreon at https://www.patreon.com/ortussolutions'
	printf "─────────────────────────────────────────────────────────────────────────────\n"
	echo "Copyright and Registered Trademarks of Ortus Solutions, Corp"
	printf "${NORMAL}"
}

###########################################################################
# Main Function
###########################################################################
main() {
	local command=""
	local install_argument=""

	# Initialize colors at script startup
	setup_colors

	# Parse arguments to identify command and options
	while [ $# -gt 0 ]; do
		case "$1" in
			"--help"|"-h")
				command="help"
				break
				;;
			"--uninstall")
				command="uninstall"
				break
				;;
			"--check-update")
				command="check-update"
				break
				;;
			"--version"|"-v")
				command="version"
				break
				;;
			"--with-commandbox")
				INSTALL_COMMANDBOX=true
				;;
			"--without-commandbox")
				INSTALL_COMMANDBOX=false
				;;
			"--with-jre")
				JAVA_INSTALL_MODE="automatic"
				;;
			"--without-jre")
				JAVA_INSTALL_MODE="skip"
				;;
			"--boxlang-path")
				BOXLANG_PATH="$2"
				shift
				;;
			"--miniserver-path")
				MINISERVER_PATH="$2"
				shift
				;;
			"--installer-scripts-path")
				INSTALLER_SCRIPTS_PATH="$2"
				shift
				;;
			"--yes"|"-y")
				INSTALL_COMMANDBOX=true
				JAVA_INSTALL_MODE="automatic"
				NON_INTERACTIVE=true
				;;
			"--non-interactive")
				NON_INTERACTIVE=true
				;;
			"--verbose")
				VERBOSE=true
				;;
			"--keep-existing")
				KEEP_EXISTING=true
				;;
			*)
				install_argument="$1"
				;;
		esac
		shift
	done

	detect_terminal

	# If no command was specified, it's an install operation
	if [ -z "$command" ]; then
		command="install"
	fi

	# Handle commands
	case "$command" in
		"help")
			show_help
			;;
		"uninstall")
			uninstall_boxlang
			;;
		"check-update")
			check_for_updates
			;;
		"install")
			if [ -n "$install_argument" ]; then
				install_boxlang "$install_argument"
			else
				install_boxlang
			fi
			;;
		"version")
			# Print the installer version
			printf "${GREEN}🥊 BoxLang Installer Version v%s\n" "$INSTALLER_VERSION${NORMAL}"
			;;
		*)
			print_error "Unknown command: $command"
			printf "\n"
			show_help
			exit 1
			;;
	esac
}

# Run main function
main "$@"