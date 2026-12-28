#!/usr/bin/env bash
set -euo pipefail

# Use --stage-shell to build the standalone shell. The legacy bootstrap runs without arguments.

REPO_DIR="$(cd "$(dirname "$0")/.." && pwd)"
CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"

# ---- helpers ----
info()  { echo -e "\033[0;32m[INFO]\033[0m $1"; }
warn()  { echo -e "\033[1;33m[WARN]\033[0m $1"; }
error() { echo -e "\033[0;31m[ERROR]\033[0m $1"; }

has_cmd() { command -v "$1" &>/dev/null; }

detect_pm() {
    if has_cmd pacman; then
        if has_cmd paru; then
            echo "paru"
        elif has_cmd yay; then
            echo "yay"
        else
            echo "pacman"
        fi
    elif has_cmd dnf; then
        echo "dnf"
    else
        echo ""
    fi
}

install_pkg() {
    local pm="$1"
    shift
    case "$pm" in
        paru)  paru -S --needed --noconfirm "$@" ;;
        yay)   yay -S --needed --noconfirm "$@" ;;
        pacman) sudo pacman -S --needed --noconfirm "$@" ;;
        dnf)   sudo dnf install -y "$@" ;;
    esac
}

# ---- phase 1: system packages ----
phase1_packages() {
    local pm="$1"
    info "Installing system packages via $pm..."

    local official=(
        brightnessctl eza fastfetch fuzzel fzf grim hypridle hyprland hyprlock imagemagick jq
        kitty lua playerctl python slurp swappy zsh
        wl-clipboard yad flatpak
    )

    case "$pm" in
        paru|yay|pacman)
            local arch_pkgs=(
                "${official[@]}"
                adw-gtk-theme breeze-icons network-manager-applet ttf-jetbrains-mono-nerd ttf-fira-sans otf-font-awesome
            )
            install_pkg "$pm" "${arch_pkgs[@]}"
            # AUR / arch-specific
            install_pkg "$pm" tty-clock ttf-rubik ttf-geist ttf-geist-mono-nerd bibata-cursor-theme awww matugen caelestia-shell caelestia-cli caelestia-sddm-locklike-git 2>/dev/null || \
                warn "Some AUR packages failed. Install manually."
            ;;
        dnf)
            local dnf_pkgs=(
                "${official[@]}"
                network-manager-applet jetbrains-mono-fonts fira-code-fonts fontawesome-fonts
            )
            install_pkg "$pm" "${dnf_pkgs[@]}"
            warn "Some deps (awww, matugen, caelestia) may not be in dnf. Install manually."
            ;;
    esac

    # matugen fallback via cargo
    if ! has_cmd matugen; then
        if has_cmd cargo; then
            info "Installing matugen via cargo..."
            cargo install matugen
        else
            warn "cargo not found. Install Rust first: curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh"
        fi
    fi

    # Create screenshots directory for Swappy out-of-the-box compatibility
    mkdir -p "$HOME/Pictures/Screenshots"
    info "Created screenshot directory: ~/Pictures/Screenshots"
}

# ---- Geist Font Downloader ----
install_geist_fonts() {
    info "Checking Geist and Geist Mono Nerd Font installation..."
    local font_dir="$HOME/.local/share/fonts"
    mkdir -p "$font_dir/Geist" "$font_dir/GeistMonoNerdFont"

    if ! fc-list : family | grep -iq "geist"; then
        info "Downloading Geist & Geist Mono Nerd Font family..."
        local tmp_dir
        tmp_dir="$(mktemp -d)"
        if curl -fsSL "https://github.com/vercel/geist-font/releases/download/v1.7.2/geist-font-v1.7.2.zip" -o "$tmp_dir/geist.zip"; then
            unzip -q -o "$tmp_dir/geist.zip" -d "$tmp_dir/geist-extract"
            find "$tmp_dir/geist-extract" -type f \( -name "*.ttf" -o -name "*.otf" \) -exec cp {} "$font_dir/Geist/" \; 2>/dev/null || true
        fi
        if curl -fsSL "https://github.com/ryanoasis/nerd-fonts/releases/download/v3.4.0/GeistMono.tar.xz" -o "$tmp_dir/geistmono.tar.xz"; then
            tar -xf "$tmp_dir/geistmono.tar.xz" -C "$font_dir/GeistMonoNerdFont" 2>/dev/null || true
        fi
        rm -rf "$tmp_dir"
        fc-cache -f "$font_dir" &>/dev/null || true
        info "Geist fonts installed successfully to $font_dir"
    else
        info "Geist fonts already installed on system"
    fi
}

