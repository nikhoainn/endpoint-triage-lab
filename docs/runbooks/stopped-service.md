\# Runbook: Critical Windows Service Stopped



\## Symptom

`health\_audit.ps1` reports `FAIL` for a service in `critical\_services` (for example, `Spooler`, `W32Time`, or `Dnscache`).



\## Safe Triage

1\. Confirm current service state: `Get-Service -Name <ServiceName>`

2\. Inspect recent error events: `Get-WinEvent -LogName System -MaxEvents 10 | Where-Object { $\_.LevelDisplayName -eq "Error" }`

3\. Preview remediation without making changes: `.\\scripts\\health\_audit.ps1 -DryRun`



\## Remediation

Run from an elevated PowerShell prompt (Run as administrator):

`powershell -ExecutionPolicy Bypass -File .\\scripts\\health\_audit.ps1 -Remediate`



\## Verification

\- Confirm `status` reads `REMEDIATED` or `PASS` in `logs\\audit-report.json`.

\- Re-check `Get-Service -Name <ServiceName>` after 60 seconds to confirm it stays `Running`.



\## Escalation

If the service stops again within 5 minutes, do \*\*not\*\* loop restarts. Export the System/Application event log entries and escalate to Systems Engineering.

