---
name: llm-tool-calling-agent-design
description: >-
  Use when: Building an agent that invokes external APIs, databases, or internal services via function/tool calling. Engineers reliable LLM tool-calling agents with unambiguous tool schemas, idempotency guarantees, structured error feedback, loop termination bounds, and state-machine control. Produces: Typed tool schemas with strict parameter descriptions and risk tags. | Kích hoạt khi cần: Thiết kế vòng lặp gọi Tool tất định và phục hồi lỗi cho Agent - Xây dựng agent gọi công cụ đáng tin cậy với schema tool rõ ràng, đảm bảo idempotency, phản hồi lỗi có cấu trúc, giới hạn vòng lặp và kiểm soát theo máy trạng thái..
---

# Designing Deterministic Tool Calling Loops and Error Recovery (Thiết kế vòng lặp gọi Tool tất định và phục hồi lỗi cho Agent)

> **Language Rule / Quy tắc ngôn ngữ:** Respond in the user's language (English or Vietnamese) or bilingually when requested.
> **Category / Danh mục:** AI, LLM & Agent Engineering | **Repository:** `vbc-official/llm-tool-calling-agent-design`
> **VI Summary:** Xây dựng agent gọi công cụ đáng tin cậy với schema tool rõ ràng, đảm bảo idempotency, phản hồi lỗi có cấu trúc, giới hạn vòng lặp và kiểm soát theo máy trạng thái.

## 1. When to Use / Khi nào kích hoạt
- Building an agent that invokes external APIs, databases, or internal services via function/tool calling.
- Fixing agents that enter infinite retry loops, hallucinate tool parameters, or fail silently on API errors.
- Designing safe execution boundaries for read vs. write tool operations.

## 2. Core Principles & Standards / Nguyên tắc & Tiêu chuẩn
- Treat tool definitions as public API contracts: clear names, minimal parameters, strict types, and explicit failure modes.
- Return actionable, structured error messages to the model so it can self-correct rather than crashing or guessing.
- Enforce hard step budgets, cycle detection, and idempotency keys on every mutating tool call.
- Prefer deterministic code workflows over open-ended agent loops whenever the execution graph is known upfront.

## 3. Required Inputs / Dữ liệu đầu vào
| Input Field | Requirement & Format |
| :--- | :--- |
| **Tool Inventory** | List of backend functions/APIs, parameter schemas, and whether each is read-only or mutating. |
| **Loop Budget & SLA** | Maximum tool-call turns, per-tool timeout, and total request wall-clock budget. |
| **Error Taxonomy** | Expected transient (429, 503) vs. permanent (400, 403, 404) error types. |
| **State Persistence** | Where intermediate tool results and idempotency keys are stored across turns. |

## 4. Step-by-Step Workflow / Quy trình thực hiện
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

## 5. Rules, Formulas & Guardrails / Quy tắc kiểm soát
- Step Budget Formula: Set `max_steps = expected_happy_path_steps * 2 + 2` to allow limited error recovery without runaway loops.
- Tool-Count Ceiling: Keep simultaneously bound tools <= 15; use dynamic tool routing or sub-agents if the system has dozens of tools.
- No Raw Stack Traces: Never return raw internal stack traces or SQL errors to the model or end user; map them to sanitized error codes.

## 6. Common Pitfalls & Verification Checklist / Lỗi thường gặp & Checklist nghiệm thu
### Common Pitfalls to Avoid
- [!] Exposing 40+ overlapping tools at once, causing the model to pick wrong tools or hallucinate parameters.
- [!] Returning plain 'Error 500' strings with no guidance on whether to retry, change arguments, or abort.
- [!] Allowing unbounded `while (!done)` loops without duplicate-call detection or token caps.

### Verification Checklist
- [ ] Typed tool schemas with strict parameter descriptions and risk tags.
- [ ] Structured error envelope mapper for transient vs. validation errors.
- [ ] Loop controller with `max_steps`, timeout, and duplicate-call circuit breaker.
- [ ] Integration test suite covering tool failure recovery and idempotency.
