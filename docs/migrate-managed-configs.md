# Migrate legacy configuration links to managed files

Do this **before switching to the managed-configs revision**, on each machine.
The checkout and the current home may contain private, ignored or locally
modified files that are not in Git. Do not run a blind `chezmoi update` or
`git add -A` during migration.

1. Close Neovim, Vim and Hammerspoon. Review `chezmoi status`, `chezmoi diff`
   and the source repository's `git status` / `git diff`. Commit intended public
   changes separately; keep secrets out of the public repository.
2. Back up the actual contents of the old configuration directories and files
   to a private location outside the repository. For Unix, inspect links first:
   `ls -ld ~/.config/nvim ~/.hammerspoon ~/.vim ~/.vim/config ~/.vim/vimrc ~/.sops.yaml`.
   Copy the contents of any linked directory (not only the top-level link).
   Include local lockfiles, private DB connection overlays, and generated colors.
   Preserve nested symlinks and their targets as appropriate. On Windows, back up
   the AppData Neovim directory contents before changing its existing link.
3. Only remove a legacy link after confirming its target is the old repository
   path and the backup is complete. On Unix use `unlink` for the link itself.
   Do not recursively delete a directory or remove an unrelated user link.
   In an existing real `~/.vim` directory leave `plugged/`, `undo/`, `colors/`
   and other runtime data untouched. The old `~/.vim/dashboard` link may be
   removed after verifying that it points to the repository's `assets/dashboard/`;
   leave real directories and unrelated links untouched.
4. Switch the repository to the new revision without applying it automatically.
   Inspect `chezmoi diff`, then apply only the intended targets.
   For example on macOS:

   ```sh
   chezmoi apply --exclude=scripts ~/.config/nvim ~/.vim ~/.hammerspoon ~/.sops.yaml ~/.local/share/dotfiles/assets
   ```

   Linux omits Hammerspoon. Windows applies the canonical `~/.config/nvim`
   before the AppData Neovim alias; do not remove a real AppData directory.
   Existing Windows symlink privileges are still required.
5. Compare the new files with the backup. Restore intentional local changes and
   private overlays to the actual runtime paths (never blindly into the Git
   source). Reapply the private secrets repository's overlay if needed, after
   confirming it writes to the actual Neovim configuration. Reapply Tinty if
   necessary. Restore local plugin data only if missing. Review lockfile changes
   before using `chezmoi re-add ~/.config/nvim/lazy-lock.json`.
6. Verify `chezmoi status`, `chezmoi diff`, Neovim `:checkhealth`, Vim startup,
   Hammerspoon reload and SOPS rules. Run the xxh build and refresh packages
   only after the new local profile is confirmed.

The old backup is intentionally retained. No automatic deletion or migration
script is added. On Windows, the remaining AppData link points to a managed
home directory rather than a Git checkout, keeping one canonical source.
