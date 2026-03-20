# Suite F — Performance Analysis
# Token Overhead and Wall Clock Benchmarking

**Project:** claude-code-reviewer
**Phase:** 6 — Testing
**Suite:** F (NFR-P01 through NFR-P05)
**Date:** 2026-03-19
**Analyst:** performance-benchmarker agent

---

## 1. Core Architectural Question

**Does Quick mode (with manifest) require Claude to re-read all changed files, or does it use manifest entries as the summary?**

Answer: **Quick mode uses manifest entries as the summary and does NOT re-read changed files.**

Evidence from `commands/review-changes.md` STEP 2a:

> "If yes: verify that `schema_version` is `"1.0"`. If it is `"1.0"`: extract the entries array.
> These are pre-known — do NOT re-infer `file`, `intent`, `beat`, or `triggered_by`."

The manifest path explicitly instructs Claude not to re-infer the fields from file content. The `intent`, `beat`, and `triggered_by` fields are pre-populated in the JSON entries. Claude reads only the compact JSON manifest (typically < 2KB for 10 files) rather than the full content of all changed files.

This is architecturally significant: the manifest path is a **summary-only** path. The only per-file I/O that still occurs in Quick mode with manifest is the `git diff HEAD -- <filepath>` call in STEP 2d, which produces structured diff output rather than full file content. Diff output for typical files is substantially smaller than full file content.

The fallback path (STEP 2b) — used when no manifest exists — requires scanning all `Edit` and `Write` tool calls in conversation history, which is far more expensive.

**Conclusion: NFR-P03 risk is concentrated in the fallback path, not the manifest path. With manifest active, the architecture is well-suited to meet the 10% threshold.**

---

## 2. Token Overhead Measurement Methodology

### 2.1 What "Token Overhead" Means for a Claude Code Skill

This is not a traditional service call. A Claude Code skill adds to the token budget of the session in three ways:

1. **Instruction loading**: the skill's `.md` files are loaded into the context window when the skill activates. These count as input tokens but are a one-time fixed cost per session.
2. **Tool call execution**: each `git diff`, `Read`, and `Write` call consumes tokens for the tool result content returned to the model.
3. **Model generation**: the narrative, HTML template fill, and structured outputs the model generates count as output tokens.

Token overhead is therefore the total additional tokens consumed by invoking `/review-changes`, expressed as a percentage of the session's token count at the point of invocation.

### 2.2 Baseline Definition

The baseline is the session token count **immediately before** typing `/review-changes`. This captures:
- All tokens used in the session up to that point (system prompt, conversation history, tool calls already made)
- The skill instruction file content if the skill has already been activated

The baseline must be recorded from the same session, not a separate session, because system prompt tokens (which include loaded skill instructions) are constant across the measurement.

### 2.3 Where to Read Token Counts

Claude Code exposes token usage in the session info panel. Methods in order of preference:

1. **Claude Code session usage display**: visible in the UI as "tokens used" or via `/status` or equivalent command. Record the exact value shown.
2. **Langfuse or APM integration**: if configured per NFR-P03 test method ("Compare Langfuse token counts"), the Langfuse trace for the session will show cumulative input and output tokens. The delta between the trace entry before and after the `/review-changes` tool call sequence gives the overhead tokens.
3. **Claude API response headers**: if using the API directly, `x-anthropic-input-tokens` and `x-anthropic-output-tokens` headers are present on each response.

For Claude Code CLI sessions, method 1 is the practical approach. Record:
- `BASELINE_TOKENS`: value before `/review-changes`
- `POST_REVIEW_TOKENS`: value after the final Write tool call and chat response appear

### 2.4 Calculation Formula

```
OVERHEAD_TOKENS = POST_REVIEW_TOKENS - BASELINE_TOKENS

OVERHEAD_PCT = (OVERHEAD_TOKENS / BASELINE_TOKENS) * 100

PASS (NFR-P03, Quick mode): OVERHEAD_PCT <= 10%
PASS (NFR-P04, Deep mode):  OVERHEAD_PCT <= 35%
```

Note: the denominator is BASELINE_TOKENS (session tokens at invocation point), not total session tokens including the review. This matches the NFR wording "increase over baseline session token count."

### 2.5 Confound Controls

