{{- /*
Shell configuration shared by ~/.bashrc and ~/.zshrc. Everything here must work in both shells.
Expects the usual chezmoi data plus "shell" ("bash" or "zsh").
*/ -}}
{{- $repos := "~/repos" -}}
{{- if eq .chezmoi.os "darwin" -}}
{{-   $repos = "~/Repos" -}}
{{- else if eq .chezmoi.os "windows" -}}
{{-   $repos = ternary "/c/Repos" "/r/dev" (eq .host.purpose "personal") -}}
{{- end -}}
{{- /* "Local" is capitalized wherever "Repos" is */ -}}
{{- $sandbox := printf "%s/%s/claude-code-sandbox" $repos (ternary "Local" "local" (hasSuffix "Repos" $repos)) -}}
###########################
## Environment Variables ##
###########################

# Prepends a directory to PATH only if it's not already present
prepend_path() {
  local dir="$1"
  if [[ -z "${dir}" ]]; then
    echo "Usage: prepend_path <directory>" >&2
    return 1
  fi

  case ":${PATH}:" in
    *:"${dir}":*)
      # already in PATH, do nothing
      ;;
    *)
      export PATH="${dir}:${PATH}"
      ;;
  esac
}

prepend_path "$HOME/.bun/bin"
prepend_path "$HOME/.local/bin"

# Aspire CLI
[[ -d "$HOME/.aspire/bin" ]] && prepend_path "$HOME/.aspire/bin"

export EDITOR="code --wait"


#############
## Aliases ##
#############

# Change directory
alias cdr="cd {{ $repos }}"
alias cdrs="cd {{ $sandbox }}"
alias cdch="cd '{{ .chezmoi.workingTree }}'"

# Claude Code
alias cls="cd {{ $sandbox }} && claude"
alias clch="cd '{{ .chezmoi.workingTree }}' && claude"

# Git: General
alias g="git"
alias gi="git init"

# Git: Add
alias ga="git add"
alias gaa="git add ."

# Git: Commit
alias gc="git commit"
alias gca="git commit -a"
alias gcm="git commit -m"
alias gcam="git commit -a -m"
alias gcA="git commit --amend"
alias gcAa="git commit --amend -a"
alias gcAm="git commit --amend -m"
alias gcAam="git commit --amend -a -m"

# Git: Status, diffs & logs
alias gs="git status"
alias gd="git diff"
alias gds="git diff --staged"
alias gl="git log"

# Git: Stash
alias gst="git stash"

# Git: Branch/checkout
alias gco="git checkout"
alias gcob="git checkout -b"
alias gbc="git checkout"
alias gbn="git checkout -b"
alias gbR="git branch -m"

# Git: Merge
alias gM="git merge"
alias gMa="git merge --abort"

# Git: Reset
alias gg="git reset"
alias ggh="git reset --hard"
alias ggm="git reset --mixed"
alias ggs="git reset --soft"

# Git: Rebase
alias gR="git rebase"
alias gRa="git rebase --abort"
alias gRc="git rebase --continue"
alias gRi="git rebase -i"

# Git: Cherry-pick
alias gcp="git cherry-pick"
alias gcpa="git cherry-pick --abort"
alias gcpc="git cherry-pick --continue"

# Git: Push, pull, and fetch
alias gP="git push"
alias gPf="git push -f"
alias gp="git pull"
alias gf="git fetch"

# Git: Restore
alias gr="git restore"
alias grs="git restore --staged"

