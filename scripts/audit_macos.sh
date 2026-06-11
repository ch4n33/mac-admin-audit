#!/usr/bin/env bash
set -u

include_slow=0
if [ "${1:-}" = "--slow" ]; then
  include_slow=1
fi

section() {
  printf '\n## %s\n\n' "$1"
}

run() {
  title="$1"
  shift
  printf '### %s\n\n' "$title"
  printf '```text\n'
  "$@" 2>&1
  status=$?
  printf '```\n'
  if [ "$status" -ne 0 ]; then
    printf '_exit status: %s_\n' "$status"
  fi
  printf '\n'
}

run_shell() {
  title="$1"
  shift
  printf '### %s\n\n' "$title"
  printf '```text\n'
  /bin/bash -lc "$*" 2>&1
  status=$?
  printf '```\n'
  if [ "$status" -ne 0 ]; then
    printf '_exit status: %s_\n' "$status"
  fi
  printf '\n'
}

echo "# macOS Admin Audit"
echo
date '+Generated: %Y-%m-%d %H:%M:%S %z'

section "Host"
run_shell "System" 'hostname; sw_vers; uname -a; uptime'
run_shell "Hardware" 'sysctl -n machdep.cpu.brand_string hw.ncpu hw.memsize 2>/dev/null'

section "Resources"
run_shell "Disk" 'df -h / /System/Volumes/Data 2>/dev/null || df -h /'
run "Memory Pressure" memory_pressure
run_shell "CPU Snapshot" 'top -l 1 -n 0 | head -20'
run_shell "Top CPU Processes" 'ps aux | sort -nrk 3 | head -15 | cut -c1-260'
run_shell "Top Memory Processes" 'ps aux | sort -nrk 4 | head -15 | cut -c1-260'

section "Security"
run "FileVault" fdesetup status
run "Gatekeeper" spctl --status
run "SIP" csrutil status
run_shell "Firewall" '/usr/libexec/ApplicationFirewall/socketfilterfw --getglobalstate; /usr/libexec/ApplicationFirewall/socketfilterfw --getblockall; /usr/libexec/ApplicationFirewall/socketfilterfw --getallowsigned; /usr/libexec/ApplicationFirewall/socketfilterfw --getstealthmode'

section "Management"
run_shell "MDM Enrollment" 'profiles status -type enrollment'
run_shell "Profiles" 'profiles list | head -120'
run_shell "System Extensions" 'systemextensionsctl list | head -160'

section "Power"
run "Battery" pmset -g batt
run "Assertions" pmset -g assertions
run_shell "Scheduled Power Events" 'pmset -g sched'

section "Persistence"
run_shell "LaunchAgent and LaunchDaemon Plists" 'find /Library/LaunchAgents /Library/LaunchDaemons "$HOME/Library/LaunchAgents" -maxdepth 1 -name "*.plist" 2>/dev/null | sort'
run_shell "Loaded launchctl Items" 'launchctl list | head -120'
run_shell "Background Task Management" 'tmp=$(mktemp); sfltool dumpbtm >"$tmp" 2>/dev/null & pid=$!; for _ in 1 2 3 4 5; do kill -0 "$pid" 2>/dev/null || break; sleep 1; done; kill "$pid" 2>/dev/null; wait "$pid" 2>/dev/null; head -220 "$tmp"; rm -f "$tmp"'
run_shell "Crontab" 'crontab -l 2>&1'
run_shell "Homebrew Services" 'if command -v brew >/dev/null; then brew services list; else echo "brew not installed"; fi'

section "Network"
run_shell "Listening TCP Sockets" 'lsof -nP -iTCP -sTCP:LISTEN | head -140'
run_shell "VPN and Network Apps" 'ls /Applications 2>/dev/null | egrep -i "tailscale|wireguard|vpn|little snitch|lulu|zerotier|cloudflare|mullvad|proton|nord|express" || true'

section "Dotfile and Manifest Exposure"
if [ -x "$(dirname "$0")/audit_dotfile_metadata.sh" ]; then
  "$(dirname "$0")/audit_dotfile_metadata.sh" 2>&1 | sed -n '/## Sensitive Path Metadata/,$p'
else
  echo "Skipped. Missing scripts/audit_dotfile_metadata.sh."
fi

section "Developer Environment"
run_shell "Tool Versions" 'for cmd in git gh brew uv python3 node npm pnpm docker ollama; do if command -v "$cmd" >/dev/null; then printf "%s: " "$cmd"; "$cmd" --version 2>&1 | head -1; fi; done'
run_shell "Long-running Dev Processes" 'ps aux | egrep "pytest|uv run|node |python|docker|ollama|xcodebuild|vite|next|rails|cargo|go test" | grep -v egrep | head -120 | cut -c1-260'

section "Software Update"
if [ "$include_slow" -eq 1 ]; then
  run "Available Updates" softwareupdate -l
else
  echo "Skipped. Run with --slow to call softwareupdate -l."
fi
