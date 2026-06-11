# macOS Admin Audit Axes

Use this reference after collecting a broad snapshot.

## Severity

High:
- Firewall off on untrusted networks.
- FileVault off on portable Macs.
- SIP off without a known security/dev reason.
- Unknown MDM enrollment or unexpected configuration profiles.
- Unsigned or unknown persistent LaunchDaemons/Agents running privileged executables.
- Public network listeners bound to `0.0.0.0` or external interfaces.
- Secret-bearing dotfiles or manifests are group/world readable.
- Credential stores are symlinked into cloud-synced folders, shared folders, or git worktrees.

Medium:
- Long-running `caffeinate` blocking sleep without intent.
- VPN/network extension active without current need.
- Deleted temp/update paths in process command lines.
- Homebrew or Docker services running unexpectedly.
- Heavy swap, memory pressure, or runaway CPU.
- Orphaned startup item pointing to missing binary.
- Dotfile parent directories have loose permissions.
- Sensitive manifests are unexpectedly recent, stale for years, or unusually large.
- ACLs/xattrs are present on sensitive files and need user-visible review.

Low:
- Developer caches consuming disk but cheap to rebuild.
- Localhost-only listeners from known apps.
- Disabled login items from known vendors.
- Old crash logs or reports.
- Non-secret dotfile metadata deviations with no external exposure.

## Evidence Checklist

Security:
- `fdesetup status`
- `spctl --status`
- `csrutil status`
- `/usr/libexec/ApplicationFirewall/socketfilterfw --getglobalstate`
- `/usr/libexec/ApplicationFirewall/socketfilterfw --getstealthmode`

Management:
- `profiles status -type enrollment`
- `profiles list`
- `systemextensionsctl list`
- Network extensions in System Settings.

Persistence:
- `/Library/LaunchAgents`
- `/Library/LaunchDaemons`
- `~/Library/LaunchAgents`
- `launchctl list`
- `sfltool dumpbtm`
- `brew services list`
- `crontab -l`

Exposure:
- `lsof -nP -iTCP -sTCP:LISTEN`
- Sharing settings if relevant: Remote Login, Screen Sharing, File Sharing, AirDrop/Handoff.

Power:
- `pmset -g batt`
- `pmset -g assertions`
- `pmset -g sched`

Resources:
- `top -l 1`
- `memory_pressure`
- `df -h`
- `du` for targeted folders only.

Developer state:
- Long-running `pytest`, `uv`, `node`, `python`, `docker`, `ollama`, `xcodebuild`.
- Project cwd with `lsof -a -p <pid> -d cwd`.
- Git branch/remote/status only after identifying a project directory.

Dotfile and manifest exposure:
- Use `scripts/audit_dotfile_metadata.sh` for metadata-only inspection.
- Inspect only known-sensitive paths by default.
- Do not read values from `.env`, `.netrc`, `.npmrc`, cloud credentials, kube configs, Docker auth, SSH keys, shell histories, or AI-agent state.
- Safe metadata: path label, exists/missing, file type, mode, owner, group, size, mtime, symlink target, parent cloud/git classification, ACL/xattr presence.
- Treat recursive `find "$HOME" -name ".*"` as opt-in only; hidden file names may themselves reveal sensitive projects or services.

Known-sensitive path families:
- Shell/history: `.zshrc`, `.zprofile`, `.bashrc`, `.bash_profile`, `.zsh_history`, `.bash_history`
- SSH/GPG: `.ssh`, `.ssh/config`, `.ssh/id_*`, `.gnupg`
- Cloud/dev auth: `.aws`, `.azure`, `.gcloud`, `.kube`, `.docker/config.json`, `.netrc`
- Package managers: `.npmrc`, `.pypirc`, `.gem/credentials`, `.cargo/credentials`, `.config/pip/pip.conf`
- Local env: `.env`, `.env.local`, `.config/gh/hosts.yml`
- Agent/tool state: `.codex`, `.claude`, `.config/github-copilot`, `.config/opencode`, `.cursor`

## Reporting Template

Use this shape for broad audits:

```markdown
Changed:
- ...

Needs decision:
- ...

Kept:
- ...

Findings:
- Security: ...
- Management: ...
- Exposure: ...
- Persistence: ...
- Resources: ...
- Power: ...
- Developer: ...

Next actions:
1. ...
2. ...
```

Avoid dumping raw command output unless the user asks. Summarize signal and cite commands used.
