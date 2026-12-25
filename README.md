# dotfiles

Shell, git and tool configs for Windows and Termux. The Neovim config is its
own repo, [config_nvim](https://github.com/YKPAIHELIb/config_nvim); both
setups clone it.

| Folder | What | Used on |
|---|---|---|
| `git/` | shared settings, aliases, personal identity | both |
| `ripgrep/` | `rg` defaults | both |
| `powershell/` | profile: posh-git, fzf keys, codediff wrappers | Windows |
| `bash/` | bashrc and inputrc with the same keys and wrappers | Termux |
| `vsvim/` | VsVim settings for Visual Studio | Windows |
| `bin/` | `git branch-prune` and other commands, put on PATH by setup | both |
| `termux/` | JetBrainsMono Nerd Font for the Termux terminal | Termux |
| `setup/` | one setup script per platform | |

The configs are linked, not copied, so edits on the machine land in this repo:
the PowerShell profile dot-sources `powershell/profile.ps1`, `~/.gitconfig`
includes `git/gitconfig`, `~/vsvimrc` sources `vsvim/vsvimrc`, and on Termux
`~/.bashrc` and `~/.inputrc` are symlinks.

## Git identity

`git/gitconfig` switches to the personal identity (`git/personal.gitconfig`)
in any clone whose remote is one of my GitHub repos, and gives each such repo
its own GitHub sign-in. Everything else uses the `[user]` in `~/.gitconfig`.
The first push from a personal repo asks to sign in: pick the personal
account.

## git branch-prune

Deletes local branches whose server branch is gone. It opens the list in the
git editor, sorted by how sure it is that each branch's work landed:

1. commits on the default branch
2. PR merged, and the local tip is in the PR
3. changes already on the default branch (squash merges)
4. PR merged, but local commits after it (commented out)
5. PR closed without merging (commented out)
6. not proven merged (commented out)

Uncommented lines are deleted with `git branch -D` on save; an empty list
deletes nothing. Branches checked out in a worktree are never listed. PR state
comes from `gh`, for GitHub repos only.

## Windows

Prerequisite: Visual Studio (any edition, or its Build Tools) with the
"MSVC ... C++ x64/x86 build tools" component, e.g. from the "Desktop
development with C++" workload. Rust and tree-sitter-cli (which nvim-treesitter
uses to build parsers) need a C compiler. Without it the setup skips those two
and says so; re-run it after installing Visual Studio.

1. Install git and clone this repo to `~\dotfiles`:
   ```
   winget install --id Git.Git --exact --source winget
   git clone https://github.com/YKPAIHELIb/dotfiles $HOME\dotfiles
   ```
2. Run the setup from the built-in Windows PowerShell. It installs whatever
   is missing, PowerShell 7 included, then the PowerShell 7 modules, the nvim
   config and the links; safe to re-run:
   ```
   powershell -ExecutionPolicy Bypass -File $HOME\dotfiles\setup\windows.ps1
   ```
3. Then by hand:
   - [ ] Windows Terminal: Settings → Defaults → Appearance → Font face
         `JetBrainsMono Nerd Font`.
   - [ ] Windows Terminal: make PowerShell 7 the default profile.
   - [ ] Windows Terminal: free Alt+Enter (fullscreen by default) for Neovim's
         code actions. In `settings.json`, add to `keybindings`:
         `{ "id": null, "keys": "alt+enter" }`.
   - [ ] `~\.gitconfig`: set `[user]` (name, email) above the `[include]`.
   - [ ] `gh auth login`.
   - [ ] Rust: `rustup default stable`, then
         `rustup component add rust-analyzer`.
   - [ ] Machine-only profile lines (work scripts, local app aliases) go in
         the PowerShell profile around the dotfiles line.

## Termux

1. Upgrade the preinstalled packages, then install git and clone this repo.
   Termux doesn't support partial upgrades: a package installed onto an
   un-upgraded system can need newer libraries than the ones present.
   ```
   pkg upgrade -y
   pkg install git
   git clone https://github.com/YKPAIHELIb/dotfiles ~/dotfiles
   ```
2. Run the setup (packages, font, nvim config, git config, shell links):
   ```
   bash ~/dotfiles/setup/termux.sh
   ```
3. Then by hand:
   - [ ] Install the Termux:API Android app from the same source as Termux
         (F-Droid or GitHub); Neovim's clipboard needs it.
   - [ ] Restart Termux.
