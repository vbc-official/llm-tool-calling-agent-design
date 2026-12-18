# Designing Deterministic Tool Calling Loops and Error Recovery (Thiết kế vòng lặp gọi Tool tất định và phục hồi lỗi cho Agent)

> **Category / Danh mục:** AI, LLM & Agent Engineering | **Repository:** `vbc-official/llm-tool-calling-agent-design` | **License:** MIT

- **EN:** Engineers reliable LLM tool-calling agents with unambiguous tool schemas, idempotency guarantees, structured error feedback, loop termination bounds, and state-machine control.
- **VI:** **Thiết kế vòng lặp gọi Tool tất định và phục hồi lỗi cho Agent** - Xây dựng agent gọi công cụ đáng tin cậy với schema tool rõ ràng, đảm bảo idempotency, phản hồi lỗi có cấu trúc, giới hạn vòng lặp và kiểm soát theo máy trạng thái.

---

## 1. Overview & Core Capabilities / Tổng quan & Chức năng

This bilingual SEO skill equips AI agents and practitioners with a complete, repeatable execution workflow for **Designing Deterministic Tool Calling Loops and Error Recovery** (**Thiết kế vòng lặp gọi Tool tất định và phục hồi lỗi cho Agent**):
1. **Input Schema Enforcement / Kiểm tra đầu vào:** Validates 4 required input fields before execution begins.
2. **Structured 5-Step Workflow / Quy trình 5 bước chuẩn:** Guides execution from discovery and standards checks through final deliverable generation.
3. **Guardrails & Quality Gate / Kiểm soát chất lượng:** Enforces domain rules, highlights common failure modes, and provides a 4-item verification checklist.

## 2. When to Use & Sample Prompts / Khi nào sử dụng & Câu lệnh mẫu

- Building an agent that invokes external APIs, databases, or internal services via function/tool calling.
- Fixing agents that enter infinite retry loops, hallucinate tool parameters, or fail silently on API errors.
- Designing safe execution boundaries for read vs. write tool operations.

**Sample Prompts (EN / VI):**
- *"Use `llm-tool-calling-agent-design` to execute Designing Deterministic Tool Calling Loops and Error Recovery for my current project."*
- *"Áp dụng skill `llm-tool-calling-agent-design` (Thiết kế vòng lặp gọi Tool tất định và phục hồi lỗi cho Agent) cho dự án hiện tại và xuất checklist nghiệm thu."*
- *"Generate the required input template and verification checklist for Designing Deterministic Tool Calling Loops and Error Recovery."*

## 3. Core Principles & Standards / Nguyên tắc & Tiêu chuẩn

- Treat tool definitions as public API contracts: clear names, minimal parameters, strict types, and explicit failure modes.
- Return actionable, structured error messages to the model so it can self-correct rather than crashing or guessing.
- Enforce hard step budgets, cycle detection, and idempotency keys on every mutating tool call.
- Prefer deterministic code workflows over open-ended agent loops whenever the execution graph is known upfront.

## 4. Required Inputs / Dữ liệu đầu vào

| Input Field | Requirement & Format |
| :--- | :--- |
| **Tool Inventory** | List of backend functions/APIs, parameter schemas, and whether each is read-only or mutating. |
| **Loop Budget & SLA** | Maximum tool-call turns, per-tool timeout, and total request wall-clock budget. |
| **Error Taxonomy** | Expected transient (429, 503) vs. permanent (400, 403, 404) error types. |
| **State Persistence** | Where intermediate tool results and idempotency keys are stored across turns. |

**Sample JSON Payload (`input.json`):**
```json
{
  "Tool Inventory": "<List of backend functions/APIs, parameter schema>",
  "Loop Budget & SLA": "<Maximum tool-call turns, per-tool timeout, and t>",
  "Error Taxonomy": "<Expected transient (429, 503) vs. permanent (400>",
  "State Persistence": "<Where intermediate tool results and idempotency >"
}
```

## 5. Step-by-Step Workflow / Quy trình thực hiện từng bước

