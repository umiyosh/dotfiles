#!/usr/bin/env bash
set -xe

function deployDotfiles() {
  DOT_FILES=( .tigrc .ideavimrc .agignore .zshrc .zshrc.selector \
              .zshrc.alias .zshrc.linux .zshrc.osx .zshenv \
              .gitconfig .gitignore \
              .tmux.conf .perltidyrc .mackup.cfg \
              .zprofile .direnvrc
             )
  DOT_DIRS=(.zsh .vim .selector )

  # dotfiles
  for file in "${DOT_FILES[@]}"
  do
    if [[ ! -e $HOME/$file ]] && [[ ! -L $HOME/$file ]]; then
      ln -s "$HOME/dotfiles/$file" "$HOME/$file"
    fi
  done

  # dotdirs
  for directory in "${DOT_DIRS[@]}"
  do
    if [[ ! -d $HOME/${directory}/ ]]; then
     ln -s "$HOME/dotfiles/${directory}" "$HOME/${directory}"
    fi
  done

# TODO : ^-- SC2086 (info): Double quote to prevent globbing and word splitting.
 NVIM_CONFIG_DIR="$HOME/.config/nvim"
 if [[ ! -d "$NVIM_CONFIG_DIR" ]]; then
   mkdir -p "$NVIM_CONFIG_DIR"
 fi
 if [[ ! -L "$NVIM_CONFIG_DIR/init.lua" ]]; then
   ln -s "$HOME/dotfiles/init.lua" "$NVIM_CONFIG_DIR/init.lua"
 fi
 if [[ ! -L "$NVIM_CONFIG_DIR/lua" ]]; then
   ln -s "$HOME/dotfiles/lua" "$NVIM_CONFIG_DIR/lua"
 fi
 if [[ ! -L "$NVIM_CONFIG_DIR/ginit.vim" ]]; then
   ln -s "$HOME/dotfiles/ginit.vim" "$NVIM_CONFIG_DIR/ginit.vim"
 fi
}

function changeShell() {
  if [[ ! "$SHELL" =~ .+zsh$ ]]; then
    if [[ -z $CIRCLECI ]]; then
      if [[ ${OSTYPE} =~ "^darwin" ]]; then
        sudo which zsh |sudo tee -a /private/etc/shells
      fi
      chsh -s "$(command -v zsh)"
    fi
  fi
}

function deployLocalBin() {
  if [[ ! -d $HOME/local/bin ]]; then
    mkdir -p "$HOME/local/bin/"
    ln -s "$HOME/dotfiles/bin/git_diff_wrapper" "$HOME/local/bin/git_diff_wrapper"
    ln -s "$HOME/dotfiles/bin/php-xdebug" "$HOME/local/bin/php-xdebug"
  fi
}

function deploySnippets() {
  local target_dir
  target_dir="$(readlink "$HOME/.vim")/snippets"
  if [[ ! -e "$target_dir" ]]; then
    mkdir -p "$target_dir"
    git clone https://github.com/umiyosh/snippets.git "$target_dir"
  fi
}

function installZgen() {
  ## zgen
  local target_dir
  target_dir="$(readlink "$HOME/.zsh")/extention/zgen"
  if [[ ! -d "$target_dir" ]]; then
    mkdir -p "$target_dir"
    git clone https://github.com/tarjoilija/zgen.git "$target_dir"
  fi
}

function installFzf() {
  if ! hash fzf; then
    case "${OSTYPE}" in
    darwin*)
      brew install fzf
      ;;
    linux*)
      git clone --depth 1 https://github.com/junegunn/fzf.git ~/.fzf
      ~/.fzf/install --no-key-bindings --no-completion --no-update-rc
      ;;
    esac
  fi
}

function setupNeovimPlugins() {
  # Neovim with Lazy.nvim
  # Lazy.nvimのブートストラップとプラグインインストール
  if command -v nvim >/dev/null 2>&1; then
    echo "Installing Neovim plugins with Lazy.nvim..."
    nvim --headless "+Lazy! sync" +qa
  else
    echo "Neovim not found, skipping plugin installation"
  fi
}

function setupGhAliases() {
  if command -v gh >/dev/null 2>&1; then
    echo "Setting up GitHub CLI aliases..."
    gh alias set --clobber --shell openpr \
      'gh api "repos/{owner}/{repo}/commits/$1/pulls" --jq ".[0].number" | xargs -r gh pr view --web'
  fi
}

function installTmuxJump() {
  # prefix + j（.tmux.conf）が実行する tmux-jump のスクリプト。TPM を使わないので自分で入れる
  local target_dir="$HOME/.tmux/plugins/tmux-jump"
  if [[ ! -d "$target_dir" ]]; then
    git clone https://github.com/schasse/tmux-jump.git "$target_dir"
    git -C "$target_dir" checkout -q b547c5ec10fc33baa75953479892007e8eca34a0
  fi
}

function deployLaunchAgents() {
  # launchd の定期ジョブ（macOS のみ）。plist とラッパーは dotfiles からのリンクで置き、未登録なら登録する
  case "${OSTYPE}" in
  darwin*) ;;
  *) return 0 ;;
  esac
  local base="$HOME/Library/Application Support/vim-plug-update"
  mkdir -p "$base/bin" "$HOME/Library/LaunchAgents"
  ln -sfn "$HOME/dotfiles/launchd/vim-plug-update-wrapper.sh" "$base/bin/vim-plug-update-wrapper.sh"
  local label plist
  for label in ai.umiyosh.vim-plug-update ai.umiyosh.go-cache-trim; do
    plist="$HOME/Library/LaunchAgents/$label.plist"
    ln -sfn "$HOME/dotfiles/launchd/$label.plist" "$plist"
    if ! launchctl print "gui/$(id -u)/$label" >/dev/null 2>&1; then
      launchctl bootstrap "gui/$(id -u)" "$plist"
    fi
  done
}

function installTerminfo() {
  # tmux の中の Neovim が波線と下線の色を出せるよう、Smulx・Setulc を足した tmux-256color を入れる
  tic -x -o "$HOME/.terminfo" "$HOME/dotfiles/terminfo/tmux-256color.src"
}

: "install" && {
  deployDotfiles
  changeShell
  deployLocalBin
  deploySnippets
  installZgen
  installFzf
  setupNeovimPlugins
  installTmuxJump
  deployLaunchAgents
  installTerminfo
  setupGhAliases
}
