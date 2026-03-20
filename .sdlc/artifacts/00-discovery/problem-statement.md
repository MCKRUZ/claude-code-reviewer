# Problem Statement

## Executive Summary

As AI coding agents like Claude take on increasingly complex changes, developers lose the ability to understand what happened and why. Every AI-made change that wasn't dictated line-by-line requires comprehension work the developer shouldn't have to do alone. The gap between what Claude does and what the developer understands grows proportionally with AI usage — and no tool currently bridges it.

---

## Problem Definition

### Original Problem Statement (verbatim, stakeholder-provided)

> "The code reviewer tool needs to understand once a developer has asked for a particular piece of code to be reviewed or Claude has made some code changes, what has actually happened. So for example, if I were to ask Claude to make a change so that this application now can connect to a specific API — after it makes the change, it needs to explain to the developer what code changes it did, what is the story behind those code changes, and offer insight as to why it made those decisions. Right now, that does not exist. It will tell you what things changed and give you this brief description of overall what new functionality there is, but it needs to be at a much deeper level. If, for example, it makes a three-line change within a class file — why did it make that three-line change? Is that connected to something? How does it play out in the grand scheme of things? This whole holistic picture is something that is missing every time that code is changed by an agent."

### Observable Symptoms

- Any change Claude makes that the developer didn't dictate line-by-line requires comprehension work afterward.
- Coping behaviors vary by change complexity:
  - **Simple changes:** Developer trusts and moves on — but knows they shouldn't.
  - **Medium changes:** Developer reads the diff and tries to reverse-engineer the intent.
  - **Complex changes:** Developer asks Claude follow-up questions ("why did you do X?") — burning additional tokens, breaking flow, and risking context loss.
- Cross-file changes are the most painful: a change to an interface, its implementation, and a DI registration appear as three isolated edits with no visible thread connecting them.
- The holistic picture — how all changes in a session relate to each other — is never presented.

### Why It's Getting Worse

The problem scales with AI usage. When changes were simple and infrequent, comprehension gaps were manageable. As AI use scales up and changes grow more complex (multi-file, architectural, inferential), the gap between what Claude does and what the developer understands widens. The trigger for building this tool now is that AI complexity has outgrown the developer's ability to track it manually.

---

## Stakeholder Personas

| Persona | Description | Specific Pain | What They Need |
|---------|-------------|---------------|----------------|
| **The Power User (primary)** | Individual developer deeply integrated with Claude Code, making many AI-assisted changes per session | Uses all three coping behaviors; problem worsens as AI complexity scales | Toggle-able, zero-friction narrative that explains every undictated change without requiring follow-up |
| **Any Claude Code Developer (secondary)** | Broader audience — any developer using Claude Code as a coding agent | Same problem, varying intensity depending on how aggressively they use AI | Installable plugin that works across any stack, any project |

*Note: Team/junior developer use cases are valid but secondary to v1. The tool must work for solo use first.*

---

## Current State Analysis

```
Developer asks Claude to make a change
              │
              ▼
     Claude makes edits (1–N files)
              │
              ▼
  Claude reports: "Done. Here's what changed:"
  [brief bullet list, high-level summary]
              │
              ▼
       Was this change fully dictated?
         /               \
        YES               NO
         │                 │
    Move on          Need to understand
                          │
               ┌──────────┴──────────────┐
               │          │              │
        Simple change  Medium change  Complex change
               │          │              │
          Trust it    Read the diff   Ask Claude
          (risk)      (slow, may       follow-ups
                       miss intent)   (more tokens,
                                      breaks flow)
```

**What we don't know yet (to be measured in Phase 1):**
- Actual frequency of "complex" vs. "simple" changes per session
- Average follow-up questions per session
- Time cost of diff-reading per session
- Token cost of follow-up comprehension questions

---

## Root Cause Analysis

**Symptom:** Developer doesn't understand why Claude made a code change.

1. **Why?** Claude ends its workflow at task completion — it doesn't have a "explain your reasoning" step.
2. **Why?** There is no skill, hook, or plugin that generates a post-change narrative pass over the diff.
3. **Why?** The gap between AI execution and developer comprehension has not been treated as a first-class engineering problem.
4. **Root cause:** AI tooling optimizes for output velocity (changes made fast) without a corresponding investment in comprehension velocity (changes understood fast). As AI handles more complexity, the imbalance compounds.

---

## What Solved Looks Like

After any AI coding session, the developer runs the tool and receives a report that:
- Explains **why** each change was made (not just what)
- Shows **how changes across files connect** to each other (the holistic view)
- Is **honest about trade-offs** — what the AI chose not to do and why
- Has **proportional depth** — simple changes get brief context, complex ones get full rationale
- Can be read by someone who wasn't in the session and still makes complete sense
- Can be toggled off when not needed
