#!/usr/bin/env sh
LOCAL=$(dirname "$(readlink -f "$0")")
TARGET_USER="${SUDO_USER:-$(id -un)}"
WOS=''      # distribution id, for messages
FAMILY=''   # package manager family: arch, debian, fedora, rhel, alpine, suse
PKG_SYNCED=false
tmpD=''

# Logging & Feedback
# ----------------------
_alert() {
	# $1 level, rest message: colored on the console, plain in the log file
	level=$1
	shift
	case $level in
	error) color="${bold}${red}" ;;
	warning) color="${yellow}" ;;
	success) color="${green}" ;;
	input) color="${bold}" ;;
	*) color="${blue}" ;;
	esac
	printf "%s%s [%7s] %s %s\n" "$(date +'%T')" "$color" "$level" "$*" "$reset"
	if ${printLog}; then
		printf "%s [%7s] %s\n" "$(date +'%F %T')" "$level" "$*" >>"${logFile}"
	fi
}

error() { _alert error "$@"; }
warning() { _alert warning "$@"; }
info() { _alert info "$@"; }
success() { _alert success "$@"; }
input() { _alert input "$@"; }

seek_confirmation() {
	if ! "${implied_no}" && ! "${implied_yes}"; then
		input "$1 (y/N)"
		read -r REPLY
		REPLY=$(echo "$REPLY" | cut -c 1 | tr '[:upper:]' '[:lower:]')
		echo ""
	fi
}

is_confirmed() {
	if "${implied_yes}" && ! "${implied_no}"; then
		return 0
	elif ! "${implied_no}" && [ "${REPLY}" = "y" ]; then
		return 0
	fi
	return 1
}

# Helpers
# ----------------------
sudoless() {
	# Only use sudo if user is not root
	[ "$(id -u)" -eq 0 ] || set -- command sudo "$@"
	"$@"
}

is_working() {
	# Log the result of the previous command
	if [ $? -eq 0 ]; then
		success "$1"
	else
		success_state=false
		error "$1"
	fi
}

os_family() {
	# First known id among $@ (ID then ID_LIKE): derivatives use their parent's family
	for id in "$@"; do
		case $id in
		arch | manjaro) echo arch && return ;;
		debian | ubuntu | raspbian | linuxmint) echo debian && return ;;
		fedora) echo fedora && return ;;
		rhel | centos | almalinux | rocky) echo rhel && return ;;
		alpine) echo alpine && return ;;
		opensuse* | suse) echo suse && return ;;
		esac
	done
}

detectOS() {
	if [ -f /etc/os-release ]; then
		# shellcheck source=/dev/null
		. "/etc/os-release"
		WOS="$(echo "$ID" | tr '[:upper:]' '[:lower:]')"
		# shellcheck disable=SC2086
		FAMILY=$(os_family "$WOS" $(echo "$ID_LIKE" | tr '[:upper:]' '[:lower:]'))
	elif [ -f /etc/lsb-release ]; then
		WOS=$(sed -n 's/^DISTRIB_ID=//p' /etc/lsb-release | tr -d '"' | tr '[:upper:]' '[:lower:]')
		FAMILY=$(os_family "$WOS")
	elif [ -f /etc/arch-release ]; then
		WOS="arch" FAMILY="arch"
	elif [ -f /etc/debian_version ]; then
		WOS="debian" FAMILY="debian"
	elif [ -f /etc/redhat-release ]; then
		WOS="redhat" FAMILY="rhel"
	fi
	if [ -z "$FAMILY" ]; then
		error "Unknown OS ${WOS:+($WOS) }exiting"
		success_state=false
		safeExit true
	fi
	info "OS detected: $WOS ($FAMILY)"
}

pkg_sync() {
	# Refresh package lists (full upgrade on Arch: no partial upgrades), once per run
	$PKG_SYNCED && return 0
	case $FAMILY in
	arch) sudoless pacman -Syu --noconfirm ;;
	debian) sudoless apt-get update -y ;;
	alpine) sudoless apk update && sudoless apk add shadow ;;
	rhel) rpm -q epel-release >/dev/null 2>&1 || sudoless dnf install -y epel-release ;;
	esac 1>>"$logFile" 2>&1
	is_working "Package lists refreshed"
	PKG_SYNCED=true
}

