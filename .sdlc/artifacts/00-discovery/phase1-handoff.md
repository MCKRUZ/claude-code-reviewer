# Phase 1 Handoff — Discovery → Requirements

## Discovery Summary

1. **The problem is a comprehension gap that scales with AI complexity.** It's not that Claude never explains — it's that as AI handles more complexity, the developer's ability to track changes manually can't keep up.
2. **Any undictated change needs explanation.** The trigger isn't volume — it's authorship. If Claude made a decision the developer didn't specify, that decision needs to be explained.
3. **Three coping behaviors exist today, all inadequate:** trust-and-move-on (risk), read-the-diff (slow), ask-Claude-follow-up (token cost + flow break). The tool replaces all three.
4. **The cross-file connection view is the core v1 value.** This was explicitly named as the ONE thing v1 must nail. Everything else can be rough; this cannot.
5. **Token overhead is the kill constraint.** If overhead is noticeable, the tool gets disabled. Architecture must be designed around this from day one — it is not an optimization for later.
6. **Output format: self-contained HTML report opening in browser.** Secondary desires: diff-with-explanation side-by-side view, portability for sharing. All are compatible with HTML.
7. **The tool must explain, not judge.** No scoring, no grading — information only. Developer makes the call.
8. **v1 scope is tightly bounded.** Out: GitHub/PR integration, historical search, team collaboration. In: the core narrative + HTML report + cross-file connections.
9. **Toggle is required.** Always-on is acceptable only if it can be turned off instantly.
10. **This is a public Claude Code plugin, not a personal script.** Designed for any developer using Claude Code — language-agnostic, stack-agnostic, zero-setup.

---

## Decisions Made

| Decision | Rationale |
|----------|-----------|
| v1 = on-demand skill (slash command) | Simplest delivery; avoids always-on token overhead; developer controls when it runs |
| Primary output = self-contained HTML report | Explicitly required; must be richer than CLI; HTML is portable, browser-openable, shareable |
| Source of truth = git diff | Authoritative record of what actually changed; avoids relying on Claude's self-report |
| Cross-file connection view is v1 non-negotiable | Stakeholder named this as the single must-nail feature |
| Token overhead is the kill constraint, not a nice-to-have | Stakeholder explicitly confirmed: if it noticeably increases token cost, it gets disabled |
| AI explains, never grades | Stakeholder requirement; trust and adoption depend on neutrality |
| Language/stack agnostic from day one | Tool is for any Claude Code developer, not a specific stack |

---

## Open Questions for Phase 1

1. **Token budget mechanism:** The kill constraint is "minimal overhead" — but what architecture delivers that? Options: (a) diff summarization before narrative pass, (b) structured prompt with strict output limits, (c) use a smaller/faster model for narrative generation, (d) incremental caching. This is the most critical architecture decision in Phase 1.

2. **Cross-file connection representation:** What does the connection view actually look like in the HTML? A prose summary? A dependency table? A visual graph? The stakeholder liked the idea of a diff-with-explanation side-by-side view — how does the connection map fit alongside per-file explanations?

3. **Trigger mechanism:** The toggle is "on/off" — but what does that mean in practice? A config flag in the skill? A session-level command? Does the tool run automatically at the end of every Claude session when on, or only when explicitly invoked?

4. **Output location:** Where is the HTML written and how does it open? Options: `.claude/reviews/YYYYMMDD-HHMMSS.html` opened in default browser, temp file, or embedded in project root? Needs a naming and storage convention.

5. **Scope of a "session":** What counts as one review? All uncommitted changes? Changes since the last report? A specific git commit range? The answer changes the `git diff` command used and the narrative scope.

6. **Proportional depth algorithm:** How does the tool decide when to give a 1-line explanation vs. a full paragraph? Is this rules-based (lines changed > N = deep), AI-judged, or user-configurable?

---

## Risks to Monitor

| Risk | Probability | Impact | Mitigation |
|------|------------|--------|------------|
| Token overhead exceeds acceptable threshold | High | Critical — tool gets disabled | Design architecture around token budget from the start; prototype and measure before committing to approach |
| Cross-file connection logic is shallow or wrong | Medium | High — core value prop fails | Invest heavily in the connection detection logic; test on real multi-file sessions |
| HTML output is too verbose / hard to navigate | Medium | Medium — tool is used less | Define output structure contract in Phase 1 before writing narrative generation |
| "Works on my stack" bias in development | Medium | Medium | Explicitly test on 3+ different stacks (Python, TypeScript, C# minimum) |
| Scope creep into always-on hook | Low | Low-Medium | Constitution explicitly scopes v1 to on-demand; track as Phase 3 decision point |

---

## Suggested Starting Point for Phase 1

**Start with the output contract, not the input processing.**

Define exactly what the HTML report contains and looks like before writing any requirements for how it's generated. Work backwards:
1. Design the HTML report structure (sections, layout, what a cross-file connection entry looks like)
2. From the report, derive the data model (what data is needed to populate it)
3. From the data model, derive the processing pipeline (how to get that data from a git diff)
4. From the pipeline, derive the token strategy (how to keep it cheap)

The biggest risk in Phase 1 is designing the pipeline without first knowing what it needs to produce. Avoid that by locking the output contract first.
