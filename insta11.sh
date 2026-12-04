#!/usr/bin/env bash
set -uo pipefail # 移除 -e 避免中間小報錯就中斷，改用邏輯判斷

# --- 顏色定義 (保持原樣) ---
BLUE="\033[1;34m"; GREEN="\033[1;32m"; YELLOW="\033[1;33m"; RED="\033[1;31m"; RESET="\033[0m"
info() { echo -e "${BLUE}[INFO]${RESET} $1"; }
ok() { echo -e "${GREEN}[OK]${RESET} $1"; }
warn() { echo -e "${YELLOW}[WARN]${RESET} $1"; }
err() { echo -e "${RED}[ERROR]${RESET} $1"; }

# --- 1. 系統更新與基礎工具安裝 ---
info "Updating package list"
sudo apt-get update

info "Installing required packages"
# 這裡把 neofetch 從 apt 清單移除，改為後面手動安裝
PACKAGES=(
    git curl zsh tmux unzip lsd htop bat ripgrep nodejs npm pipx xclip fastfetch
    fzf zsh-autosuggestions zsh-syntax-highlighting
    # i3 rice: osd.sh (dunstify progress bar, brightness) and media keys
    dunst brightnessctl playerctl
    # i3 rice, z0mbi3 theme / pills taskbar (ArchDotfiles bar14 port):
    # weather (jq), music (mpd + mpc + ncmpcpp), color picker (gpick),
    # bar14's clock font (Adwaita Sans) and the input-method label font
    # (Noto Sans CJK TC)
    # bar14 fonts: plain JetBrains Mono (the Nerd Font variant would draw
    # the icons itself, too small), Adwaita Sans, Noto Sans CJK TC
    jq mpd mpc ncmpcpp gpick fonts-jetbrains-mono fonts-adwaita fonts-noto-cjk
    # ArchDotfiles bars: Bebas Neue (bar06), Inconsolata (bars 01 09 10 11)
    fonts-bebas-neue fonts-inconsolata
    # workspace / layout modules of the pills and ArchDotfiles bars
    python3-i3ipc
)

for pkg in "${PACKAGES[@]}"; do
    if dpkg -s "$pkg" >/dev/null 2>&1; then
        ok "$pkg already installed"
    else
        sudo apt-get install -y "$pkg" && ok "$pkg installed" || warn "Failed to install $pkg"
    fi
done

# --- 【新增】手動安裝 Neofetch 執行檔 ---
if ! command -v neofetch >/dev/null 2>&1; then
    info "Downloading Neofetch from GitHub (Kali repo fallback)..."
    sudo curl -fLo /usr/local/bin/neofetch https://raw.githubusercontent.com/dylanaraps/neofetch/master/neofetch
    sudo chmod +x /usr/local/bin/neofetch
    ok "Neofetch binary installed"
fi

# --- 2. 安裝 Nerd Fonts (保持原樣) ---
FONT_DIR="${HOME}/.local/share/fonts"
if [ ! -f "$FONT_DIR/JetBrainsMonoNerdFont-Regular.ttf" ]; then
    info "Installing JetBrainsMono Nerd Font..."
    mkdir -p "$FONT_DIR"
    curl -fLO https://github.com/ryanoasis/nerd-fonts/releases/download/v3.1.1/JetBrainsMono.tar.xz
    tar -xf JetBrainsMono.tar.xz -C "$FONT_DIR"
    rm JetBrainsMono.tar.xz
    fc-cache -fv >/dev/null
    ok "Nerd Font installed"
fi

