<#
.SYNOPSIS
PowerShell runner for standalone skill repository llm-tool-calling-agent-design.
#>
[CmdletBinding()]
param(
    [ValidateSet('Info', 'Checklist', 'Template', 'Validate', 'InstallLocal', 'Playbook')]
    [string]$Mode = 'Info',
    [string]$Path = '',
    [string]$TargetDir = '.agents/skills/llm-tool-calling-agent-design'
)

$ErrorActionPreference = 'Stop'
$SkillId = '180'
$SkillSlug = 'llm-tool-calling-agent-design'
$RepoUrl = 'https://github.com/vbc-official/llm-tool-calling-agent-design.git'

$RequiredInputs = @(
    @{ Field = 'Tool Inventory'; Detail = 'List of backend functions/APIs, parameter schemas, and whether each is read-only or mutating.' },
    @{ Field = 'Loop Budget & SLA'; Detail = 'Maximum tool-call turns, per-tool timeout, and total request wall-clock budget.' },
    @{ Field = 'Error Taxonomy'; Detail = 'Expected transient (429, 503) vs. permanent (400, 403, 404) error types.' },
    @{ Field = 'State Persistence'; Detail = 'Where intermediate tool results and idempotency keys are stored across turns.' }
)
$Checklist = @(
    'Typed tool schemas with strict parameter descriptions and risk tags.',
    'Structured error envelope mapper for transient vs. validation errors.',
    'Loop controller with `max_steps`, timeout, and duplicate-call circuit breaker.',
    'Integration test suite covering tool failure recovery and idempotency.'
)

$WorkflowSteps = @(
    @{ Step = 'Design Clean, Non-Overlapping Tool Contracts'; Actions = @('Keep active tools per turn small (ideally <= 12) and merge near-duplicate tools to prevent parameter confusion.', 'Write parameter descriptions that state exact formats (for example, ISO-8601 date, lowercase currency code) and valid examples.') },
    @{ Step = 'Classify Tools by Side-Effect Risk'; Actions = @('Tag every tool as `read_only`, `idempotent_write`, or `destructive_write`.', 'Require an `idempotency_key` parameter or harness-generated request ID on all write tools to prevent duplicate mutations on retries.') },
    @{ Step = 'Implement Structured Tool Error Envelopes'; Actions = @('Catch tool exceptions and return JSON `{ "ok": false, "error_type": "validation|not_found|rate_limit|auth", "message": "...", "retryable": true|false }`.', 'Include corrective hints in validation errors (for example, ''invalid status; allowed values: open, closed'') so the model can fix arguments on the next turn.') },
    @{ Step = 'Enforce Loop Guards and Cycle Detection'; Actions = @('Cap total agent iterations (`max_steps`, typically 6 to 15) and total wall-clock timeout.', 'Hash `(tool_name, normalized_args)` per run and abort or warn if the model repeats the exact same failing call twice.') },
    @{ Step = 'Truncate and Summarize Large Tool Payloads'; Actions = @('Cap raw tool output size before appending to conversation history (for example, max 4,000 tokens or top 20 rows with total count metadata).', 'Provide a graceful fallback response summarizing completed steps if the step budget is exhausted.') }
)
$Rules = @(
    'Step Budget Formula: Set `max_steps = expected_happy_path_steps * 2 + 2` to allow limited error recovery without runaway loops.',
    'Tool-Count Ceiling: Keep simultaneously bound tools <= 15; use dynamic tool routing or sub-agents if the system has dozens of tools.',
    'No Raw Stack Traces: Never return raw internal stack traces or SQL errors to the model or end user; map them to sanitized error codes.'
)

switch ($Mode) {
    'Info' {
        [PSCustomObject]@{
            Id = $SkillId
            Slug = $SkillSlug
            Title = 'Designing Deterministic Tool Calling Loops and Error Recovery'
            Category = 'AI, LLM & Agent Engineering'
            RequiredInputs = $RequiredInputs.Count
            ChecklistItems = $Checklist.Count
            CloneCommand = "git clone $RepoUrl $TargetDir"
        } | Format-List
    }
    'Checklist' {
        for ($i = 0; $i -lt $Checklist.Count; $i++) {
            Write-Output ("{0}. [ ] {1}" -f ($i + 1), $Checklist[$i])
        }
    }
    'Playbook' {
        Write-Output "Playbook for $SkillSlug ($SkillId)"
        for ($i = 0; $i -lt $WorkflowSteps.Count; $i++) {
            Write-Output ("{0}. {1}" -f ($i + 1), $WorkflowSteps[$i].Step)
            foreach ($act in $WorkflowSteps[$i].Actions) { Write-Output "   - $act" }
        }
        Write-Output "Rules:"
        foreach ($r in $Rules) { Write-Output "  * $r" }
    }
    'Template' {
        $outPath = if ($Path) { $Path } else { "$SkillSlug-input.json" }
        $tpl = [ordered]@{}
        foreach ($item in $RequiredInputs) { $tpl[$item.Field] = '' }
        $tpl | ConvertTo-Json -Depth 4 | Set-Content -Path $outPath -Encoding UTF8
        Write-Output "Created template at $outPath"
    }
    'Validate' {
        if (-not $Path -or -not (Test-Path $Path)) { throw "Provide an existing JSON file via -Path." }
        $payload = Get-Content -Path $Path -Raw -Encoding UTF8 | ConvertFrom-Json
        $missing = @()
        $present = @()
        foreach ($item in $RequiredInputs) {
            $f = $item.Field
            $val = $payload.$f
            if ($null -eq $val -or [string]::IsNullOrWhiteSpace([string]$val)) { $missing += $f } else { $present += $f }
        }
        [PSCustomObject]@{ Skill = $SkillSlug; Ready = ($missing.Count -eq 0); Present = $present; Missing = $missing } | ConvertTo-Json -Depth 4
        if ($missing.Count -gt 0) { exit 2 }
    }
    'InstallLocal' {
        git clone $RepoUrl $TargetDir
    }
}
