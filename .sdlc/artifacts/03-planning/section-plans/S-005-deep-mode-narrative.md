# S-005: Deep Mode Narrative (Sonnet) + Dependency Graph

## Summary
Extend the core pipeline with Deep mode: full chapter narrative with method/block-level breakdown per chapter, trade-off discussion, and an SVG dependency graph rendered in pure HTML/CSS. Model: Sonnet (`claude-sonnet-4-6`). Token overhead ceiling: ≤35% of session token count.

---

## Scope

### In Scope
- All Quick mode output (same chapter structure, connection table, session arc)
- Extended per chapter (Deep mode additions):
  - Method/block level commentary — for each diff in the chapter, explain what specific functions/methods/blocks changed and why
  - Trade-offs considered — what alternatives were available and why this approach was chosen
- SVG dependency graph:
  - Pure SVG/HTML — no JavaScript graphing libraries, no CDN
  - Fixed left-to-right layout (columns by dependency level)
  - Nodes = changed files, labelled with short filename
  - Edges = dependency relationships from connection table
  - Color-coded by relationship type
  - Renders correctly for up to 15 files; degrades gracefully for larger sessions (falls back to connection table only with a note)
- Model: Sonnet (`claude-sonnet-4-6`)
- Mode badge: `deep` in report header

### Out of Scope
- Force-directed graph layout (fixed layout only in v1)
- Interactive graph (SVG is static)
- Historical comparisons across sessions

---

## Acceptance Criteria

1. `/review-changes deep` produces a report with extended chapters (method-level + trade-offs) and SVG graph
2. SVG graph renders correctly in Chrome/Firefox/Edge without JavaScript
3. Graph layout is left-to-right with nodes grouped by dependency tier
4. For a session with ≤15 files, all nodes appear in the graph
5. For a session with >15 files, graph section shows: "Session too large for visual graph — see Connection Map above" and the connection table is still present
6. Token overhead: `/review-changes deep` on a 5-file session adds ≤35% to session token count (NFR-P04). Measure after implementation.
7. Each chapter includes method/block commentary and at least one trade-off note
8. Deep report is a superset of Quick report — all Quick mode sections present plus the additions

---

## Extended Chapter Structure

```
Chapter {N}: {Intent Heading}
  {Narrative paragraph — same as Quick mode}

  {Inline diff snippet(s) — same as Quick mode}

  [Deep mode additions:]
  Method/Block Detail:
    {function/block name} — {what changed and why}
    ...

  Trade-offs Considered:
    {Alternative approach} — {why not chosen}
    ...
```

---

## SVG Graph Layout Algorithm

Use a fixed **column-based topological layout**:

1. Assign each node a tier based on dependency depth (independent files = tier 0, files that depend on tier 0 = tier 1, etc.)
2. Render tiers as columns left-to-right
3. Draw directed edges from dependent file to its dependency (arrow points to the file it depends on)
4. Node size: fixed rectangle 120×40px
5. Column spacing: 200px horizontal, 60px vertical between nodes in same column

**Example for 5 files, 2 tiers:**
```
Tier 0          Tier 1
[types.ts]  →   [api.ts]
[config.ts] →   [handler.ts]
                [test.ts]
```

---

## Token Overhead Measurement Gate

After S-005 is implemented:
1. Record session token count BEFORE invoking `/review-changes deep`
2. Invoke the command on a 5-file test session
3. Record token count AFTER
4. Calculate overhead: `(after - before) / before * 100`
5. **If overhead > 35%: reduce Sonnet prompt verbosity or truncate method-level detail. Target ≤35%.**

Note: The 35% threshold for Deep mode is a SHOULD constraint (NFR-P04), not a KILL constraint. If it slightly exceeds 35%, document it and proceed — the user opted into Deep mode explicitly.

---

## Extended Narrative Content Blocks (Output to S-004)

S-005 extends the S-003 narrative schema:

```
narrative: {
  ...all Quick mode fields...,
  mode: "deep",
  chapters: [
    {
      ...all Quick mode chapter fields...,
      method_details: [
        { name: "functionName()", detail: "What changed and why" }
      ],
      tradeoffs: [
        { alternative: "Alternative approach", reason: "Why not chosen" }
      ]
    }
  ],
  graph_data: {
    nodes: [ { id: "src/api.ts", label: "api.ts", tier: 1 } ],
    edges: [ { from: "src/api.ts", to: "src/types.ts", relationship: "implements" } ]
  }
}
```

S-004's HTML template renders `graph_data` into the `<section id="graph">` SVG block.