# Font Awesome 6 Free (Solid) -- the pills taskbar (z0mbi3 theme, ArchDotfiles
# bar14) uses FA6-only icons (memory, palette, mute, weather, ...). Newer
# fonts-font-awesome packages ship FA6 as "Font Awesome 6 Free Solid" (the
# grep below matches that too, apply-theme.sh picks whichever name exists);
# older ones only have 4.7, so fetch the official release then.
if ! fc-list 2>/dev/null | grep -q "Font Awesome 6 Free"; then
    info "Installing Font Awesome 6 Free..."
    mkdir -p "$FONT_DIR"
    FA_TMP=$(mktemp -d)
    if curl -fsSLo "$FA_TMP/fa.zip" https://github.com/FortAwesome/Font-Awesome/releases/download/6.7.2/fontawesome-free-6.7.2-desktop.zip \
        && unzip -qo "$FA_TMP/fa.zip" -d "$FA_TMP"; then
        cp "$FA_TMP"/fontawesome-free-6.7.2-desktop/otfs/*.otf "$FONT_DIR/"
        fc-cache -f >/dev/null
        ok "Font Awesome 6 installed"
    else
        warn "Font Awesome 6 download failed -- some pills-bar icons will be missing"
    fi
    rm -rf "$FA_TMP"
fi

# Material Design Icons Desktop -- bar14's workspace / layout / launcher
# icons (ArchDotfiles: ttf-material-design-icons-desktop-git). Not packaged
# for Kali (fonts-materialdesignicons-webfont is a different, older font).
if ! fc-list 2>/dev/null | grep -q "Material Design Icons Desktop"; then
    info "Installing Material Design Icons Desktop..."
    mkdir -p "$FONT_DIR"
    if curl -fsSLo "$FONT_DIR/MaterialDesignIconsDesktop.ttf" \
        https://raw.githubusercontent.com/Templarian/MaterialDesign-Font/master/MaterialDesignIconsDesktop.ttf; then
        fc-cache -f >/dev/null
        ok "Material Design Icons Desktop installed"
    else
        warn "Material Design Icons Desktop download failed -- pills-bar workspace icons will be missing"
    fi
fi

# The other fonts of the ArchDotfiles bars (MesloLGS NF, Maple Mono NF,
# Phosphor, Inconsolata's variable font): bundled in i3/fonts, see its README.
for f in "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"/i3/fonts/*.ttf; do
    [ -f "$FONT_DIR/$(basename "$f")" ] && continue
    mkdir -p "$FONT_DIR" && cp "$f" "$FONT_DIR/" && FONTS_ADDED=1
done
[ -n "${FONTS_ADDED:-}" ] && fc-cache -f >/dev/null && ok "ArchDotfiles bar fonts installed"

# --- 3. 建立軟連結 ---
# Layout: dotfiles/terminal/{zsh,tmux,bash,nvim,fastfetch}/ + dotfiles/i3/{i3,polybar,picom,rofi,dunst,rice}/
info "Setting up symbolic links for dotfiles..."
DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# 連結 Zsh / P10k / Tmux / Bash (terminal/)
ln -sf "$DOTFILES_DIR/terminal/zsh/.zshrc" "$HOME/.zshrc"
ln -sf "$DOTFILES_DIR/terminal/zsh/.p10k.zsh" "$HOME/.p10k.zsh"
ln -sf "$DOTFILES_DIR/terminal/tmux/.tmux.conf" "$HOME/.tmux.conf"
ln -sf "$DOTFILES_DIR/terminal/tmux/.tmux_status.sh" "$HOME/.tmux_status.sh"
ln -sf "$DOTFILES_DIR/terminal/bash/.bashrc" "$HOME/.bashrc"

mkdir -p "$HOME/.config"

# nvim (terminal/nvim)
ln -sfn "$DOTFILES_DIR/terminal/nvim" "$HOME/.config/nvim"

# fastfetch -- cyan Kali-dragon logo config, see terminal/fastfetch/config.jsonc
ln -sfn "$DOTFILES_DIR/terminal/fastfetch" "$HOME/.config/fastfetch"

# 【關鍵】連結你的 neofetch 設定資料夾 (legacy fallback binary, kept for compat)
ln -sfn "$DOTFILES_DIR/neofetch" "$HOME/.config/neofetch"

# i3 rice (i3/i3, i3/polybar, i3/picom, i3/rofi, i3/dunst, i3/rice)
for d in i3 polybar picom rofi dunst rice; do
    ln -sfn "$DOTFILES_DIR/i3/$d" "$HOME/.config/$d"
done

# XDG autostart overrides (dex -a in the i3 config runs ~/.config/autostart)
mkdir -p "$HOME/.config/autostart"
ln -sf "$DOTFILES_DIR/i3/autostart/nm-applet.desktop" "$HOME/.config/autostart/nm-applet.desktop"

# mpd + ncmpcpp (pills bar music island, from ArchDotfiles). Only the config
# files are links: mpd writes its db/state next to mpd.conf.
mkdir -p "$HOME/.config/mpd/playlists" "$HOME/.config/ncmpcpp" "$HOME/Music"
ln -sf "$DOTFILES_DIR/i3/mpd/mpd.conf" "$HOME/.config/mpd/mpd.conf"
ln -sf "$DOTFILES_DIR/i3/ncmpcpp/config" "$HOME/.config/ncmpcpp/config"
# Debian ships a system-wide mpd unit too; the user one owns port 6600 here.
sudo systemctl disable --now mpd.service mpd.socket >/dev/null 2>&1 || true
systemctl --user enable --now mpd.service >/dev/null 2>&1 \
    && ok "mpd user service enabled" || warn "Could not enable the mpd user service"

# Firefox theme & startup-page (from hcx05/ArchDotfiles)
mkdir -p "$HOME/.local/share"
rm -rf "$HOME/.local/share/startup-page"
ln -sfn "$DOTFILES_DIR/i3/rice/startup-page" "$HOME/.local/share/startup-page"
for ff_base in "$HOME/.mozilla/firefox" "$HOME/.config/mozilla/firefox"; do
    [ -d "$ff_base" ] || continue
    for ff_prof in "$ff_base"/*.default*; do
        [ -d "$ff_prof" ] || continue
        cp -R "$DOTFILES_DIR/i3/rice/firefox/chrome" "$ff_prof/"
        cp "$DOTFILES_DIR/i3/rice/firefox/user.js" "$ff_prof/"
        sed -i "s|/home/z0mbi3|$HOME|g; s|/home/kali|$HOME|g" "$ff_prof/user.js"
    done
done

ok "All symbolic links created"

# Per-machine generated rice files (scale/layout) are not in git
"$DOTFILES_DIR/i3/rice/apply-theme.sh" >/dev/null && ok "Rice files generated" || warn "apply-theme.sh failed"

# --- 4. 處理 Oh My Zsh (保持原樣) ---
if [ ! -d "${HOME}/.oh-my-zsh" ]; then
    KEEP_ZSHRC=yes sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" "" --unattended
fi

# 【關鍵】連結 fastfetch 龍圖示用的 neofetch() sched wrapper -- 這個 oh-my-zsh
# custom snippet必須在 oh-my-zsh 裝好、~/.oh-my-zsh/custom 存在之後才能連結
mkdir -p "${HOME}/.oh-my-zsh/custom"
ln -sf "$DOTFILES_DIR/terminal/zsh/fastfetch-dragon.zsh" "${HOME}/.oh-my-zsh/custom/fastfetch-dragon.zsh"

# --- 5. 安裝 Powerlevel10k 主題与 fzf-tab 外掛 (採用穩健路徑) ---
P10K_DIR="${HOME}/.oh-my-zsh/custom/themes/powerlevel10k"
if [ ! -d "$P10K_DIR" ]; then
    git clone --depth=1 https://github.com/romkatv/powerlevel10k.git "$P10K_DIR"
fi

FZFTAB_DIR="${HOME}/.oh-my-zsh/custom/plugins/fzf-tab"
if [ ! -d "$FZFTAB_DIR" ]; then
    git clone --depth=1 https://github.com/Aloxaf/fzf-tab "$FZFTAB_DIR"
fi

# --- 6.5 處理 Tmux Plugin Manager (TPM) ---
TPM_DIR="${HOME}/.tmux/plugins/tpm"
if [ ! -d "$TPM_DIR" ]; then
    git clone https://github.com/tmux-plugins/tpm "$TPM_DIR"
fi

info "Refreshing tmux config & installing plugins..."
tmux start-server
tmux source-file "$HOME/.tmux.conf" 2>/dev/null || true
bash "$TPM_DIR/bin/install_plugins"
ok "Tmux environment ready"

# --- btop Installation Block (The Simple & Stable Way) ---
echo "────── Installing btop via APT ──────"

# 檢查是否已安裝，沒安裝就補上
if ! command -v btop &> /dev/null; then
    sudo apt update
    sudo apt install -y btop
    echo "btop installed successfully."
else
    echo "btop is already installed."
fi

# 自動幫你建立設定檔目錄並寫入「東邪配置」
mkdir -p ~/.config/btop
cat << EOF > ~/.config/btop/btop.conf
color_theme = "HotPurpleTrafficLight"
graph_symbol = "braille"
update_ms = 1000
EOF

echo "Aesthetic config applied: HotPurpleTrafficLight + Braille"
echo "─────────────────────────────────────────"

# --- 7. 最終檢查 ---
if [ "$SHELL" != "$(which zsh)" ]; then
    sudo chsh -s "$(which zsh)" "$USER"
fi

ok "Dotfiles environment setup finished!"
info "Please run: exec zsh"
