
# 1. SYSTEM ENVIRONMENT & HOMEBREW

# Remove duplicate PATH entries
typeset -U path PATH

# Set locale to UTF-8 for proper Unicode/Nerd Font rendering in tmux
export LC_ALL=en_US.UTF-8
export LANG=en_US.UTF-8
export LC_CTYPE=en_US.UTF-8

export PATH="/Users/shivrajtimilsena/.antigravity-ide/antigravity-ide/bin:$PATH"
export EDITOR="code --wait"


# 2. AUTO-COMPLETION & SUGGESTIONS

# Load the native Zsh completion system for standard Tab-lists
fpath=(/opt/homebrew/share/zsh-completions $fpath)
autoload -Uz compinit && compinit -i

# Menu-driven completion: auto-complete if 1 match, show menu if multiple
zstyle ':completion:*' menu select=1

# Better fuzzy matching: case-insensitive + partial paths (a/m → aiml)
zstyle ':completion:*' matcher-list \
  'm:{a-zA-Z}={A-Za-z}' \
  'r:|[._-]=* r:|=*' \
  'l:|=* r:|=*'

# Prioritize local directories for `cd`
zstyle ':completion:*:*:cd:*' tag-order local-directories directory-stack path-directories

# zsh-autosuggestions — Real-time command suggestions as you type
source /opt/homebrew/share/zsh-autosuggestions/zsh-autosuggestions.zsh

# Strategy: only suggest from history (faster, smarter)
export ZSH_AUTOSUGGEST_STRATEGY=(history)

# Keep Tab available for native Zsh completion of commands, directories, and files.
bindkey '^I' expand-or-complete

# Make suggestions subtle (dark gray, not distracting)
export ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE='fg=8'

# Don't clear suggestion when backspacing (better UX)
export ZSH_AUTOSUGGEST_CLEAR_ON_EDIT=0

# 3. HISTORY CONFIGURATION

HISTFILE=~/.zsh_history
HISTSIZE=5000
SAVEHIST=5000
setopt SHARE_HISTORY       # Share commands across all Ghostty windows
setopt APPEND_HISTORY      # Append instead of overwrite
setopt INC_APPEND_HISTORY  # Save instantly


# 4. LIGHTWEIGHT ALIASES
alias agy='antigravity-ide'
alias cl='clear; printf "\033[3J"; tmux clear-history 2>/dev/null; printf "\033[H\033[2J\033[3J"'
alias ls="ls -G"          # Colorful directory listings on macOS
alias ll="ls -alG"        # Complete list including hidden files
alias rmf="rm -rf"        # Force remove any file or folder (empty or non-empty)
alias md="mkdir -p"        # Create a new folder (and any missing parent folders)
mdc() { mkdir -p "$1" && cd "$1"; } # Create a new folder and instantly enter it

#git
alias g="git"
alias gs="git status"
alias ga="git add"
alias gc="git commit -m"
alias gp="git push origin HEAD"
alias gcl="git clone"
#cd
alias ..="cd .."
alias ho="cd ~"          # Go to home directory
alias pr="cd ~/Projects"  # Go to Projects directory
alias co="cd ~/Coding"  # Go to Coding directory
alias le="cd ~/Learning"  # Go to Learning directory
alias docs="cd ~/Documents"  # Go to Documents directory
alias dl="cd ~/Downloads"  # Go to Downloads directory
alias dot="cd ~/dotfiles"  # Go to dotfile directory
# 5. PYTHON VIRTUAL ENVIRONMENTS

# Create a new environment with a custom name
env() { python3 -m venv "$1"; }

# Activate a specific environment by name
act() { source "$1/bin/activate"; }

# Deactivate the current environment
alias dec="deactivate"


# 6. THE PROMPT ENGINE (Starship)

# This stays idle safely until you install Starship next
if command -v starship &> /dev/null; then
    eval "$(starship init zsh)"
