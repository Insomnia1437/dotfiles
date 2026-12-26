# Lightweight Zsh directory frecency jumper compatible with rupa/z (~/.z).
# Stores entries as "path|rank|timestamp" in ${_Z_DATA:-~/.z}.

typeset -g _Z_DATA="${_Z_DATA:-${HOME}/.z}"
typeset -g _Z_MAX_SCORE="${_Z_MAX_SCORE:-9000}"

zmodload zsh/datetime 2>/dev/null || true

_z_update() {
    local target="$1"
    local mode="${2:-add}"
    local now="${EPOCHSECONDS:-$(date +%s)}"

    [[ -z "$target" || "$target" == "/" || "$target" == "$HOME" ]] && return 0

    local datafile="$_Z_DATA"
    local tmpfile="${datafile}.tmp.$$"
    [[ -d "${datafile:h}" ]] || mkdir -p "${datafile:h}" 2>/dev/null || return 0
    [[ -f "$datafile" ]] || : > "$datafile"

    if awk -v target="$target" -v now="$now" -v mode="$mode" -v max_score="$_Z_MAX_SCORE" -F'|' '
        BEGIN { OFS = "|" }
        NF >= 3 && $1 != "" {
            if ($1 == target) {
                if (mode == "remove") next
                rank[$1] = $2 + 1
                ts[$1] = now
                found = 1
            } else {
                rank[$1] = $2 + 0
                ts[$1] = $3 + 0
            }
            total += rank[$1]
        }
        END {
            if (mode == "add" && !found) {
                rank[target] = 1
                ts[target] = now
                total += 1
            }
            scale = (total > max_score && total > 0) ? 0.9 : 1.0
            for (d in rank) {
                r = rank[d] * scale
                if (r >= 1) {
                    printf "%s|%.4f|%d\n", d, r, ts[d]
                }
            }
        }
    ' "$datafile" > "$tmpfile" 2>/dev/null; then
        mv -f "$tmpfile" "$datafile" 2>/dev/null || rm -f "$tmpfile"
    else
        rm -f "$tmpfile"
    fi
}

_z_chpwd() {
    _z_update "$PWD" add
}

autoload -Uz add-zsh-hook
add-zsh-hook chpwd _z_chpwd

z() {
    local datafile="$_Z_DATA"
    local opt_list=0 opt_echo=0 opt_subdir=0 opt_remove=0
    local sort_mode="frecent"

    while [[ $# -gt 0 ]]; do
        case "$1" in
            -h|--help)
                echo "Usage: z [-cehlrtx] [pattern ...]"
                return 0
                ;;
            -c) opt_subdir=1; shift ;;
            -e) opt_echo=1; shift ;;
            -l) opt_list=1; shift ;;
            -r) sort_mode="rank"; shift ;;
            -t) sort_mode="time"; shift ;;
            -x) opt_remove=1; shift ;;
            --) shift; break ;;
            -*)
                echo "z: unknown option: $1" >&2
                return 1
                ;;
            *) break ;;
        esac
    done

    if (( opt_remove )); then
        _z_update "$PWD" remove
        return 0
    fi

    [[ -f "$datafile" ]] || return 0
    (( $# == 0 )) && opt_list=1

    local now="${EPOCHSECONDS:-$(date +%s)}"
    local prefix=""
    (( opt_subdir )) && prefix="${PWD%/}/"

    local query="${*}"
    local result
    result=$(awk -v q="$query" -v now="$now" -v mode="$sort_mode" -v list="$opt_list" -v prefix="$prefix" -F'|' '
        function score(r, t,    dx) {
            if (mode == "rank") return r
            if (mode == "time") return t - now
            dx = now - t
            if (dx < 3600)   return r * 4
            if (dx < 86400)  return r * 2
            if (dx < 604800) return r / 2
            return r / 4
        }
        function matches(str, n, toks, icase,    i, s, t) {
            s = icase ? tolower(str) : str
            for (i = 1; i <= n; i++) {
                t = icase ? tolower(toks[i]) : toks[i]
                if (index(s, t) == 0) return 0
            }
            return 1
        }
        BEGIN {
            ntoks = split(q, toks, /[ \t]+/)
        }
        NF >= 3 && $1 != "" {
            if (prefix != "" && substr($1, 1, length(prefix)) != prefix) next
            dirs[++n] = $1
            ranks[n] = $2 + 0
            times[n] = $3 + 0
        }
        END {
            for (pass = 0; pass <= 1; pass++) {
                found = 0
                for (i = 1; i <= n; i++) {
                    if (ntoks == 0 || matches(dirs[i], ntoks, toks, pass)) {
                        sc = score(ranks[i], times[i])
                        printf "%.4f\t%s\n", sc, dirs[i]
                        found = 1
                    }
                }
                if (found) break
            }
        }
    ' "$datafile" | sort -rn)

    [[ -z "$result" ]] && return 1

    if (( opt_list )); then
        printf '%s\n' "$result" | awk -F'\t' '{ printf "%-10s %s\n", $1, $2 }'
        return 0
    fi

    local line target=""
    while IFS=$'\t' read -r _ line; do
        if [[ -d "$line" ]]; then
            target="$line"
            break
        fi
    done <<< "$result"

    [[ -z "$target" ]] && return 1

    if (( opt_echo )); then
        printf '%s\n' "$target"
    else
        builtin cd -- "$target"
    fi
}
