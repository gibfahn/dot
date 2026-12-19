# Helper functions for the cleanup scripts, which remove things that older versions of the dotfiles
# created, so that every machine `up` runs on stays cruft-free.
# Every function is a no-op once its work is done, so the scripts are safe to re-run.
# Functions set `work_done=true` if they changed anything.

# Move a file or directory to its new location.
# If both exist, merge the old one into the new one (old wins, as it's the one that was in use),
# then delete the old one.
# With --replace, each top-level entry of an old directory replaces the same-named entry in the new
# one wholesale rather than being merged file by file. Use this for dirs whose contents must stay
# consistent with each other, e.g. rustup toolchains (tracked by per-component manifests) or
# ~/.cargo/bin (tracked by .crates.toml). Merging those leaves untracked files that later installs
# conflict with. Entries only in the new dir are kept.
# Usage: cleanup::migrate [--replace] <old_path> <new_path>
cleanup::migrate() {
  local replace=
  if [[ $1 == --replace ]]; then
    replace=true
    shift
  fi
  local old=$1 new=$2 entry
  [[ -e $old || -L $old ]] || return 0
  work_done=true

  # If new is a symlink (e.g. to the shared volume), move into its target.
  new=${new:A}
  # An empty dir has nothing to merge.
  [[ -d $new && -z $(ls -A $new) ]] && rmdir $new

  if [[ ! -e $new ]]; then
    mkdir -p ${new:h}
    # Same filesystem: rename is instant. Otherwise fall through to copy and delete, as mv doesn't
    # cope with read-only directories (e.g. the Go module cache).
    if [[ $(stat -f %d $old) == $(stat -f %d ${new:h}) ]]; then
      mv $old $new
      return 0
    fi
  fi

  if [[ -d $old ]]; then
    if [[ -n $replace ]]; then
      for entry in $old/*(DN); do
        entry=$new/${entry:t}
        [[ -e $entry || -L $entry ]] || continue
        chmod -R u+w $entry
        rm -rf $entry
      done
    fi
    # ditto merges like `rsync -a`, but also keeps APFS transparent compression (rsync would write
    # e.g. Xcode DeviceSupport out at ~3x its size on disk).
    ditto $old $new
    chmod -R u+w $old
    rm -rf $old
  else
    # Files (e.g. REPL history): append the old contents so nothing is lost.
    cat $old >>$new
    rm -f $old
  fi
}

# Delete files or directories that are no longer used.
# Usage: cleanup::remove <path>...
cleanup::remove() {
  local p
  for p in "$@"; do
    [[ -e $p || -L $p ]] || continue
    work_done=true
    chmod -R u+w $p
    rm -rf $p
  done
}

# Remove the links `up link` created for files that have since been deleted or moved in a dotfiles
# repo, then remove any parent directories that are now empty.
# Uses the repo's git history, so any file you remove from the repo is cleaned up automatically.
# Usage: cleanup::remove_dead_links <repo_dir> (dotfiles are in <repo_dir>/dotfiles)
cleanup::remove_dead_links() {
  local repo_dir=$1 rel_path link target dir
  local dotfiles_dir=${repo_dir:A}/dotfiles

  {
    git -C $repo_dir log --no-renames --diff-filter=D --name-only --format= -- dotfiles
    # Also uncommitted deletions.
    git -C $repo_dir diff HEAD --no-renames --diff-filter=D --name-only -- dotfiles
  } \
    | sort -u \
    | while IFS= read -r rel_path; do
      link=$HOME/${rel_path#dotfiles/}
      # Only touch broken links that point into this repo.
      [[ -L $link && ! -e $link ]] || continue
      target=$(readlink $link)
      [[ ${target:A} == $dotfiles_dir/* ]] || continue

      work_done=true
      rm $link

      dir=${link:h}
      while [[ $dir != $HOME && -d $dir ]] && rmdir $dir 2>/dev/null; do
        dir=${dir:h}
      done
    done
}

# Uninstall Homebrew formulae (or casks with --cask) that were removed from the Brewfiles.
# Formulae are only uninstalled if installed on request and not required by any other installed
# formula. Tap-qualified formula names (e.g. apple/gib/pkl-lsp) only match if installed from that
# tap.
# Usage: cleanup::brew_uninstall [--cask] <name>...
cleanup::brew_uninstall() {
  local is_cask=
  if [[ ${1:-} == --cask ]]; then
    is_cask=true
    shift
  fi

  local brew_bin=${commands[brew]:-}
  if [[ -z $brew_bin && -x /opt/homebrew/bin/brew ]]; then
    brew_bin=/opt/homebrew/bin/brew
  fi
  [[ -x $brew_bin ]] || return 0

  local brew_prefix=${brew_bin:h:h}
  local pkg name tap installed=() receipts=()
  if [[ -n $is_cask ]]; then
    for pkg in "$@"; do
      name=${pkg:t}
      # Ignore symlinks (Homebrew creates those for renamed casks).
      [[ -d $brew_prefix/Caskroom/$name && ! -L $brew_prefix/Caskroom/$name ]] || continue
      installed+=($name)
    done
    (( ${#installed} )) || return 0
    work_done=true
    HOMEBREW_NO_AUTO_UPDATE=1 HOMEBREW_NO_INSTALL_CLEANUP=1 HOMEBREW_NO_ASK=1 \
      $brew_bin uninstall --cask $installed
  else
    for pkg in "$@"; do
      name=${pkg:t}
      [[ -d $brew_prefix/Cellar/$name && ! -L $brew_prefix/Cellar/$name ]] || continue
      receipts=($brew_prefix/Cellar/$name/*/INSTALL_RECEIPT.json(N))
      (( ${#receipts} )) || continue
      # Only uninstall formulae installed on request, not transitive dependencies.
      grep -q '"installed_on_request": *true' $receipts || continue
      if [[ $pkg == */*/* ]]; then
        tap=${pkg:h}
        grep -q "\"tap\": *\"$tap\"" $receipts || continue
      fi
      # Skip if another installed formula depends on it.
      [[ -z $(HOMEBREW_NO_AUTO_UPDATE=1 $brew_bin uses --installed $name 2>/dev/null || true) ]] || continue
      installed+=($name)
    done
    (( ${#installed} )) || return 0
    work_done=true
    HOMEBREW_NO_AUTO_UPDATE=1 HOMEBREW_NO_INSTALL_CLEANUP=1 HOMEBREW_NO_ASK=1 \
      $brew_bin uninstall --formula $installed
  fi
}
