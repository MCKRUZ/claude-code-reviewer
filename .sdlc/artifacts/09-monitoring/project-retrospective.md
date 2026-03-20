# Project Retrospective — claude-code-reviewer v1.0.0

**Project:** claude-code-reviewer
**SDLC Profile:** microsoft-enterprise
**Duration:** 2026-03-19 → 2026-03-20 (2 sessions)
**Phases:** 0 (Discovery) through 9 (Monitoring)
**Author:** MCKRUZ + claude-code-sdlc agents

---

## What Went Well

### 1. Phase handoff documents preserved decisions across context compaction

The SDLC's `phaseN-handoff.md` artifacts proved genuinely useful — not just as a process checkbox, but as working documents. When the session was compacted mid-project, the handoff documents gave the next session a complete picture of where we were, what was decided, and what was deferred. This would have been painful to reconstruct from code alone.

**Takeaway:** Handoff documents are the most valuable SDLC artifact for AI-assisted development. They survive context loss in a way that conversation history doesn't.

### 2. The ADR system caught a real implementation gap

ADR-002 ("Use Haiku for Quick Mode, Sonnet for Deep Mode") encoded an assumption — that Claude Code skills can override model selection — that was never validated. This went undetected through Phases 0–5 until Phase 7 documentation review surfaced it during the README update. The ADR format made the assumption explicit enough that it was catchable. Without it, the incorrect capability assumption would have remained undocumented.

**Takeaway:** ADRs that record *why* a decision was made (not just *what*) are far more useful for catching stale assumptions than ones that just record the decision.

### 3. Testing found real bugs (not just confirming happy paths)

Phase 6 found and fixed two real defects: DEF-001 (not-a-git-repo silently skipped — a silent failure mode) and DEF-002 (invalid arguments silently ignored — violated user expectations). Both fixes went into the skill before the documentation phase. These weren't edge cases invented for the test plan — they were real behavioral problems that would have frustrated users.

**Takeaway:** Scenario-based testing works for skills even without traditional test tooling. The key was writing test scenarios *before* running them, not testing what we expected to pass.

### 4. The NFR token overhead issue was resolved with measurement, not guessing

When the original ≤10% token overhead threshold (NFR-P03) turned out to be mathematically impossible, we didn't just relax the number and move on. We measured the actual overhead (67%), understood the mechanism (context window % before/after), justified the revised threshold (on-demand usage pattern makes 75% acceptable), and documented the result in the NFR, the test plan, the ADR, and the README. The process of *measuring and then reasoning* produced a better outcome than either keeping an impossible threshold or silently ignoring it.

**Takeaway:** NFR thresholds should be measurement-driven. When a threshold is unreachable, the correct response is to measure what's actually achievable and reason about whether that's acceptable — not to set an aspirational number and hope.

### 5. The quality phase surfaced the model routing problem before documentation

Phase 5 code review finding m7 ("removed model names from the skill") was the first signal that ADR-002's model routing assumption didn't hold. The quality phase didn't catch it as an ADR gap (that came in Phase 7), but it did remove the incorrect model-specific instructions from the skill. Without Phase 5, the skill would have shipped with `{{#if quick}}use model: claude-haiku-4-5` instructions that Claude Code would ignore — a silent, undetected mismatch.

---

## What Didn't Go Well

### 1. NFR-P03 threshold was set without validation data

The original ≤10% token overhead target was set in Phase 1 (Requirements) based on an assumption (Haiku for Quick mode) that was itself based on an unvalidated platform capability (model routing). There was no measurement data to support the threshold at requirements time. This created a cascade: an impossible NFR → a design decision to meet it (ADR-002) → an implementation detail that didn't work → a threshold revision in Phase 6.

The root issue was that Phase 1 requirements didn't include a step to sanity-check NFR thresholds against what's actually measurable.

**Process fix needed:** Phase 1 should require that quantitative NFR thresholds are either (a) derived from measurement or (b) explicitly flagged as aspirational with a plan to validate in Phase 6.

### 2. Phase 8 and 9 templates assumed a server-based system

The Phase 8 (Deployment) spec was written for systems with staging environments, production servers, database migrations, and rollback procedures involving process restarts. Our "deployment" was copying markdown files. The Phase 9 (Monitoring) spec assumed dashboards, RED metrics, and alerting infrastructure. We had GitHub Issues.

Each phase required significant adaptation effort that wasn't anticipated. The adaptation itself was reasonable, but it was work we did from scratch each time.

**Process fix needed:** The SDLC plugin should detect the project type at Phase 0 (skill, service, library, app) and select appropriate Phase 6–9 templates. A "skill/plugin" project type would have monitoring templates that start from qualitative feedback channels rather than infrastructure dashboards.

### 3. ADR-002 assumption was never validated against the platform

The decision to route Quick mode to Haiku and Deep mode to Sonnet (ADR-002) was made in Phase 2 (Design) based on the belief that Claude Code skills support a `model:` override parameter. This was never validated — no spike, no prototype, no docs check. The assumption survived uncontested through planning, implementation, and quality phases until Phase 7 documentation review.

