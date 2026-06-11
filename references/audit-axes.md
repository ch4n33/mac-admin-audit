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

Medium:
- Long-running `caffeinate` blocking sleep without intent.
- VPN/network extension active without current need.
- Deleted temp/update paths in process command lines.
- Homebrew or Docker services running unexpectedly.
- Heavy swap, memory pressure, or runaway CPU.
- Orphaned startup item pointing to missing binary.

Low:
- Developer caches consuming disk but cheap to rebuild.
- Localhost-only listeners from known apps.
- Disabled login items from known vendors.
- Old crash logs or reports.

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
