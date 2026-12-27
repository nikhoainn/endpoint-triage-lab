\# Endpoint Triage \& Self-Healing Lab



A Windows PowerShell endpoint health audit and safe remediation lab designed for IT Support and Systems Engineering portfolios.



\## What It Checks

\- \*\*Disk space\*\* on `C:` against a configurable minimum free-percentage threshold (`configs/thresholds.json`)

\- \*\*Memory usage\*\* percentage

\- \*\*Critical Windows services\*\* (`Spooler`, `W32Time`, `Dnscache`) with optional auto-start

\- \*\*DNS resolution\*\* against target hosts



\## Usage

\- Audit only: `powershell -ExecutionPolicy Bypass -File .\\scripts\\health\_audit.ps1`

\- Dry run: `powershell -ExecutionPolicy Bypass -File .\\scripts\\health\_audit.ps1 -DryRun`

\- Remediate \& verify: `powershell -ExecutionPolicy Bypass -File .\\scripts\\health\_audit.ps1 -Remediate`



\## Guardrails \& Limitations

\- Local-only lab execution; raw outputs in `logs/` are ignored via `.gitignore`.

\- Service restarts require an elevated PowerShell session and do not loop automatically.

\- See `docs/runbooks/stopped-service.md` for escalation steps.