# ---- phase 2: oh-my-zsh & plugins ----
phase2_shell() {
    info "Setting up shell..."

    if [ ! -d "$HOME/.oh-my-zsh" ]; then
        info "Installing Oh My Zsh..."
        sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" --unattended
    else
        info "Oh My Zsh already installed"
    fi

    local ZSH_CUSTOM="${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}"
    local plugins_dir="$ZSH_CUSTOM/plugins"

    mkdir -p "$plugins_dir"

    if [ ! -d "$plugins_dir/zsh-autosuggestions" ]; then
        git clone https://github.com/zsh-users/zsh-autosuggestions "$plugins_dir/zsh-autosuggestions" || warn "Failed to clone zsh-autosuggestions"
    fi
    if [ ! -d "$plugins_dir/zsh-syntax-highlighting" ]; then
        git clone https://github.com/zsh-users/zsh-syntax-highlighting "$plugins_dir/zsh-syntax-highlighting" || warn "Failed to clone zsh-syntax-highlighting"
    fi
    if [ ! -d "$plugins_dir/fast-syntax-highlighting" ]; then
        git clone https://github.com/zdharma-continuum/fast-syntax-highlighting "$plugins_dir/fast-syntax-highlighting" || warn "Failed to clone fast-syntax-highlighting"
    fi

    info "Shell plugins installed"
}

# ---- phase 3: link config ----
phase3_link() {
    info "Linking config files..."
    bash "$REPO_DIR/scripts/link.sh"

    # The one-shot preloader can run on login. Leave the user's linger policy alone.
    if command -v systemctl >/dev/null 2>&1; then
        systemctl --user daemon-reload 2>/dev/null || true
        systemctl --user enable shayar-preload.service 2>/dev/null || true
    fi
}

# ---- phase 4: generate tokens ----
phase4_generate() {
    info "Generating design tokens..."
    bash "$CONFIG_HOME/shayar/scripts/shayar-design-tokens" generate --with-colors
}

