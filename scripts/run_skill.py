#!/usr/bin/env python3
"""Python runner and input validator for llm-tool-calling-agent-design."""

import argparse
import json
import sys
from pathlib import Path
from typing import Any, Dict, List

SKILL_SPEC: Dict[str, Any] = json.loads(r"""{
  "id": "180",
  "slug": "llm-tool-calling-agent-design",
  "title": "Designing Deterministic Tool Calling Loops and Error Recovery",
  "description": "Engineers reliable LLM tool-calling agents with unambiguous tool schemas, idempotency guarantees, structured error feedback, loop termination bounds, and state-machine control.",
  "category": "AI, LLM & Agent Engineering",
  "language": "en",
  "nd30Compliant": false,
  "inputsRequired": [
    {
      "field": "Tool Inventory",
      "detail": "List of backend functions/APIs, parameter schemas, and whether each is read-only or mutating."
    },
    {
      "field": "Loop Budget & SLA",
      "detail": "Maximum tool-call turns, per-tool timeout, and total request wall-clock budget."
    },
    {
      "field": "Error Taxonomy",
      "detail": "Expected transient (429, 503) vs. permanent (400, 403, 404) error types."
    },
    {
      "field": "State Persistence",
      "detail": "Where intermediate tool results and idempotency keys are stored across turns."
    }
  ],
  "workflowSteps": [
    {
      "stepTitle": "Design Clean, Non-Overlapping Tool Contracts",
      "actions": [
        "Keep active tools per turn small (ideally <= 12) and merge near-duplicate tools to prevent parameter confusion.",
        "Write parameter descriptions that state exact formats (for example, ISO-8601 date, lowercase currency code) and valid examples."
      ]
    },
    {
      "stepTitle": "Classify Tools by Side-Effect Risk",
      "actions": [
        "Tag every tool as `read_only`, `idempotent_write`, or `destructive_write`.",
        "Require an `idempotency_key` parameter or harness-generated request ID on all write tools to prevent duplicate mutations on retries."
      ]
    },
    {
      "stepTitle": "Implement Structured Tool Error Envelopes",
      "actions": [
        "Catch tool exceptions and return JSON `{ \"ok\": false, \"error_type\": \"validation|not_found|rate_limit|auth\", \"message\": \"...\", \"retryable\": true|false }`.",
        "Include corrective hints in validation errors (for example, 'invalid status; allowed values: open, closed') so the model can fix arguments on the next turn."
      ]
    },
    {
      "stepTitle": "Enforce Loop Guards and Cycle Detection",
      "actions": [
        "Cap total agent iterations (`max_steps`, typically 6 to 15) and total wall-clock timeout.",
        "Hash `(tool_name, normalized_args)` per run and abort or warn if the model repeats the exact same failing call twice."
      ]
    },
    {
      "stepTitle": "Truncate and Summarize Large Tool Payloads",
      "actions": [
        "Cap raw tool output size before appending to conversation history (for example, max 4,000 tokens or top 20 rows with total count metadata).",
        "Provide a graceful fallback response summarizing completed steps if the step budget is exhausted."
      ]
    }
  ],
  "rules": [
    "Step Budget Formula: Set `max_steps = expected_happy_path_steps * 2 + 2` to allow limited error recovery without runaway loops.",
    "Tool-Count Ceiling: Keep simultaneously bound tools <= 15; use dynamic tool routing or sub-agents if the system has dozens of tools.",
    "No Raw Stack Traces: Never return raw internal stack traces or SQL errors to the model or end user; map them to sanitized error codes."
  ],
  "pitfalls": [
    "Exposing 40+ overlapping tools at once, causing the model to pick wrong tools or hallucinate parameters.",
    "Returning plain 'Error 500' strings with no guidance on whether to retry, change arguments, or abort.",
    "Allowing unbounded `while (!done)` loops without duplicate-call detection or token caps."
  ],
  "checklist": [
    "Typed tool schemas with strict parameter descriptions and risk tags.",
    "Structured error envelope mapper for transient vs. validation errors.",
    "Loop controller with `max_steps`, timeout, and duplicate-call circuit breaker.",
    "Integration test suite covering tool failure recovery and idempotency."
  ]
}""")


def build_template() -> Dict[str, str]:
    """Create starter JSON keyed by every required field."""
    return {item["field"]: "" for item in SKILL_SPEC["inputsRequired"]}


def validate_payload(payload: Dict[str, Any]) -> Dict[str, Any]:
    """Validate input JSON against required fields."""
    missing: List[str] = []
    present: List[str] = []
    for item in SKILL_SPEC["inputsRequired"]:
        field = item["field"]
        val = payload.get(field)
        if val is None or (isinstance(val, str) and not val.strip()):
            missing.append(field)
        else:
            present.append(field)
    total = len(SKILL_SPEC["inputsRequired"])
    score = round((len(present) / total) * 100, 1) if total else 100.0
    return {
        "skill": SKILL_SPEC["slug"],
        "ready": len(missing) == 0,
        "readinessPercent": score,
        "presentFields": present,
        "missingFields": missing,
    }


def render_runbook(payload: Dict[str, Any]) -> str:
    """Render structured Markdown runbook from supplied inputs."""
    lines = [
        f"# Runbook: [{SKILL_SPEC['id']}] {SKILL_SPEC['title']}",
        f"- Category: {SKILL_SPEC['category']}",
        "",
        "## Provided Inputs",
    ]
    for item in SKILL_SPEC["inputsRequired"]:
        field = item["field"]
        lines.append(f"- **{field}**: {payload.get(field, '<missing>')}")
    lines.append("")
    lines.append("## Workflow Steps")
    for idx, step in enumerate(SKILL_SPEC["workflowSteps"], start=1):
        lines.append(f"{idx}. **{step['stepTitle']}**")
        for act in step["actions"]:
            lines.append(f"   - {act}")
    lines.append("")
    lines.append("## Checklist")
    for chk in SKILL_SPEC["checklist"]:
        lines.append(f"- [ ] {chk}")
    return "\n".join(lines)


def main() -> int:
    parser = argparse.ArgumentParser(description=f"Runner for {SKILL_SPEC['slug']}")
    parser.add_argument("--info", action="store_true")
    parser.add_argument("--checklist", action="store_true")
    parser.add_argument("--template", metavar="FILE")
    parser.add_argument("--validate", metavar="FILE")
    parser.add_argument("--runbook", metavar="FILE")
    args = parser.parse_args()

    if args.template:
        out_path = Path(args.template)
        out_path.write_text(json.dumps(build_template(), indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
        print(f"Wrote starter input template to {out_path}")
        return 0
    if args.validate:
        data = json.loads(Path(args.validate).read_text(encoding="utf-8"))
        report = validate_payload(data)
        print(json.dumps(report, indent=2, ensure_ascii=False))
        return 0 if report["ready"] else 2
    if args.runbook:
        data = json.loads(Path(args.runbook).read_text(encoding="utf-8"))
        print(render_runbook(data))
        return 0
    if args.checklist:
        for idx, chk in enumerate(SKILL_SPEC["checklist"], start=1):
            print(f"{idx}. [ ] {chk}")
        return 0

    print(json.dumps({
        "id": SKILL_SPEC["id"],
        "slug": SKILL_SPEC["slug"],
        "title": SKILL_SPEC["title"],
        "category": SKILL_SPEC["category"],
        "requiredInputCount": len(SKILL_SPEC["inputsRequired"]),
        "workflowStepCount": len(SKILL_SPEC["workflowSteps"]),
    }, indent=2, ensure_ascii=False))
    return 0


if __name__ == "__main__":
    sys.exit(main())
