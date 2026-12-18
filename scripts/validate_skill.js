#!/usr/bin/env node
"use strict";

const fs = require("fs");
const path = require("path");

const SKILL_SPEC = {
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
};

function buildTemplate() {
  const tpl = {};
  for (const item of SKILL_SPEC.inputsRequired) {
    tpl[item.field] = "";
  }
  return tpl;
}

function validateInput(payload) {
  const present = [];
  const missing = [];
  for (const item of SKILL_SPEC.inputsRequired) {
    const val = payload[item.field];
    if (val === undefined || val === null || String(val).trim() === "") missing.push(item.field);
    else present.push(item.field);
  }
  const total = SKILL_SPEC.inputsRequired.length;
  const score = total > 0 ? Math.round((present.length / total) * 1000) / 10 : 100;
  return { slug: SKILL_SPEC.slug, ready: missing.length === 0, readinessPercent: score, presentFields: present, missingFields: missing };
}

function main() {
  const args = process.argv.slice(2);
  const tplIdx = args.indexOf("--template");
  if (tplIdx !== -1 && args[tplIdx + 1]) {
    const target = path.resolve(args[tplIdx + 1]);
    fs.writeFileSync(target, JSON.stringify(buildTemplate(), null, 2) + "\n", "utf8");
    console.log("Created template:", target);
    return;
  }
  const valIdx = args.indexOf("--validate");
  if (valIdx !== -1 && args[valIdx + 1]) {
    const result = validateInput(JSON.parse(fs.readFileSync(path.resolve(args[valIdx + 1]), "utf8")));
    console.log(JSON.stringify(result, null, 2));
    if (!result.ready) process.exitCode = 2;
    return;
  }
  if (args.includes("--checklist")) {
    SKILL_SPEC.checklist.forEach((item, i) => console.log(`${i + 1}. [ ] ${item}`));
    return;
  }
  console.log(JSON.stringify({
    id: SKILL_SPEC.id,
    slug: SKILL_SPEC.slug,
    title: SKILL_SPEC.title,
    category: SKILL_SPEC.category,
    requiredFields: SKILL_SPEC.inputsRequired.map((x) => x.field),
  }, null, 2));
}

if (require.main === module) {
  main();
}

module.exports = { SKILL_SPEC, buildTemplate, validateInput };
