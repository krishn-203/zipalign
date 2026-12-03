#!/data/data/com.termux/files/usr/bin/bash
#
#   Remove the zipalign package and the repository entry.
#
#   bash remove.sh
#
set -eu

PREFIX="${PREFIX:-/data/data/com.termux/files/usr}"
LIST="$PREFIX/etc/apt/sources.list.d/zipalign.list"
KEYRING="$PREFIX/etc/apt/trusted.gpg.d/zipalign.gpg"

if [ -t 1 ] && [ "${TERM:-dumb}" != "dumb" ]; then
    G=$'\033[38;5;46m'; B=$'\033[1;38;5;46m'; D=$'\033[38;5;28m'; X=$'\033[0m'
else
    G=; B=; D=; X=
fi

say() { printf '  %s✓%s %s\n' "$G" "$X" "$*"; }

printf '\n  %s▸%s zipalign  %s· cleanup%s\n\n' "$G" "$X" "$D" "$X"

if dpkg -s zipalign >/dev/null 2>&1; then
    say "removing the zipalign package"
    apt-get remove -y zipalign || say "package removal reported an error - run: apt remove zipalign"
else
    say "zipalign package is not installed"
fi

if [ -f "$LIST" ]; then
    rm -f "$LIST"
    say "repository entry removed"
else
    say "repository entry was not present"
fi

rm -f "$KEYRING"

if command -v apt-get >/dev/null 2>&1; then
    apt-get update >/dev/null 2>&1 || true
fi

printf '\n  %sdone%s\n\n' "$G" "$X"