# Prints all Git aliases
git_aliases() {
  {{ if eq .shell "zsh" -}}
  setopt local_options ksh_arrays  # index arrays from 0, like Bash
  {{ end -}}
  local BRIGHT_YELLOW="\033[1;33m"
  local RED="\033[0;31m"
  local BLUE="\033[0;34m"
  local BRIGHT_BLUE="\033[1;34m"
  local RESET="\033[0m"

  local -a names values
  local max=0

  while IFS= read -r line; do
    line="${line#alias }"     # drop leading 'alias '
    local name="${line%%=*}"  # up to '='
    local value="${line#*=}"  # after '='
    value="${value#\'}"       # strip leading quote
    value="${value%\'}"       # strip trailing quote
    names+=("$name")
    values+=("$value")
    (( ${#name} > max )) && max=${#name}
  done < <(alias{{ if eq .shell "zsh" }} -L{{ end }} | grep -E '^alias g[[:alpha:]]*=' | sort)

  local count=${#names[@]}
  local i
  for (( i=0; i<count; i++ )); do
    local name="${names[i]}"
    local value="${values[i]}"
    # Print name with padding so that 'git' starts in same column
    local pad=$(( max - ${#name} + 1 ))

    if [[ "$value" == git ]]; then
      printf "%b:%*s" "${BRIGHT_BLUE}${name}${RESET}" $pad ""
      printf "%b" "${BRIGHT_YELLOW}git${RESET}"
      printf "\n"
    elif [[ "$value" == git* ]]; then
      printf "%b:%*s" "${BRIGHT_BLUE}${name}${RESET}" $pad ""

      local remainder="${value#git }"
      local gitcmd="${remainder%% *}"
      local opts=""

      if [[ "$remainder" != "$gitcmd" ]]; then
        opts="${remainder#"$gitcmd" }"
      fi

      printf "%b %b" "${BRIGHT_YELLOW}git${RESET}" "${RED}${gitcmd}${RESET}"

      if [[ -n "$opts" ]]; then
        # Trim leading whitespace just in case
        opts="${opts#${opts%%[![:space:]]*}}"
        printf " %b" "${BLUE}${opts}${RESET}"
      fi

      printf "\n"
    fi
  done
}

# Git: Alias help
# (the name is quoted because zsh would otherwise treat ? as a glob)
alias 'g?'='git_aliases | less -R'

# chezmoi
alias ch="chezmoi"
alias cha="chezmoi-apply-reload-shell-config --verbose"
alias chadd="chezmoi add"
alias chcd="chezmoi cd"
alias chd="chezmoi diff"
alias che="chezmoi-edit-reload-shell-config"
alias chi="chezmoi init --verbose"
alias chia="chezmoi-init-apply-reload-shell-config --verbose"
alias chiaf="chezmoi-init-apply-reload-shell-config --force --verbose"
alias chm="chezmoi merge"
alias chma="chezmoi merge-all"
alias chu="chezmoi-update-reload-shell-config --verbose"

# lazygit
alias lg="lazygit"


###############
## Functions ##
###############

chezmoi-run-and-reload-shell-config() {
  chezmoi "$@" && source ~/.{{ .shell }}rc
}

chezmoi-init-apply-reload-shell-config() {
  chezmoi-run-and-reload-shell-config init --apply "$@"
}

chezmoi-apply-reload-shell-config() {
  chezmoi-run-and-reload-shell-config apply "$@"
}

chezmoi-update-reload-shell-config() {
  chezmoi-run-and-reload-shell-config update "$@"
}

chezmoi-edit-reload-shell-config() {
  local target_file="${1:-}"
  chezmoi edit "$@"

  # Only source if editing ~/.{{ .shell }}rc
  if command -v readlink &> /dev/null; then
    local target_abs_path="$(readlink -f "$target_file" 2>/dev/null)"
    local rc_abs_path="$(readlink -f ~/.{{ .shell }}rc 2>/dev/null)"

    if [[ -n "$target_abs_path" && -n "$rc_abs_path" && "$target_abs_path" == "$rc_abs_path" ]]; then
      source ~/.{{ .shell }}rc
    fi
  fi
}

cl() {
  local claude_code_sandbox
  claude_code_sandbox={{ $sandbox }}

  # Check if -p or --print was provided
  for arg in "$@"; do
    if [[ "$arg" == "-p" || "$arg" == "--print" ]]; then
      claude "$@"
      return
    fi
  done

  if git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    claude "$@"
    return
  fi

  if [[ ! -d "$claude_code_sandbox" ]]; then
    mkdir -p "$claude_code_sandbox" || return
  fi

  cd "$claude_code_sandbox" || return
  claude "$@"
}
