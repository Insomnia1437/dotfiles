alias pacs="sudo pacman -S"
alias pacu="sudo pacman -Syu"
alias pacq="pacman -Qs"

pac-clean() {
    local orphans
    orphans="$(pacman -Qtdq 2>/dev/null || true)"
    if [ -z "$orphans" ]; then
        echo "No orphan packages found."
        return 0
    fi
    # shellcheck disable=SC2086
    sudo pacman -Rns $orphans
}