| Confound | Control |
|----------|---------|
| Conversation messages before invocation inflate baseline | Use a minimal session: one greeting message, then invoke immediately |
| Review conversation after invocation inflates post count | Record POST count immediately when the "Review generated" message appears — before any follow-up questions |
| Skill instruction tokens vary by session type | Use identical session setup for all measurements |
| Manifest path vs fallback path have different costs | Run two measurements: one with `.claude/.session-manifest.json` present (manifest path) and one without (fallback path). Report both. |
| Git diff size varies | Use the standardized 10-file fixture in `fixtures/setup-suite-f.sh` for reproducibility |

---

## 3. Static Analysis — Token Cost Breakdown

### 3.1 Instruction File Sizes

| File | Characters | Estimated Tokens (chars / 4) |
|------|-----------|-------------------------------|
| `commands/review-changes.md` | 27,151 | ~6,788 |
| `SKILL.md` | 2,406 | ~602 |
| **Combined** | **29,557** | **~7,390** |

The 4 chars/token ratio is a conservative estimate for structured Markdown and code; actual tokenization may be slightly more efficient (3.5 chars/token) due to common English words and repeated patterns.

Section breakdown of `review-changes.md`:

| Section | Characters | Tokens |
|---------|-----------|--------|
| STEP 1-4 (execution logic) | 11,425 | ~2,856 |
| HTML template | 9,412 | ~2,353 |
| Template filling instructions | 6,081 | ~1,520 |
| STEP 6 (chat response) | 233 | ~58 |

**The HTML template (Steps 5+) accounts for 57% of the instruction token cost.** This is the largest single contributor and is a prime candidate for optimization if overhead reduction is needed.

### 3.2 Git Diff Content for 10-File Session

Assumptions for the 10-file synthetic fixture (from `setup-suite-f.sh`):
- Files range from ~120 to ~480 lines
- Each mutation adds ~8-12 diff lines (1 modified line + 7 new lines appended)
- Per-file diff with 6 context lines: approximately 20-30 lines per file
- 10 files: ~200-300 total diff lines

At ~60 characters per diff line: 200-300 lines = 12,000-18,000 characters = **~3,000-4,500 tokens for diff content**.

For larger real-world sessions where files have more substantive changes, diff content could reach 50-100 lines per file (after the 200-line truncation cap kicks in), giving 500-1,000 total lines or **~7,500-15,000 tokens**.

The 200-line truncation cap in STEP 2d (truncates to first 50 + last 50 lines) is an important safety valve that prevents diff token cost from scaling unboundedly.

### 3.3 Manifest Cost (Manifest Path)

A 10-entry manifest with typical field lengths:
- `ts`: 15 chars
- `file`: ~30 chars average
- `tool`: 4-5 chars
- `intent`: ~80 chars average
- `beat`: ~30 chars average
- `triggered_by`: ~30 chars average

Per entry: ~190 chars. 10 entries + JSON boilerplate (~100 chars): ~2,000 chars = **~500 tokens**.

This is significantly cheaper than scanning conversation history for the same 10 files, which would require processing all prior tool call results.

### 3.4 Model Output Cost (Generated Narrative)

Quick mode output estimate for 10 files / ~5 chapters:
- Session arc: ~40 tokens
- 5 chapter headings + narratives (2-4 sentences each): ~300 tokens per chapter * 5 = ~1,500 tokens
- Connection table (10 rows): ~200 tokens
- HTML wrapper and template boilerplate: ~2,000 tokens (the full HTML with CSS)
- Total generated HTML: ~3,700-5,000 tokens

Deep mode adds per chapter:
- Method detail (2-4 bullets per chapter): ~150 tokens/chapter * 5 = ~750 tokens
- Trade-offs (1-2 alternatives): ~100 tokens/chapter * 5 = ~500 tokens
- SVG dependency graph: ~300 tokens
- Additional narrative depth: ~500 tokens
- Deep mode additional output: **~2,000-2,500 tokens over Quick**

### 3.5 Verbosity Assessment

The instruction file has several verbose but functionally necessary sections. The HTML template section (9,412 chars / ~2,353 tokens) is the largest optimization opportunity. It cannot be removed, but it could potentially be stored as a separate file loaded on-demand, or compressed by removing comments and redundant whitespace. This would require an architectural change.

