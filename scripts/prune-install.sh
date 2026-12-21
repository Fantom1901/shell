#!/usr/bin/env bash
#
# prune-install.sh MANIFEST - removes what an earlier install left behind.
#
# `cmake --install` writes files but never deletes them, so a file the shell no longer has stays
# installed. QML finds it all the same: a services/Colours.qml left over from before Colours moved
# into the plugin shadows the plugin's own Colours for every file that imports qs.services, and
# the shell comes up with half its colours undefined. Files an older caelestia-shell package put
# there are the same problem.
#
# Given the install_manifest.txt of the install that just ran, this deletes every file under the
# shell's two install directories - the Quickshell config and the Caelestia QML module - that the
# install did not write, then the directories that leaves empty. Nothing outside those two is
# touched. Run as the user the install ran as (root, through sudo or pkexec).

set -euo pipefail

manifest="${1:-}"
if [[ ! -f "$manifest" ]]; then
    echo "prune-install: no install manifest at '$manifest'" >&2
    exit 1
fi

# The install directories, read off the manifest rather than guessed: the one holding shell.qml,
# and the one holding the Caelestia module's qmldir
qsconf=$(grep -m1 '/shell\.qml$' "$manifest" | xargs -r dirname)
qmlmod=$(grep -m1 '/Caelestia/qmldir$' "$manifest" | xargs -r dirname)

# A manifest this short is not a full install of the shell; pruning against it would empty
# the install, so refuse
if [[ -z "$qsconf" || -z "$qmlmod" || $(wc -l <"$manifest") -lt 100 ]]; then
    echo "prune-install: $manifest does not look like a full install of the shell; not pruning" >&2
    exit 1
fi

removed=0
for dir in "$qsconf" "$qmlmod"; do
    [[ -d "$dir" ]] || continue
    while IFS= read -r -d '' file; do
        if ! grep -qxF -- "$file" "$manifest"; then
            rm -f -- "$file"
            removed=$((removed + 1))
        fi
    done < <(find "$dir" \( -type f -o -type l \) -print0)
    find "$dir" -mindepth 1 -type d -empty -delete
done

echo "prune-install: removed $removed file(s) the shell no longer installs"
