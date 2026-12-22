#!/bin/bash

required_tools=("curl" "git" "nvim" "tmux" "rg" "fzf" "keepassxc-cli" "jq")
optional_tools=("zsh" "wget" "pandoc" "magick" "rsvg-convert" "mmdc" "lualatex")

for tool in "${required_tools[@]}"; do
  if ! command -v "$tool" &> /dev/null; then
    echo "$tool is not installed"
    TOOL_MISSING=true
  else
    echo "$tool : OK"
  fi
done
[[ -v TOOL_MISSING ]] && exit 1

for tool in "${optional_tools[@]}"; do
  if ! command -v "$tool" &> /dev/null; then
    echo "$tool : not found (optional, skipping dependent setup)"
  else
    echo "$tool : OK"
  fi
done

DOTFILES_DIR="$(realpath "${BASH_SOURCE[0]}" |xargs dirname)"

########### LOCAL CONFIG ##################
if [ ! -f "$HOME/.dotfiles.local" ]; then
  cp "$DOTFILES_DIR/local.example.sh" "$HOME/.dotfiles.local"
  echo "Created ~/.dotfiles.local from example — edit it to enable machine-specific features"
fi

########### ZSH ##################
if [ ! -d "$HOME/bin" ]; then
  mkdir "$HOME/bin"
fi

if command -v zsh > /dev/null 2>&1; then
  if [ ! -d "$HOME/.oh-my-zsh" ]; then
    if command -v wget > /dev/null 2>&1; then
      sh -c "$(wget -O- https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)"
    else
      sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)"
    fi
  fi

  if [ -f "$HOME/.zshrc" ]; then
    mv $HOME/.zshrc $HOME/.zshrc.backup
  fi
  ln -s $DOTFILES_DIR/zsh/dotzshrc $HOME/.zshrc
else
  echo "zsh not found — skipping oh-my-zsh and .zshrc setup"
fi


########### TMUX ##################
if [ ! -d "$HOME/.tmux/plugins/tpm" ]; then
  git clone https://github.com/tmux-plugins/tpm ~/.tmux/plugins/tpm
fi

if [ -f "$HOME/.tmux.conf" ]; then
    mv $HOME/.tmux.conf $HOME/.tmux.conf.backup
fi

ln -s $DOTFILES_DIR/tmux/tmux.conf $HOME/.tmux.conf

########## NEOVIM ##########
# render-markdown wraps table cells using extmark features added in 0.11.
nvim_version="$(nvim --version | head -1 | grep -oE '[0-9]+\.[0-9]+\.[0-9]+')"
if [ "$(printf '%s\n0.11.0\n' "$nvim_version" | sort -V | head -1)" != "0.11.0" ]; then
  echo "nvim $nvim_version : markdown table wrapping needs >= 0.11"
fi

########## GIT ##########
{ [ -e "$HOME/.gitconfig" ] || [ -L "$HOME/.gitconfig" ]; } && mv "$HOME/.gitconfig" "$HOME/.gitconfig.backup"
ln -s "$DOTFILES_DIR/git/gitconfig" "$HOME/.gitconfig"
mkdir -p "$HOME/.config/git"
ln -sfn "$DOTFILES_DIR/git/ignore" "$HOME/.config/git/ignore"

########## SCRIPTS ##########
mkdir -p "$HOME/.local/bin"
ln -sfn "$DOTFILES_DIR/scripts/md2rm" "$HOME/.local/bin/md2rm"

########## OPENCODE ##########
mkdir -p "$HOME/.config/opencode/themes"
for f in opencode.jsonc tui.json; do
  { [ -e "$HOME/.config/opencode/$f" ] || [ -L "$HOME/.config/opencode/$f" ]; } && mv "$HOME/.config/opencode/$f" "$HOME/.config/opencode/$f.backup"
  ln -s "$DOTFILES_DIR/opencode/$f" "$HOME/.config/opencode/$f"
done
for t in "$DOTFILES_DIR"/opencode/themes/*.json; do
  [ -e "$t" ] || continue
  ln -sfn "$t" "$HOME/.config/opencode/themes/$(basename "$t")"
done

########## CLAUDE CODE ##########
mkdir -p "$HOME/.claude"
for f in CLAUDE.md settings.json statusline-command.sh; do
  { [ -e "$HOME/.claude/$f" ] || [ -L "$HOME/.claude/$f" ]; } && mv "$HOME/.claude/$f" "$HOME/.claude/$f.backup"
  ln -s "$DOTFILES_DIR/claude/$f" "$HOME/.claude/$f"
done
# User-level custom slash commands (available in every session)
{ [ -e "$HOME/.claude/commands" ] || [ -L "$HOME/.claude/commands" ]; } && mv "$HOME/.claude/commands" "$HOME/.claude/commands.backup"
ln -s "$DOTFILES_DIR/claude/commands" "$HOME/.claude/commands"
# Hook scripts referenced from settings.json
{ [ -e "$HOME/.claude/hooks" ] || [ -L "$HOME/.claude/hooks" ]; } && mv "$HOME/.claude/hooks" "$HOME/.claude/hooks.backup"
ln -s "$DOTFILES_DIR/claude/hooks" "$HOME/.claude/hooks"

# User-level skills, linked one by one: ~/.claude/skills also holds skills from other sources.
# WORK_DOTFILES_DIR is a private repo for anything naming an employer, colleagues,
# internal hosts or ticket keys - none of that belongs in this public repo.
mkdir -p "$HOME/.claude/skills"
WORK_DOTFILES_DIR="${WORK_DOTFILES_DIR:-$HOME/dotfiles-work}"
for skills_dir in "$DOTFILES_DIR/claude/skills" "$WORK_DOTFILES_DIR/claude/skills"; do
  [ -d "$skills_dir" ] || continue
  for d in "$skills_dir"/*/; do
    [ -d "$d" ] || continue
    ln -sfn "${d%/}" "$HOME/.claude/skills/$(basename "$d")"
  done
done

########## CODEX ##########
# Only hooks.json: config.toml is rewritten by Codex and holds machine-specific state.
# Its hook commands reuse the scripts in ~/.claude/hooks; approve them in Codex with /hooks.
mkdir -p "$HOME/.codex"
{ [ -e "$HOME/.codex/hooks.json" ] || [ -L "$HOME/.codex/hooks.json" ]; } && mv "$HOME/.codex/hooks.json" "$HOME/.codex/hooks.json.backup"
ln -s "$DOTFILES_DIR/codex/hooks.json" "$HOME/.codex/hooks.json"