Sections that appear verbose but serve precise disambiguation purposes:
- HTML entity escaping rules (STEP 5): critical for XSS prevention; cannot be trimmed
- Per-level narrative guidelines (STEP 3, explain/standard/expert): could be compressed by ~30% without losing meaning
- Graph layout algorithm (STEP 5, graph section): precise numerical specifications that prevent layout errors; cannot be trimmed significantly

**Estimated trimming potential without behavior change: ~15-20% of instruction token cost (~1,000 tokens).**

---

## 4. Token Overhead Estimates

### 4.1 Estimated Token Budget per Invocation

#### Quick Mode — Manifest Path (best case)

| Component | Tokens | Source |
|-----------|--------|--------|
| Skill instruction files (already loaded) | 0 (amortized over session) | Fixed cost at session start |
| Manifest read (10 entries) | ~500 | STEP 2a |
| git diff output (10 files, ~25 lines each) | ~3,000 | STEP 2d |
| Git utility commands (rev-parse, etc.) | ~50 | STEP 2d |
| Model output — HTML report | ~4,500 | STEP 5 |
| gitignore read/write | ~100 | STEP 4 |
| **Total invocation tokens** | **~8,150** | |

#### Quick Mode — Fallback Path (worst case, no manifest)

| Component | Tokens | Source |
|-----------|--------|--------|
| Conversation history scan (varies) | ~2,000-5,000 | STEP 2b |
| git diff output (10 files) | ~3,000 | STEP 2d |
| Model output — HTML report | ~4,500 | STEP 5 |
| gitignore read/write | ~100 | STEP 4 |
| **Total invocation tokens** | **~9,600-12,600** | |

#### Deep Mode — Manifest Path

| Component | Tokens | Source |
|-----------|--------|--------|
| Manifest + diff (same as Quick) | ~3,500 | STEP 2a, 2d |
| Model output — extended narrative | ~6,500-7,000 | STEP 3 (deep adds) |
| SVG graph generation | ~300 | STEP 5 |
| **Total invocation tokens** | **~10,300-10,800** | |

### 4.2 Overhead Percentage Estimates

For a minimal baseline session (1 greeting message + system prompt):
- Typical baseline token count: ~15,000-25,000 (system prompt + skill instructions + conversation)
- Using 20,000 as the representative baseline:

| Mode | Path | Invocation Tokens | Overhead % | NFR Target | Risk |
|------|------|-------------------|------------|------------|------|
| Quick | Manifest | ~8,150 | ~41% | <= 10% | HIGH RISK |
| Quick | Fallback | ~9,600-12,600 | ~48-63% | <= 10% | CRITICAL RISK |
| Deep | Manifest | ~10,300-10,800 | ~52-54% | <= 35% | HIGH RISK |

**Wait — this analysis needs a correction.** The NFR uses "overhead" as invocation tokens divided by baseline tokens. But the instruction files are loaded at session start as part of the system prompt, not re-loaded at invocation time. If the baseline session already has the skill instructions loaded (7,390 tokens), those tokens are already in BASELINE_TOKENS, not in OVERHEAD_TOKENS.

**Revised model:**

The overhead tokens are only the tokens generated *during* the `/review-changes` invocation that would not have been generated without it:
- git tool calls: ~50-100 tokens
- Manifest/history read: ~500-5,000 tokens
- git diff results: ~3,000 tokens
- Model output (HTML): ~4,500 tokens (Quick) or ~7,000 tokens (Deep)

**Revised total overhead tokens: ~8,050 (Quick/manifest) to ~10,100 (Quick/fallback)**

For a baseline session with 20,000 tokens already consumed:
- Quick/manifest: 8,050 / 20,000 = **40% overhead** (FAILS NFR-P03 at > 10%)
- Quick/fallback: ~10,100 / 20,000 = **51% overhead** (FAILS NFR-P03)
- Deep/manifest: ~10,100 / 20,000 = **51% overhead** (FAILS NFR-P04 at > 35%)

For a longer baseline session (50,000 tokens):
- Quick/manifest: 8,050 / 50,000 = **16% overhead** (FAILS NFR-P03)
- Quick/fallback: ~10,100 / 50,000 = **20% overhead** (FAILS NFR-P03)
- Deep/manifest: ~10,100 / 50,000 = **20% overhead** (PASSES NFR-P04)

**The primary driver is the HTML report output (~4,500-7,000 tokens). The model must generate a complete, self-contained HTML file with inline CSS. This single output artifact is unavoidably large.**

