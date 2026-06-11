---
name: mac-admin-audit
description: Audit and manage a local macOS machine across security posture, MDM/profiles, startup and background items, network listeners/VPN extensions, power assertions, updates, storage, resource pressure, developer tools, and suspicious long-running processes. Use when Codex is asked to monitor, inspect, troubleshoot, harden, clean up, or explain Mac administration state, especially before changing Firewall, FileVault, Gatekeeper, login items, LaunchAgents/Daemons, VPN extensions, Homebrew services, or sleep/prevent-sleep behavior.
---

# Mac Admin Audit

## Operating Rules

Start with read-only inspection. Do not unload services, kill processes, delete files, change Firewall, remove profiles, modify login items, or clean caches until the user explicitly asks for that specific change.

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

The script is read-only and prints Markdown sections for OS, resources, security, profiles/MDM, power, startup, network, Homebrew services, software update, developer tools, and notable processes.

## Analysis Axes

Interpret results using `references/audit-axes.md` when the user wants a thorough diagnosis, prioritization, or next-step plan.

Default triage order:
1. Security controls: FileVault, SIP, Gatekeeper, Firewall, stealth mode, signed-app allow rules.
2. Management controls: DEP/MDM enrollment, configuration profiles, system extensions, network extensions.
3. Exposure: listening TCP sockets, VPN/tunnel extensions, sharing services, remote login/screen sharing if inspected.
4. Persistence: LaunchAgents, LaunchDaemons, login/background items, Homebrew services, cron/periodic jobs.
5. Resource pressure: CPU, memory compressor/swap, storage, heavy apps, long-running tests or daemons.
6. Power blockers: `pmset` assertions, `caffeinate`, Handoff/media/network assertions, USB wake sources.
7. Developer environment: package managers, local servers, Docker/Ollama/test processes, build caches.

## Common Fix Patterns

Firewall:
- Inspect with `/usr/libexec/ApplicationFirewall/socketfilterfw --getglobalstate`.
- Enable with administrator privileges only after user asks: `/usr/libexec/ApplicationFirewall/socketfilterfw --setglobalstate on`.
- Consider `--setstealthmode on` only after explaining discovery tradeoffs.

Long-running process:
- Identify project with `ps -p <pid> -o pid,ppid,user,etime,%cpu,%mem,command` and `lsof -a -p <pid> -d cwd`.
- For dev/test commands, report project root, branch, remote, command, elapsed time, and CPU/memory before proposing stop.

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

## Output Style

Lead with findings that need action. Separate "changed", "kept", and "needs decision". Include exact PIDs, paths, bundle IDs, and commands when relevant.

When nothing needs action, say so and list residual watch items only.