fi


export VIRTUAL_ENV_DISABLE_PROMPT=1



#agent harness
alias oc='opencode'


#zoxide
eval "$(zoxide init zsh)"
export PATH="$HOME/.npm-global/bin:/usr/local/share/npm/bin:/usr/local/bin:$PATH"



# Herd injected PHP 8.4 configuration.
export HERD_PHP_84_INI_SCAN_DIR="/Users/shivrajtimilsena/Library/Application Support/Herd/config/php/84"


# Herd injected NVM configuration
export NVM_DIR="/Users/shivrajtimilsena/Library/Application Support/Herd/config/nvm"
[ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"  # This loads nvm

[[ -f "/Applications/Herd.app/Contents/Resources/config/shell/zshrc.zsh" ]] && builtin source "/Applications/Herd.app/Contents/Resources/config/shell/zshrc.zsh"

# Herd injected PHP binary.
export PATH="/Users/shivrajtimilsena/Library/Application Support/Herd/bin":$PATH

# 7. SSH INDICATOR
# - tmux window renamed to "ssh <ip>" while ssh'd (visible in bottom status bar)
# - the "ssh <ip> ❯" prompt itself is rendered by starship's custom.ssh_ip
#   module (starship.toml), which reads $SSH_CONNECTION on the REMOTE side.
ssh() {
  local dest="" arg skip_next=0
  for arg in "$@"; do
    if (( skip_next )); then skip_next=0; continue; fi
    case "$arg" in
      --) continue ;;
      --*) continue ;;
      -[bcDEeFIiJLlmOopQRSWw])
        skip_next=1; continue ;;
      -*) continue ;;
      *)
        # first non-flag arg is the destination (user@host or IP)
        if [[ -z "$dest" ]]; then
          dest="${arg##*@}"
        fi
        ;;
    esac
  done
  # Fallback: last arg if parsing found nothing (e.g. only flags + host)
  if [[ -z "$dest" ]]; then
    for arg in "$@"; do
      [[ "$arg" == -* ]] || dest="${arg##*@}"
    done
  fi

  local old_tmux_name=""
  if [[ -n "$dest" ]]; then
    # Terminal title (visible only if titlebar/tab bar shows titles)
    printf '\033]0;ssh %s\007' "$dest"
    printf '\033]30;ssh %s\007' "$dest"
    if [[ -n "$TMUX" ]] && command -v tmux &>/dev/null; then
      old_tmux_name="$(tmux display-message -p '#W' 2>/dev/null)"
      tmux rename-window "ssh $dest" 2>/dev/null
    fi
  fi

  command ssh "$@"
  local ret=$?

  # Restore on exit / disconnect
  if [[ -n "$dest" ]]; then
    if [[ -n "$TMUX" ]] && command -v tmux &>/dev/null; then
      if [[ -n "$old_tmux_name" ]]; then
        tmux rename-window "$old_tmux_name" 2>/dev/null
      fi
      printf '\033]0;%s\007' "${old_tmux_name:-zsh}"
    else
      printf '\033]0;%s\007' "%m:%~"
    fi
  fi
  return $ret
}

# Added by Antigravity IDE
export PATH="/Users/shivrajtimilsena/.antigravity-ide/antigravity-ide/bin:$PATH"

# Added by LM Studio CLI (lms)
export PATH="$PATH:/Users/shivrajtimilsena/.lmstudio/bin"
# End of LM Studio CLI section



# Herd injected PHP 8.6 configuration.
export HERD_PHP_86_INI_SCAN_DIR="/Users/shivrajtimilsena/Library/Application Support/Herd/config/php/86"


# Herd injected PHP 8.2 configuration.
export HERD_PHP_82_INI_SCAN_DIR="/Users/shivrajtimilsena/Library/Application Support/Herd/config/php/82"
export PATH="$HOME/Library/Application Support/Herd/bin:$PATH"
