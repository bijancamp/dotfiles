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
{{- /* "GH" and "Local" are capitalized wherever "Repos" is */ -}}
{{- $capitalized := hasSuffix "Repos" $repos -}}
{{- $ado := printf "%s/ado" $repos -}}
{{- $gh := printf "%s/%s" $repos (ternary "GH" "gh" $capitalized) -}}
{{- $local := printf "%s/%s" $repos (ternary "Local" "local" $capitalized) -}}
{{- $sandbox := printf "%s/claude-code-sandbox" $local -}}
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
alias cdch="cd '{{ .chezmoi.workingTree }}'"
alias cdr="cd {{ $repos }}"
{{ if and (eq .chezmoi.os "windows") (eq .host.purpose "work") -}}
alias cdra="cd {{ $ado }}"
{{ end -}}
alias cdrg="cd {{ $gh }}"
alias cdrl="cd {{ $local }}"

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

# Claude Code
alias clch="cd '{{ .chezmoi.workingTree }}' && claude"
alias cls="cd {{ $sandbox }} && claude"

# Git: General
alias g="git"
alias gcl="git clone"
alias gi="git init"

# Git: Add
alias ga="git add"
alias gaa="git add ."

# Git: Commit
# (see the gc and gcA functions)

# Git: Status, diffs & logs
alias gs="git status"
alias gd="git diff"
alias gds="git diff --staged"
alias gl="git log"

# Git: Stash
alias gst="git stash"
alias gstl="git stash list"
alias gstp="git stash pop"
alias gstu="git stash push --include-untracked"

# Git: Branch/checkout
alias gb="git branch"
alias gba="git branch --all"
alias gbd="git branch -d"
alias gbD="git branch -D"
alias gco="git checkout"
alias gcob="git checkout -b"
alias gbc="git checkout"
alias gbn="git checkout -b"
alias gbR="git branch -m"

# Git: Merge
alias gM="git merge"
alias gMa="git merge --abort"
alias gMc="git merge --continue"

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
alias gRs="git rebase --skip"

# Git: Cherry-pick
alias gcp="git cherry-pick"
alias gcpa="git cherry-pick --abort"
alias gcpc="git cherry-pick --continue"

# Git: Revert
alias gt="git revert"

# Git: Push, pull, and fetch
alias gP="git push"
alias gPf="git push --force-with-lease"
alias gp="git pull"
alias gf="git fetch"

# Git: Restore
alias gr="git restore"
alias grs="git restore --staged"

# Git: Worktree
alias gw="git worktree"
alias gwa="git worktree add"
alias gwl="git worktree list"
alias gwr="git worktree remove"

# lazygit
alias lg="lazygit"

# Prints all aliases that start with a prefix and mention a command. Functions can be
# listed too by passing them as extra entries; text after " # " is shown as a comment.
# Usage: print_aliases <alias prefix> <command> [<name>=<value>[ # <comment>]...]
print_aliases() {
  {{ if eq .shell "zsh" -}}
  setopt local_options ksh_arrays  # index arrays from 0, like Bash
  {{ end -}}
  local BRIGHT_YELLOW="\033[1;33m"
  local RED="\033[0;31m"
  local BLUE="\033[0;34m"
  local BRIGHT_BLUE="\033[1;34m"
  local RESET="\033[0m"

  local prefix="$1"
  local cmd="$2"
  shift 2
  {{ if ne .shell "zsh" -}}
  local quote="'"
  local escaped_quote="'\\''"
  {{ end -}}
  local -a names values
  local max=0

  while IFS= read -r line; do
    line="${line#alias }"     # drop leading 'alias '
    local name="${line%%=*}"  # up to '='
    local value="${line#*=}"  # after '='
    {{ if eq .shell "zsh" -}}
    value="${(Q)value}"       # remove quoting
    {{ else -}}
    value="${value#\'}"       # strip leading quote
    value="${value%\'}"       # strip trailing quote
    value="${value//"$escaped_quote"/$quote}"
    {{ end -}}
    [[ "$value" == *"$cmd"* ]] || continue
    names+=("$name")
    values+=("$value")
    (( ${#name} > max )) && max=${#name}
  done < <(
    {
      alias{{ if eq .shell "zsh" }} -L{{ end }} | grep -E "^alias ${prefix}[[:alpha:]]*="
      (( $# > 0 )) && printf "alias %s\n" "$@"
    } | sort
  )

  local count=${#names[@]}
  local i
  for (( i=0; i<count; i++ )); do
    local name="${names[i]}"
    local value="${values[i]}"
    local comment=""
    if [[ "$value" == *" # "* ]]; then
      comment="${value#*" # "}"
      value="${value%%" # "*}"
    fi

    # Print name with padding so that commands start in same column
    local pad=$(( max - ${#name} + 1 ))
    printf "%b:%*s" "${BRIGHT_BLUE}${name}${RESET}" $pad ""

    # Color each command in a chain (a && b) separately
    while [[ -n "$value" ]]; do
      local segment="${value%%" && "*}"
      local separator=""
      if [[ "$segment" == "$value" ]]; then
        value=""
      else
        value="${value#*" && "}"
        separator=" && "
      fi

      local executable="${segment%% *}"
      local args="${segment#"$executable"}"
      args="${args# }"
      local subcommand=""

      # The first argument is a subcommand unless it's an option
      if [[ -n "$args" && "$args" != -* ]]; then
        subcommand="${args%% *}"
        args="${args#"$subcommand"}"
        args="${args# }"
      fi

      printf "%b" "${BRIGHT_YELLOW}${executable}${RESET}"
      [[ -n "$subcommand" ]] && printf " %b" "${RED}${subcommand}${RESET}"
      [[ -n "$args" ]] && printf " %b" "${BLUE}${args}${RESET}"
      printf "%s" "$separator"
    done

    [[ -n "$comment" ]] && printf " (%s)" "$comment"
    printf "\n"
  done
}

# Alias help
# (the names are quoted because zsh would otherwise treat ? as a glob)
alias 'cd?'='print_aliases cd cd | less -R'
alias 'ch?'='print_aliases ch chezmoi | less -R'
alias 'cl?'='print_aliases cl claude "cl=claude # in the sandbox unless in a Git repo" | less -R'
alias 'g?'='print_aliases g git "gc=git commit [message] # offers to stage everything if nothing is staged" "gcA=git commit --amend [message]" | less -R'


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

# Commits like VS Code does: if nothing is staged, offers to stage all changes first. Without a
# message, Git opens the editor. Anything beyond a message is passed to git commit, without the offer.
# Usage: gc [<message>] [<git commit option>...]
gc() {
  if (( $# == 0 )) || [[ $# -eq 1 && "$1" != -* ]]; then
    if [[ -n "$(git status --porcelain 2>/dev/null)" ]] && git diff --cached --quiet 2>/dev/null; then
      local reply
      echo "There are no staged changes to commit."
      printf "Would you like to stage all your changes and commit them directly? [Y/n] "
      read -r reply || return 1
      case "$reply" in
        "" | [Yy] | [Yy][Ee][Ss]) git add --all || return ;;
        *) return 1 ;;
      esac
    fi
  fi

  # A leading argument that isn't an option is the message
  if [[ $# -gt 0 && "$1" != -* ]]; then
    git commit -m "$@"
  else
    git commit "$@"
  fi
}

# Amends the last commit. Without a message, Git opens the editor.
# Usage: gcA [<message>] [<git commit option>...]
gcA() {
  if [[ $# -gt 0 && "$1" != -* ]]; then
    git commit --amend -m "$@"
  else
    git commit --amend "$@"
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
