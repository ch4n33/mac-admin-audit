---
name: mac-admin-audit
description: Audit and manage a local macOS machine across security posture, MDM/profiles, TCC/privacy and sharing settings, startup and background items, network listeners/VPN extensions, power assertions, updates, storage, resource pressure, developer tools, dotfile/manifest exposure metadata, and suspicious long-running processes. Use when Codex is asked to monitor, inspect, troubleshoot, harden, clean up, or explain Mac administration state, especially before changing Firewall, FileVault, Gatekeeper, login items, LaunchAgents/Daemons, VPN extensions, Homebrew services, shell dotfiles, credentials manifests, privacy permissions, sharing services, or sleep/prevent-sleep behavior.
---

# Mac Admin Audit

## Operating Rules

Start with read-only inspection. Do not unload services, kill processes, delete files, change Firewall, remove profiles, modify login items, or clean caches until the user explicitly asks for that specific change.

Do not read sensitive file contents by default. For dotfiles and credential manifests, inspect only metadata: existence, type, owner, permissions, size, mtime, symlink target, parent cloud/git location, ACL/xattr presence, and backup/sync exposure. Reading key names, JSON shape, token values, or command histories requires explicit user opt-in for the specific file or directory.

Treat audit output as sensitive. Summarize findings instead of pasting raw output unless the user asks. Redact token-like command arguments, passwords, API keys, authorization headers, URL query strings, private hostnames, and unrelated account identifiers.

If a read-only command fails because of permissions, report the blind spot. Do not retry with `sudo` unless the user explicitly asks for that exact privileged inspection.

For any change:
- State the exact command or UI path.
- Explain expected effect and rollback.
- Prefer reversible actions: quit app before kill, unload before delete, move to Trash before permanent removal.
- Use administrator privileges only when required and visible to the user.

If the task is security-sensitive, use normal clear prose. Do not compress warnings.

## Quick Audit

Run the bundled script first when the user asks for broad Mac monitoring, health check, admin audit, suspicious process review, or "what is managing this Mac?":

```bash
bash scripts/audit_macos.sh
```

Use `--slow` when update discovery is needed:

```bash
bash scripts/audit_macos.sh --slow
```

The script is read-only and prints Markdown sections for OS, resources, security, profiles/MDM, power, startup, network, Homebrew services, dotfile exposure metadata, software update, developer tools, and notable processes.

Run the dotfile exposure audit directly when the user asks specifically about `~/.*`, shell manifests, credential stores, AI agent state, package-manager auth, or config exposure:

```bash
bash scripts/audit_dotfile_metadata.sh
```

This script uses a known-sensitive allowlist and never reads file contents.

Resolve bundled script paths relative to the skill directory. If the current working directory is not the skill directory, run the scripts by absolute path.

## Analysis Axes

Interpret results using `references/audit-axes.md` when the user wants a thorough diagnosis, prioritization, or next-step plan.

Default triage order:
1. Security controls: FileVault, SIP, Gatekeeper, Firewall, stealth mode, signed-app allow rules.
2. Management controls: DEP/MDM enrollment, configuration profiles, system extensions, network extensions.
3. Privacy and sharing: TCC permissions, Remote Login, Screen Sharing, File Sharing, AirDrop/Handoff.
4. Exposure: listening TCP sockets, VPN/tunnel extensions, sharing services, remote login/screen sharing if inspected.
5. Persistence: LaunchAgents, LaunchDaemons, login/background items, Homebrew services, cron/periodic jobs.
6. Resource pressure: CPU, memory compressor/swap, storage, heavy apps, long-running tests or daemons.
7. Power blockers: `pmset` assertions, `caffeinate`, Handoff/media/network assertions, USB wake sources.
8. Dotfile exposure: permissions, ownership, symlinks, cloud/git parents, stale or unusually large manifests.
9. Developer environment: package managers, local servers, Docker/Ollama/test processes, build caches.

## Common Fix Patterns

Firewall:
- Inspect with `/usr/libexec/ApplicationFirewall/socketfilterfw --getglobalstate`.
- Enable with administrator privileges only after user asks: `/usr/libexec/ApplicationFirewall/socketfilterfw --setglobalstate on`.
- Consider `--setstealthmode on` only after explaining discovery tradeoffs.

FileVault and Gatekeeper:
- Treat FileVault off on portable Macs as high priority, but do not enable it without a user-visible recovery-key plan.
- Treat Gatekeeper disabled as high priority unless the user confirms a temporary development reason.
- Re-enable only after user approval: `spctl --master-enable`.

Long-running process:
- Identify project with `ps -p <pid> -o pid,ppid,user,etime,%cpu,%mem,command` and `lsof -a -p <pid> -d cwd`.
- For dev/test commands, report project root, branch, remote, command, elapsed time, and CPU/memory before proposing stop.

Network listener:
- Classify by bind address: localhost-only, LAN, all interfaces, or external.
- Map PID to process, bundle path, code signature, and launch source before proposing Firewall or service changes.
- Prefer stopping the owning app/service over adding broad Firewall blocks.

Power blocker:
- Identify assertion owner with `pmset -g assertions` and matching PID details.
- For `caffeinate` or dev tools, ask whether the session is intentional before stopping it.

Suspicious app/update state:
- Compare process command path with app bundle path.
- Check code signature with `codesign -dv --verbose=2 /Applications/App.app`.
- If an app runs from deleted temp/update paths, quit the app and reopen from `/Applications`; re-check command line.

Startup item:
- Identify source plist and executable.
- Classify as Apple, known vendor, developer tool, user automation, orphaned, or suspicious.
- Prefer disabling through System Settings or `launchctl bootout` before removing files.

MDM/profile:
- Treat unexpected MDM enrollment or profiles as high priority.
- Do not remove profiles without user confirmation; some are organization-controlled.

Privacy and sharing:
- Prefer System Settings inspection for TCC and Sharing state. Do not reset privacy permissions with `tccutil` unless the user asks for that app/category.
- For Remote Login, Screen Sharing, File Sharing, and AirDrop/Handoff, explain reachability and convenience tradeoffs before disabling.

Homebrew service:
- Confirm the service label, executable, user, and data directory.
- Prefer `brew services stop <formula>` for user-level services and document how to restart.

Dotfiles and manifests:
- Default to metadata-only inspection. Do not run `cat`, `grep`, `jq`, `plutil -p`, `defaults read`, or shell history readers on sensitive paths.
- Check known paths instead of recursively listing all hidden files in `$HOME`.
- Flag secret-bearing files or directories that are group/world readable, symlinked into cloud-synced paths, inside git worktrees, or unexpectedly large/recent.
- Treat `.env`, `.netrc`, `.npmrc`, SSH keys, cloud credentials, kube configs, Docker auth, package-manager tokens, AI-agent state, and shell histories as sensitive.
- If deeper structure is needed, ask for explicit opt-in and report only key names/section names with values redacted.

## Output Style

Lead with findings that need action. Separate "changed", "kept", and "needs decision". Include exact PIDs, paths, bundle IDs, and commands when relevant.

When sharing audit results, preserve actionable evidence but redact secrets and unrelated personal identifiers. Keep exact local paths only when they are needed for diagnosis or rollback.

When nothing needs action, say so and list residual watch items only.