# ---- phase 5: zshrc ----
phase5_zshrc() {
    info "Writing .zshrc..."
    if [ -f "$HOME/.zshrc" ] && ! grep -q "Load modular Shayar config" "$HOME/.zshrc"; then
        local backup="$HOME/.zshrc.bak.$(date +%Y%m%d_%H%M%S)"
        info "Backing up existing .zshrc to $backup"
        cp "$HOME/.zshrc" "$backup"
    fi
    cat > "$HOME/.zshrc" << 'ZSHEOF'
# Oh My Zsh installation
export ZSH="$HOME/.oh-my-zsh"

# Load modular Shayar config from repo
for f in ~/.config/zshrc/*; do
    if [ ! -d "$f" ]; then
        c="${f/.config\/zshrc\//.config\/zshrc\/custom/}"
        [ -f "$c" ] && source "$c" || source "$f"
    fi
done

# Load single customization file (if exists)
[ -f ~/.zshrc_custom ] && source ~/.zshrc_custom
ZSHEOF
    info ".zshrc written"
}

# ---- summary ----
print_summary() {
    echo ""
    info "=== Bootstrap complete ==="
    echo ""
    echo "  What was done:"
    echo "  - System packages installed"
    echo "  - Oh My Zsh + plugins installed"
    echo "  - Config files linked to ~/.config/"
    echo "  - Design tokens generated"
    echo "  - ~/.zshrc written"
    echo ""
    echo "  Next steps:"
    echo "  1. Log out and back in, or run: chsh -s /usr/bin/zsh"
    echo "  2. Set your wallpaper: shayar-wallpaper ~/path/to/image.jpg"
    echo "  3. (Optional) review config/shayar/settings/shayar.conf"
    echo "  4. (Optional) Sync SDDM login screen theme: shayar-sddm-sync --install"
    echo ""
}

# Build a separate, persistent shell root. Never run package management, relink
# the desktop or write to the system Qt directories in this mode.
stage_shell() (
    local parent="${XDG_DATA_HOME:-$HOME/.local/share}/shayar/shells"
    local build stage tool qtbin
    [[ -f $REPO_DIR/shell/CMakeLists.txt ]] || { error "Use a source checkout to build the shell."; exit 1; }
    for tool in cmake ninja qmake6 ldd; do
        has_cmd "$tool" || { error "Missing build tool: $tool"; exit 1; }
    done
    qtbin=$(qmake6 -query QT_INSTALL_BINS)
    [[ -x $qtbin/qmlformat ]] || { error "Qt 6 qmlformat is missing."; exit 1; }
    mkdir -p "$parent"
    parent=$(realpath -e "$parent")
    [[ $parent != *:* ]] || { error "Qt import paths cannot contain a colon."; exit 1; }
    build=$(mktemp -d "${TMPDIR:-/tmp}/shayar-build.XXXXXXXX")
    stage=
    trap 'rm -rf -- "$build"; if [[ -n $stage ]]; then rm -rf -- "$stage"; fi' EXIT
    cmake -S "$REPO_DIR/shell" -B "$build" -G Ninja -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=/
    cmake --build "$build" --parallel "${CMAKE_BUILD_PARALLEL_LEVEL:-2}"
    stage=$(mktemp -d "$parent/release.XXXXXXXX")
    DESTDIR="$stage" cmake --install "$build" --strip
    "$REPO_DIR/config/shayar/bin/shayar" --check-shayar-stage "$stage"
    find "$stage" -name '*.qml' -print0 | xargs -0 "$qtbin/qmlformat" >/dev/null
    local so
    while IFS= read -r -d '' so; do
        ldd "$so" >> "$build/dependencies"
    done < <(find "$stage" -name '*.so' -print0)
    awk -v root="$stage/" '/not found/ || (/libshayar.*=>/ && !index($0, root)) {print; bad=1} END {exit bad || !NR}' "$build/dependencies"
    "$stage/usr/lib/shayar/version" --short
    printf 'Verified shell stage. No session changes made.\n%s\n' "$stage"
    stage=
)

# ---- main ----
main() {
    case "${1:-}:$#" in
        --stage-shell:1) stage_shell; return ;;
        --help:1|-h:1)
            printf '%s\n' "Usage: $0 [--stage-shell]" \
                "  --stage-shell  Build and verify a private shell release without changing the session." \
                "  No arguments   Legacy bootstrap. Installs packages, links configs and writes ~/.zshrc."
            return ;;
        :0) ;;
        *) error "Usage: $0 [--stage-shell]"; return 2 ;;
    esac
    if [[ ! -f $REPO_DIR/scripts/link.sh || ! -f $REPO_DIR/config/shayar/scripts/shayar-design-tokens ]]; then
        error "Clone the Shayar repository and run bash scripts/install.sh from the checkout."
        return 1
    fi
    if [[ $CONFIG_HOME != "$HOME/.config" ]]; then
        error "The desktop installer currently requires the standard ~/.config location."
        return 1
    fi
    echo "=== Shayar Bootstrap ==="
    echo ""

    local pm
    pm="$(detect_pm)"
    if [ -z "$pm" ]; then
        error "No supported package manager found (pacman, dnf). Ubuntu/Debian are unsupported due to outdated Wayland packages."
        exit 1
    fi
    info "Detected package manager: $pm"

    phase1_packages "$pm"
    install_geist_fonts
    phase2_shell
    phase3_link
    phase4_generate
    phase5_zshrc
    print_summary
}

main "$@"