### Step 1: Design Clean, Non-Overlapping Tool Contracts
  - Keep active tools per turn small (ideally <= 12) and merge near-duplicate tools to prevent parameter confusion.
  - Write parameter descriptions that state exact formats (for example, ISO-8601 date, lowercase currency code) and valid examples.

### Step 2: Classify Tools by Side-Effect Risk
  - Tag every tool as `read_only`, `idempotent_write`, or `destructive_write`.
  - Require an `idempotency_key` parameter or harness-generated request ID on all write tools to prevent duplicate mutations on retries.

### Step 3: Implement Structured Tool Error Envelopes
  - Catch tool exceptions and return JSON `{ "ok": false, "error_type": "validation|not_found|rate_limit|auth", "message": "...", "retryable": true|false }`.
  - Include corrective hints in validation errors (for example, 'invalid status; allowed values: open, closed') so the model can fix arguments on the next turn.

### Step 4: Enforce Loop Guards and Cycle Detection
  - Cap total agent iterations (`max_steps`, typically 6 to 15) and total wall-clock timeout.
  - Hash `(tool_name, normalized_args)` per run and abort or warn if the model repeats the exact same failing call twice.

### Step 5: Truncate and Summarize Large Tool Payloads
  - Cap raw tool output size before appending to conversation history (for example, max 4,000 tokens or top 20 rows with total count metadata).
  - Provide a graceful fallback response summarizing completed steps if the step budget is exhausted.

## 6. Rules, Formulas & Guardrails / Quy tắc & Định mức kiểm soát

- Step Budget Formula: Set `max_steps = expected_happy_path_steps * 2 + 2` to allow limited error recovery without runaway loops.
- Tool-Count Ceiling: Keep simultaneously bound tools <= 15; use dynamic tool routing or sub-agents if the system has dozens of tools.
- No Raw Stack Traces: Never return raw internal stack traces or SQL errors to the model or end user; map them to sanitized error codes.

## 7. Common Pitfalls & Verification Checklist / Lỗi thường gặp & Checklist nghiệm thu

### Common Pitfalls to Avoid
- [!] Exposing 40+ overlapping tools at once, causing the model to pick wrong tools or hallucinate parameters.
- [!] Returning plain 'Error 500' strings with no guidance on whether to retry, change arguments, or abort.
- [!] Allowing unbounded `while (!done)` loops without duplicate-call detection or token caps.

### Verification Checklist
- [ ] Typed tool schemas with strict parameter descriptions and risk tags.
- [ ] Structured error envelope mapper for transient vs. validation errors.
- [ ] Loop controller with `max_steps`, timeout, and duplicate-call circuit breaker.
- [ ] Integration test suite covering tool failure recovery and idempotency.

## 8. Installation & Repository Layout / Hướng dẫn Cài đặt & Cấu trúc Kho

### Quick Install / Cài đặt nhanh
```bash
git clone https://github.com/vbc-official/llm-tool-calling-agent-design.git
```

- **Antigravity Plugin:** Copy this repository into `%USERPROFILE%\.gemini\config\plugins\llm-tool-calling-agent-design` (Windows) or `~/.gemini/config/plugins/llm-tool-calling-agent-design` (macOS/Linux).
- **Standalone Skill (Antigravity / Claude Code / Codex / Cursor / Gemini CLI):** Copy `skills/llm-tool-calling-agent-design/` into `.agents/skills/llm-tool-calling-agent-design` or `.claude/skills/llm-tool-calling-agent-design`.

### Repository Layout / Cấu trúc tệp
```text
llm-tool-calling-agent-design/
├── SKILL.md                              # Bilingual EN/VI agent instruction specification
├── skills/llm-tool-calling-agent-design/SKILL.md         # Plugin-compatible skill path
├── plugin.json                           # Antigravity plugin manifest
├── README.md                             # Bilingual EN/VI user & SEO guide
└── assets/icon.svg
```

## License / Giấy phép

MIT License - Copyright (c) 2026 Vietnam Enterprise Community Development Co., Ltd. (VBC).