ins() {
	# Install $* packages (depends on detectOS() to get $FAMILY)
	info "Installation: $*"
	pkg_sync
	case $FAMILY in
	arch) sudoless pacman -S --needed --noconfirm "$@" ;;
	debian) sudoless apt-get install -y "$@" ;;
	fedora | rhel) sudoless dnf install -y "$@" ;;
	alpine) sudoless apk add "$@" ;;
	suse) sudoless zypper -n in "$@" ;;
	esac 1>>"$logFile" 2>&1
	is_working "$* installed"
}

aur_ins() {
	# Install $* with pikaur (repo and AUR packages), installing pikaur if needed
	info "Installation aur: $*"
	if [ "$FAMILY" != "arch" ]; then
		error "AUR needs Arch, not $WOS"
		return 1
	fi
	if ! command -v pikaur 1>/dev/null 2>&1; then
		arch_package_install https://aur.archlinux.org/pikaur.git
	fi
	pkg_sync
	pikaur -S "$@" --needed --noconfirm --noedit 1>>"$logFile" 2>&1
	is_working "$* installed"
}

arch_package_install() {
	# Arch manual install from git link with makepkg
	info "Arch install: $1"
	sudoless pacman -S --needed --noconfirm base-devel git 1>>"$logFile" 2>&1
	tmpD=$(mktemp -d)
	git clone "$1" "$tmpD" 1>>"$logFile" 2>&1 &&
		(cd "$tmpD" && makepkg -fsri --noconfirm) 1>>"$logFile" 2>&1
	is_working "$1 installed"
	rm -rf "$tmpD"
	tmpD=''
}

git_clone() {
	# Git clone $1 to $2 if $2 not already present
	info "Cloning $1"
	if [ ! -e "$2" ]; then
		git clone --depth=1 "$1" "$2" 1>>"$logFile" 2>&1
		is_working "Cloned: $1 to $2"
	else
		warning "$2 already present"
	fi
}

link() {
	# Symbolic link $1 -> $2
	ln -sfn "$1" "$2" 1>>"$logFile" 2>&1
	is_working "ln $1 to $2"
}

conf_folder() {
	# Link $LOCAL/$1 dir contents into ~/.config
	info "Symbolic links to .config"
	mkdir -p ~/.config
	for f in "$LOCAL/$1"/*; do
		link "$f" ~/.config/"$(basename "$f")"
	done
}

# Installation steps
# ----------------------
basic_install() {
	info "Basic installation"
	if command -v gvim 1>/dev/null; then
		ins gvim git htop iftop iotop tree zsh make wget curl sudo rsync p7zip
	else
		ins vim git htop iftop iotop tree zsh make wget curl sudo rsync p7zip
	fi

	# zsh
	link "$LOCAL/user_conf/zshrc" ~/.zshrc
	git_clone https://github.com/ohmyzsh/ohmyzsh ~/.oh-my-zsh
	link "$LOCAL/user_conf/custom.zsh-theme" ~/.oh-my-zsh/custom/themes
	# Path from /etc/shells: pam_shells rejects logins with an unlisted one (ex: /usr/sbin/zsh)
	zsh_path=$(grep '^/.*/zsh$' /etc/shells | tail -n 1)
	[ -x "$zsh_path" ] &&
		sudoless usermod --shell "$zsh_path" "$TARGET_USER" 1>>"$logFile" 2>&1
	[ "$(grep "^$TARGET_USER:" /etc/passwd | cut -d ':' -f7)" = "$zsh_path" ]
	is_working "Shell of $TARGET_USER changed to zsh"

	# vim
	link "$LOCAL/user_conf/vimrc" ~/.vimrc
}

