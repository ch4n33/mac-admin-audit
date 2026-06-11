#!/usr/bin/env bash
set -u

home="${HOME:?HOME is not set}"

paths=(
  ".ssh"
  ".ssh/config"
  ".ssh/id_rsa"
  ".ssh/id_ed25519"
  ".gnupg"
  ".aws"
  ".azure"
  ".config/gcloud"
  ".kube"
  ".docker/config.json"
  ".netrc"
  ".npmrc"
  ".pypirc"
  ".gem/credentials"
  ".cargo/credentials"
  ".config/pip/pip.conf"
  ".config/gh/hosts.yml"
  ".env"
  ".env.local"
  ".zshrc"
  ".zprofile"
  ".zsh_history"
  ".bashrc"
  ".bash_profile"
  ".bash_history"
  ".codex"
  ".claude"
  ".config/github-copilot"
  ".config/opencode"
  ".cursor"
)

cloud_markers=(
  "/Library/Mobile Documents/"
  "/iCloud Drive/"
  "/Dropbox/"
  "/Google Drive/"
  "/OneDrive"
  "/Creative Cloud Files/"
)

section() {
  printf '\n## %s\n\n' "$1"
}

print_header() {
  echo "# Dotfile and Manifest Metadata Audit"
  echo
  date '+Generated: %Y-%m-%d %H:%M:%S %z'
  echo
  echo "Scope: known-sensitive allowlist only. File contents are not read."
}

mode_octal() {
  stat -f '%Lp' "$1" 2>/dev/null || printf '?'
}

owner_group() {
  stat -f '%Su:%Sg' "$1" 2>/dev/null || printf '?'
}

size_bytes() {
  stat -f '%z' "$1" 2>/dev/null || printf '?'
}

mtime_iso() {
  stat -f '%Sm' -t '%Y-%m-%d %H:%M:%S %z' "$1" 2>/dev/null || printf '?'
}

file_type() {
  if [ -L "$1" ]; then
    printf 'symlink'
  elif [ -d "$1" ]; then
    printf 'directory'
  elif [ -f "$1" ]; then
    printf 'file'
  elif [ -e "$1" ]; then
    printf 'other'
  else
    printf 'missing'
  fi
}

is_cloud_path() {
  p="$1"
  for marker in "${cloud_markers[@]}"; do
    case "$p" in
      *"$marker"*) return 0 ;;
    esac
  done
  return 1
}

git_parent() {
  dir="$1"
  if [ -f "$dir" ]; then
    dir="$(dirname "$dir")"
  fi
  if git -C "$dir" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    git -C "$dir" rev-parse --show-toplevel 2>/dev/null
  else
    printf '-'
  fi
}

acl_xattr_presence() {
  p="$1"
  acl="no"
  xattr="no"
  if ls -lde "$p" 2>/dev/null | grep -q ' 0:'; then
    acl="yes"
  fi
  if xattr "$p" >/dev/null 2>&1; then
    if [ -n "$(xattr "$p" 2>/dev/null | head -1)" ]; then
      xattr="yes"
    fi
  fi
  printf 'acl=%s,xattr=%s' "$acl" "$xattr"
}

risk_for() {
  p="$1"
  mode="$2"
  type="$3"
  target="${4:-}"
  risk="OK"
  reason="metadata within expected range"

  case "$type" in
    file|directory|symlink) ;;
    missing)
      printf 'INFO: not present'
      return
      ;;
    *)
      printf 'REVIEW: unusual filesystem type'
      return
      ;;
  esac

  world=$((mode % 10))
  group=$(((mode / 10) % 10))
  if [ "$world" -gt 0 ] || [ "$group" -gt 0 ]; then
    case "$p" in
      *.zshrc|*.zprofile|*.bashrc|*.bash_profile)
        risk="REVIEW"
        reason="group/world permission on shell config"
        ;;
      *)
        risk="WARN"
        reason="group/world permission on sensitive path"
        ;;
    esac
  fi

  if [ "$type" = "symlink" ]; then
    if [ -n "$target" ] && is_cloud_path "$target"; then
      risk="WARN"
      reason="symlink target appears cloud-synced"
    else
      risk="REVIEW"
      reason="symlink requires target review"
    fi
  elif is_cloud_path "$p"; then
    risk="WARN"
    reason="path appears cloud-synced"
  fi

  git_root="$(git_parent "$p")"
  if [ "$git_root" != "-" ]; then
    case "$risk" in
      OK|INFO) risk="REVIEW"; reason="path is inside git worktree" ;;
    esac
  fi

  printf '%s: %s' "$risk" "$reason"
}

print_header

section "Sensitive Path Metadata"
printf '| Path | Type | Mode | Owner | Size | Modified | Link Target | Git Parent | Flags | Risk |\n'
printf '|---|---:|---:|---|---:|---|---|---|---|---|\n'

for rel in "${paths[@]}"; do
  p="$home/$rel"
  type="$(file_type "$p")"
  if [ "$type" = "missing" ]; then
    printf '| `%s` | missing | - | - | - | - | - | - | - | INFO: not present |\n' "$rel"
    continue
  fi

  mode="$(mode_octal "$p")"
  owner="$(owner_group "$p")"
  size="$(size_bytes "$p")"
  mtime="$(mtime_iso "$p")"
  link="-"
  if [ "$type" = "symlink" ]; then
    link="$(readlink "$p" 2>/dev/null || printf '?')"
  fi
  git_root="$(git_parent "$p")"
  flags="$(acl_xattr_presence "$p")"
  risk="$(risk_for "$p" "$mode" "$type" "$link")"

  printf '| `%s` | %s | %s | %s | %s | %s | `%s` | `%s` | %s | %s |\n' \
    "$rel" "$type" "$mode" "$owner" "$size" "$mtime" "$link" "$git_root" "$flags" "$risk"
done

section "Notes"
cat <<'EOF'
- This audit does not read file contents, parse keys, or print values.
- Hidden paths outside the allowlist are intentionally skipped by default because names can be sensitive.
- For deeper review, ask for an explicit shape-only pass on a specific path; redact all values.
EOF