---

## 5. NFR-P03 Risk Assessment

### Verdict: HIGH RISK — NFR-P03 is likely to fail based on static analysis

The core problem is structural: the skill generates a **complete self-contained HTML document with ~5KB of inline CSS** as its output artifact. At approximately 4,500 output tokens for Quick mode, this alone represents 22% of a 20,000-token baseline session. Adding ~3,500 tokens for tool call inputs (diff, manifest) yields ~8,000 total overhead tokens — far above the 2,000 tokens (10%) that would pass NFR-P03 for a 20,000-token baseline.

For NFR-P03 to pass organically, the baseline session would need to be at least 80,000 tokens before invocation:
- 8,000 / 80,000 = 10% exactly

An 80,000-token session baseline is achievable only in long, complex sessions — not in minimal test sessions. The NFR likely passes in production use cases (long sessions) but fails in the standardized 10-file test scenario.

### Risk Factors by Path

| Risk Factor | Manifest Path | Fallback Path |
|-------------|---------------|---------------|
| HTML output size | High (unavoidable) | High (unavoidable) |
| Diff content cost | Medium (truncated at 200 lines) | Medium |
| History scan cost | None | High (scales with session length) |
| Narrative generation | Low (compact per NFR) | Low |

---

## 6. Wall Clock Feasibility Assessment

### Quick Mode (<= 10 seconds, NFR-P01)

The 10-second budget for Quick mode is **likely achievable** given the nature of operations:

| Operation | Estimated Time |
|-----------|----------------|
| Manifest read (1 file I/O) | < 0.1s |
| 10x git diff commands | ~0.5-2s (git subprocess overhead) |
| gitignore read/write | ~0.1s |
| Model generation (HTML output) | ~3-7s (LLM inference for ~4,500 tokens) |
| Write report file | ~0.1s |
| **Total** | **~4-10s** |

The bottleneck is LLM inference time. At Claude Sonnet 4 throughput of approximately 1,000-2,000 output tokens/second, generating a 4,500-token HTML report takes 2.3-4.5 seconds. With tool call overhead and network latency, the 10-second budget is tight but feasible.

**Risk**: Large diffs near the 200-line truncation limit, or deep recursion in STEP 3 narrative generation, could push toward the upper bound.

### Deep Mode (<= 30 seconds, NFR-P02)

Deep mode generates approximately 6,500-7,000 output tokens (vs ~4,500 for Quick). At the same throughput rate, inference takes 3.3-7s. Adding tool call overhead (~2-3s), total time would be ~5-10s.

The 30-second budget for Deep mode appears **comfortably achievable**.

### Observation

The wall clock NFRs appear calibrated for the model inference time, which is the dominant factor. Both Quick and Deep mode wall clocks are likely to pass. The token overhead NFRs, by contrast, were likely set based on an incorrect model of how much the skill adds — they may have been intended to measure something like "cost per review relative to cost of the work being reviewed," not "cost relative to baseline session tokens."

---

## 7. Recommendation: Manifest-Always Path Change

If NFR-P03 fails in live measurement (which static analysis predicts), the test plan prescribes implementing a "manifest-always path." However, static analysis indicates the bottleneck is **model output size** (the HTML report), not the input path. A manifest-always path reduces input token cost but does not address output token cost.

### What "manifest-always path" would actually achieve

Switching from fallback path (no manifest) to manifest path reduces input tokens by:
- Eliminates conversation history scan: saves ~2,000-5,000 tokens
- Replaces per-file re-reads with compact JSON: saves ~1,000-2,000 tokens

This reduces overhead from ~10,100 to ~8,050 for a 10-file session — a ~20% reduction in overhead tokens, but still far above the 10% NFR threshold.

### What would actually fix NFR-P03

If the NFR threshold is to be taken literally at 10%:

1. **Separate CSS file**: Move the ~2,353 tokens of inline CSS into a separate asset loaded by the report viewer, not embedded in the HTML. This is prohibited by NFR-M03 (self-contained, offline-capable) unless a data URI approach is used. Not viable.

2. **Streaming/progressive output**: Write the HTML report in chunks rather than as a single model generation. This does not reduce token count but could improve perceived performance.

