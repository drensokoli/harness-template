# LIVING_MEMORY.md

Short receipts written by every loop run, so the next fresh run knows what happened without reading logs. About 20 lines of signal beat 500 lines of stack traces.

## Do NOT repeat (rules learned the hard way; keep this list, even when older receipts are moved out)
- (none yet)

## Receipt format (12 lines at most, newest at the bottom)
```
### <YYYY-MM-DD HH:MM> <mode> <task id or title>
Changed: <files or areas>
Gate: fast OK | full OK | FAIL <which check>
Root cause: <of any failure: a loop bug (weak task, prompt, rubric, stop) or a harness bug (missing guidance, tool, permission, timeout)>
Do NOT repeat: <only when a mistake cost time; also copy it to the list above>
Harness idea: <only when the harness itself should change; /learn collects these>
Next: <what the next run should know>
```

## Receipts