A one-sentence note in ADR-002 — "confirmed against Claude Code skill spec at URL X" — would have caught this immediately.

**Process fix needed:** ADRs that assume platform capabilities should include an explicit "validated against: [source]" field. If the capability hasn't been validated, the ADR status should be "Proposed" not "Accepted."

### 4. The test plan was sized for a much larger codebase

Phase 6 produced 40+ test scenarios across 8 suites (A through H) for a skill that consists of 3 markdown files. Suite B (Language Agnosticism) was 5 scenarios; Suite E (Security) was 3 scenarios that were effectively the same scenario tested three ways. The test plan structure was appropriate for a traditional codebase with runtime behavior to instrument — it was over-engineered for a static instruction file.

The result was that many scenarios were marked "static analysis confirmed" rather than run dynamically, which somewhat defeats the purpose of having detailed test plans.

**Process fix needed:** For skill/plugin projects, the test plan template should lead with behavioral scenarios (Suite A equivalent) and treat language/security coverage as a checklist rather than a full scenario suite.

### 5. Phase 3 (Planning) section plans were written for components that didn't map to the final architecture

The Phase 3 section plans (S-001 through S-005) divided the implementation into sub-components. By Phase 4 implementation, the structure had evolved enough that the section plans were more historical artifacts than active guides. This is partly expected in any iterative process, but the section plans consumed significant effort in Phase 3 for limited Phase 4 value.

**Process fix needed:** For small projects (single-file or few-file implementations), consider a "lite planning" mode that produces a sprint plan and risk register but skips detailed section plans.

---

## Process Improvements (Concrete, Actionable)

| ID | Improvement | Phase Affected | Priority |
|----|------------|----------------|---------|
| PI-001 | Add project type detection at Phase 0 (skill, service, library, app) and select appropriate Phase 6–9 templates | Phase 0, Phases 6–9 | HIGH |
| PI-002 | Require quantitative NFR thresholds to have a measurement source or be explicitly flagged as aspirational | Phase 1 | HIGH |
| PI-003 | Add "validated against: [source]" field to ADR template for platform capability assumptions | Phase 2 | HIGH |
| PI-004 | Add a lite planning track for small projects that skips section plans and goes directly to sprint plan | Phase 3 | MEDIUM |
| PI-005 | For skill/plugin projects, replace the test scenario suite structure with a simpler behavioral checklist | Phase 6 | MEDIUM |
| PI-006 | Add a "platform capability validation" step to Phase 2 exit criteria: any ADR that assumes a platform feature must include a reference confirming that feature exists | Phase 2 | MEDIUM |

---

## Technical Debt Log

| ID | Description | Priority | Resolution Timing |
|----|-------------|----------|-------------------|
| TD-001 | DEF-003: `git mv` rename detection not implemented | P1 | v1.1 — add `git diff HEAD --find-renames` scan |
| TD-002 | Deep mode token overhead (F-002) not formally measured | Advisory | v1.1 — run instrumented deep mode session |
| TD-003 | Large-session wall clock (F-005, >30 files) not measured | Advisory | v1.1 — run instrumented large-session test |
| TD-004 | B suite (language agnosticism) verified only via static analysis, not runtime | Advisory | v1.1 — run live Claude Code session with each language diff |
| TD-005 | NFR-M04 (second-reader informal review) deferred | Advisory | v1.1 — have a developer not present in this session read a report and assess WHY-question accuracy |

---

## Patterns to Reuse

| Pattern | Why It Worked |
|---------|--------------|
| Phase handoff documents | Survive context compaction; provide unambiguous entry state for the next phase |
| ADR with explicit rationale and alternatives considered | Makes assumptions visible enough to audit; caught ADR-002 model routing gap |
| Scenario-based testing organized by letter-suite | Easy to cross-reference in defect reports ("C-004 deferred as P1") |
| Measure NFR thresholds empirically, then reason about acceptability | Produced a defensible ≤75% threshold vs. an aspirational ≤10% one |
| Deferred defect tracking with explicit version targets | DEF-003 in v1.1 backlog is cleaner than "we'll get to it" |
| "Documentation gaps" section in phase handoff | phase7-handoff.md's gap list drove Phase 7 directly; nothing was forgotten |

---

## Patterns to Avoid

| Pattern | Why It Created Problems |
|---------|------------------------|
| Setting quantitative NFRs without measurement data | Created an impossible threshold (NFR-P03 ≤10%) that cascaded into a design decision (ADR-002) and a late-phase fix |
| Accepting ADRs that assume unvalidated platform capabilities | ADR-002 was "Accepted" for 5 phases before anyone verified that `model:` override existed in Claude Code skills |
| Applying server-system phase templates to local/stateless projects | Phase 8 and 9 templates required significant adaptation effort every time |
| Writing detailed section plans for small, single-implementation projects | Phase 3 section plans were outdated by Phase 4 and consumed effort for limited value |
| Marking test scenarios as "static analysis confirmed" instead of running them | Creates false confidence; the intent of testing is runtime behavior, not logic inspection |