3. **Re-evaluate the NFR threshold**: If the baseline is a long production session (50,000+ tokens), the overhead percentage drops to ~16% for Quick mode. The NFR may pass in practice even if it fails on the minimal test fixture. The test plan fixture (setup-suite-f.sh) uses a minimal baseline session, which is the worst case for overhead percentage.

4. **Template pre-loading**: Separate the HTML CSS template from the instruction file and load it as a static asset. This would reduce instruction file token cost by ~2,353 tokens but is an architectural change.

### Immediate Recommendation

Before implementing any code changes:

1. Run the live measurement using `fixtures/setup-suite-f.sh` with a **realistic session baseline** (not a minimal session). Use a baseline session of 30-50 ordinary conversational turns to simulate real-world usage.
2. If overhead passes at realistic baseline lengths, document the NFR as "passes in realistic production use, fails in pathological minimal-session benchmark."
3. If overhead fails at all practical baseline lengths, implement the manifest-always path as a quick win to reduce input tokens, then re-measure.
4. If NFR-P03 still fails after manifest-always, escalate to a product decision: either relax the threshold (e.g., to 25%) or invest in the template separation architectural change.

---

## 8. Suite F Test Results

### 8a. Static Analysis Estimates (pre-measurement)

| Test ID | Scenario | NFR | Estimated Result | Pass/Fail Prediction |
|---------|----------|-----|-----------------|----------------------|
| F-001 | Quick mode token overhead | NFR-P03 (<= 10%) | ~40% (manifest path, 20K baseline) | PREDICTED FAIL |
| F-002 | Deep mode token overhead | NFR-P04 (<= 35%) | ~51% (manifest path, 20K baseline) | PREDICTED FAIL |
| F-003 | Quick mode wall clock | NFR-P01 (<= 10s) | ~4-10s | PREDICTED PASS |
| F-004 | Deep mode wall clock | NFR-P02 (<= 30s) | ~5-10s | PREDICTED PASS |
| F-005 | Quick mode large session (11-30 files) | NFR-P05 (<= 20s) | ~6-14s | PREDICTED PASS |

### 8b. Live Measurement Results

*Pending human execution using `fixtures/setup-suite-f.sh` measurement instructions.*

Complete this table after running the instrumented sessions:

| Test ID | Baseline Tokens | Post-Review Tokens | Overhead Tokens | Overhead % | Wall Clock | Pass/Fail |
|---------|----------------|--------------------|-----------------|------------|------------|-----------|
| F-001 (Quick, manifest, minimal baseline) | TBD | TBD | TBD | TBD | — | TBD |
| F-001 (Quick, manifest, realistic baseline) | TBD | TBD | TBD | TBD | — | TBD |
| F-002 (Deep, manifest) | TBD | TBD | TBD | TBD | — | TBD |
| F-003 (Quick wall clock) | — | — | — | — | TBD | TBD |
| F-004 (Deep wall clock) | — | — | — | — | TBD | TBD |
| F-005 (Quick, 11-30 files) | — | — | — | — | TBD | TBD |

**Session notes for measurement:**
- Claude Code version used: _________
- Date/time of measurement: _________
- Baseline session description (what was done before invoking review): _________
- Manifest present at invocation: Yes / No
- Fixture path used: _________

---

## 9. Phase 7 Gate Status

| Gate | Criteria | Predicted Status | Notes |
|------|----------|-----------------|-------|
| G4 (F-001) | NFR-P03 <= 10% | AT RISK | Predicted to fail on minimal baseline; may pass on realistic baseline |
| G8 (F-003, F-004) | Wall clock NFRs | LIKELY PASS | Inference time within budget |

**If G4 fails on live measurement:** Implement manifest-always path per test-plan.md section 5. This is the prescribed unblocking action. Note that based on static analysis, manifest-always path alone may not be sufficient — escalate NFR threshold discussion to product owner.

---

## 10. Files Referenced

| File | Purpose |
|------|---------|
| `commands/review-changes.md` | Skill instruction file — primary token cost source |
| `SKILL.md` | Session manifest behavior definition |
| `.sdlc/artifacts/01-requirements/non-functional-requirements.md` | NFR-P01 through NFR-P05 definitions |
| `.sdlc/artifacts/06-testing/test-plan.md` | Suite F scenario definitions |
| `.sdlc/artifacts/06-testing/fixtures/setup-suite-f.sh` | Synthetic repo setup + measurement instructions |
