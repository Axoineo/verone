#!/usr/bin/env bash
# M2-02 repair: projects interrupted during the first downloads cannot be checked out.
# Deletes the named projects (worktree, project and object stores), fetches them again
# one at a time, then runs the full sync and patch script. Logs to ~/m2-02-repair.log.
set -uo pipefail
cd "$HOME/lineage" && . "$HOME/.profile"
names=("$@")
paths=()
for name in "${names[@]}"; do
  path=$(repo list -r "^${name}\$" 2>/dev/null | awk -F' : ' '{print $1}' | head -1)
  [ -n "$path" ] || { echo "no path for $name"; continue; }
  rm -rf "$path" ".repo/projects/$path.git" ".repo/project-objects/$name.git"
  echo "removed $name ($path)"; paths+=("$path")
done
for attempt in 1 2 3; do
  repo sync -c -j1 --no-tags --no-clone-bundle --force-sync "${paths[@]}" && { echo "REPAIR-FETCHED"; break; }
  echo "repair attempt $attempt failed; waiting 2 minutes"; sleep 120
done
mv "$HOME/m2-02.log" "$HOME/m2-02-third-try.log" 2>/dev/null
exec "$HOME/sync-lineage-redroid.sh" > "$HOME/m2-02.log" 2>&1
