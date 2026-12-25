#!/usr/bin/env bash
# Termux setup. Needs git to clone this repo first:
#   pkg upgrade -y && pkg install git
# Safe to re-run.
set -e

DOTFILES="$(cd "$(dirname "$0")/.." && pwd)"

# packages
pkg update -y && pkg upgrade -y
pkg install -y git gh neovim ripgrep fzf bat git-delta lazygit clang make unzip \
  termux-api curl wget file bash-completion \
  rust rust-analyzer lua-language-server

# JetBrainsMono Nerd Font
mkdir -p ~/.termux
cp "$DOTFILES/termux/JetBrainsMonoNerdFont-Medium.ttf" ~/.termux/font.ttf
termux-reload-settings

# neovim config
if [ ! -d ~/.config/nvim ]; then
  git clone https://github.com/YKPAIHELIb/config_nvim ~/.config/nvim
fi

# git: personal identity everywhere, then the shared settings. One GitHub
# account here, so one stored sign-in per host serves every repo.
cat > ~/.gitconfig <<EOF
[include]
	path = $DOTFILES/git/personal.gitconfig
	path = $DOTFILES/git/gitconfig
[credential]
	helper = store
	useHttpPath = false
EOF

# scripts sourced by bashrc: posh-git-sh prompt and git completion
curl -fsSL https://raw.githubusercontent.com/lyze/posh-git-sh/master/git-prompt.sh -o ~/.git-prompt.sh
curl -fsSL https://raw.githubusercontent.com/git/git/master/contrib/completion/git-completion.bash -o ~/.git-completion.bash

# shell dotfiles
ln -sf "$DOTFILES/bash/bashrc" ~/.bashrc
ln -sf "$DOTFILES/bash/inputrc" ~/.inputrc

echo "Termux setup completed! Restart Termux to load the new shell settings."