dev_env_install() {
	# Arch dev env installation
	[ "$FAMILY" = "arch" ] || return 0
	if [ "$(id -u)" -eq 0 ]; then
		info "Dev Env available for non root user"
		return 0
	fi
	seek_confirmation 'Install Dev Env ?'
	is_confirmed || return 0

	file="$LOCAL/arch-package-list"
	if [ ! -f "$file" ]; then
		error "Missing $file"
		return 1
	fi
	info "Arch dev env installation"
	# Specific arch .config
	conf_folder user_conf/home_conf
	# Replace vim by gvim
	pkg_sync
	sudoless pacman -S gvim --needed --noconfirm --ask 4 1>>"$logFile" 2>&1
	is_working "vim replaced by gvim"
	# Package list without comments and blank lines; pikaur handles repo and AUR packages
	# shellcheck disable=SC2046
	aur_ins $(grep -v -e '^[[:space:]]*#' -e '^[[:space:]]*$' "$file")
	sudoless usermod -aG video "$TARGET_USER" 1>>"$logFile" 2>&1
	is_working "$TARGET_USER added to video group"
	# Systemd user units
	mkdir -p ~/.config/systemd/user/
	cp -fr "$LOCAL"/user_conf/systemd_user_services/* ~/.config/systemd/user/
	is_working "User units installed"
	# Enabling needs the user's systemd instance (missing in a container or over su)
	if systemctl --user show-environment 1>/dev/null 2>&1; then
		systemctl --user daemon-reload 1>>"$logFile" 2>&1 &&
			systemctl --user enable sway.service user-multi.service 1>>"$logFile" 2>&1 &&
			# Start only inside a running sway session, the units require it
			{ ! systemctl --user -q is-active sway-session.target ||
				systemctl --user start user-multi.service 1>>"$logFile" 2>&1; }
		is_working "User units enabled"
	else
		warning "No user systemd instance: run 'systemctl --user enable sway.service user-multi.service' at next login"
	fi
	# Dark theme for gtk apps (needs a desktop session)
	if command -v gsettings 1>/dev/null 2>&1 && [ -n "$DBUS_SESSION_BUS_ADDRESS" ]; then
		gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark' &&
			gsettings set org.gnome.desktop.interface gtk-theme 'Adwaita-dark'
		is_working "Dark theme set"
	else
		warning "No desktop session, dark theme not set"
	fi
}

mainScript() {
	info 'Script started'
	if [ -z "$EDITOR" ]; then
		export EDITOR=nano
	fi
	detectOS
	basic_install
	dev_env_install
}

safeExit() {
	# $1 set: exit without the status line (help, unknown OS)
	[ -n "$tmpD" ] && rm -rf "$tmpD"
	trap - INT TERM
	if [ $# -eq 0 ]; then
		if $printLog; then
			info "Logfile: $logFile"
		fi
		# Status line in the log for post-installation check
		if $success_state; then
			success "Installation successful on $WOS"
		else
			error "Installation failed on $WOS"
		fi
	fi
	$success_state
	exit
}

# Set Base Variables
# ----------------------
scriptName=$(basename "$0")

# Set Flags
printLog=true
debug=false
implied_no=false
implied_yes=false
success_state=true

# Set Colors (none if the terminal doesn't support them)
bold=$(tput bold 2>/dev/null)
reset=$(tput sgr0 2>/dev/null)
red=$(tput setaf 1 2>/dev/null)
green=$(tput setaf 76 2>/dev/null)
yellow=$(tput setaf 3 2>/dev/null)
blue=$(tput setaf 38 2>/dev/null)

# Usage/Help
usage() {
	printf "%s [OPTION]

    %sOptions:%s
    -d     Use debug mode
    -l     Set log path (default: in a new /tmp/install-dir.XXXXXX)
    -n     Skip all user interactions.  Implied 'No' to all actions. Ignore -y.
    -y     Skip all user interactions.  Implied 'Yes' to all actions.
    -h     Display this help and exit
    \n" "${scriptName}" "${bold}" "${reset}"
}

# Options
logFile=''
while getopts ':hndl:y' opt; do
	case $opt in
	y) implied_yes=true ;;
	h)
		usage
		exit 0
		;;
	d) debug=true ;;
	l) logFile="${OPTARG}" ;;
	n) implied_no=true ;;
	:)
		echo "Option -$OPTARG requires an argument." >&2
		usage >&2
		exit 1
		;;
	?)
		echo "Invalid option: -$OPTARG" >&2
		usage >&2
		exit 1
		;;
	esac
done

# Logging (default: private temporary dir, kept after exit)
if [ -z "$logFile" ]; then
	workDir=$(mktemp -d /tmp/install-dir.XXXXXX) || {
		echo "Could not create temporary directory! Exiting." >&2
		exit 1
	}
	logFile="${workDir}/install-script-$(date "+%s").log"
fi
(umask 077 && touch "${logFile}") || {
	echo "Could not create log file! Exiting." >&2
	exit 1
}

trap 'success_state=false; error "Interrupted"; safeExit' INT TERM

# Run in debug mode, if set
if ${debug}; then set -x; fi

# Run your script
mainScript
# Exit cleanly
safeExit
