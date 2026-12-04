# Replace the plain `neofetch` call in ~/.zshrc (line 117) with our cyan
# PNG-dragon fastfetch instead -- without touching .zshrc itself. Oh My Zsh
# sources every file in $ZSH_CUSTOM/*.zsh from inside oh-my-zsh.sh, which
# .zshrc calls *before* its own `neofetch` line, so by the time that line
# runs, this function shadows the real `neofetch` binary (zsh functions take
# priority over $PATH commands). Config: ~/.config/fastfetch/config.jsonc.
#
# Can't just run `command fastfetch` (or defer it to a `precmd` hook)
# synchronously from here: Powerlevel10k's instant-prompt feature redirects
# stdout/stderr into a capture log for the whole rest of .zshrc's execution,
# INCLUDING the first precmd cycle where it tears the redirect back down --
# a hook added here still lands inside that same first precmd_functions
# pass, so its output gets swallowed into the "console output produced
# during zsh initialization" replay instead of reaching the terminal live,
# and the kitty graphics-protocol escape sequences get corrupted by that
# capture/replay, so fastfetch silently falls back to its plain ASCII logo.
# `zsh/sched` schedules a real callback through the main event loop instead,
# which only fires once zsh is genuinely idle waiting for interactive input
# -- by definition after p10k has finished its handoff -- so it actually
# lands on the live terminal.
neofetch() {
    zmodload zsh/sched 2>/dev/null
    sched +1 fastfetch
}

# The dragon in the active theme's color, recolored live: apply-theme.sh
# writes ~/.cache/rice/dragon.png in the theme's ACCENT and re-sends it to
# every open kitty (dragon-kgp.py refresh). Shown as image id DRAGON_ID
# through kitty's Unicode placeholders -- fastfetch prints the placeholder
# text as a "file-raw" logo, kitty draws the current image there -- so
# dragons already on screen change color with the theme too.
# Only in kitty (directly, or in tmux attached from kitty); anywhere else,
# or without the i3 rice, fastfetch's own config logo.
fastfetch() {
    local kgp="$HOME/.config/fastfetch/dragon-kgp.py"
    local ph="$HOME/.cache/rice/dragon.placeholder"
    local term="$TERM"
    [[ -n $TMUX ]] && term=$(tmux display -p '#{client_termname}' 2>/dev/null)
    if [[ $term == xterm-kitty && -r $HOME/.cache/rice/dragon.png && -r $ph && -r $kgp ]]; then
        # fastfetch's image logos start from a cleared screen (the prompt
        # zsh already drew vanishes); its file-raw logo does not -- clear
        # first, or the prompt stays above the output and shows twice
        printf '\e[H\e[2J'
        python3 "$kgp" show
        # fastfetch sizes a raw logo as 4 cols per placeholder cell (ignoring
        # --logo-width), pushing the info 136 cols right: reset its cursor
        # offset to the real 34 cols + config.jsonc's right padding 3
        command fastfetch --pipe false --logo-type file-raw --logo "$ph" --logo-width 34 --logo-height 20 "$@" \
            | sed -E 's/\x1b\[[0-9]+C/\x1b[37C/g'
    else
        command fastfetch "$@"
    fi
}
