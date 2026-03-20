# S-004: HTML Report Template

## Summary
Implement the self-contained HTML/CSS template that renders the Quick mode narrative content block into a readable, professional report. All CSS inlined, no CDN dependencies, renders offline in Chrome/Firefox/Edge. Written to `.claude/reviews/YYYYMMDD-HHMMSS-review.html`.

---

## Scope

### In Scope
- Full HTML document with inlined `<style>` block — no external stylesheets, no CDN
- Report sections (in order):
  1. **Header** — project name, session date, mode badge (Quick/Deep)
  2. **Session Arc** — 1–2 sentence high-level summary
  3. **The Story** — chapters rendered inline: heading, narrative paragraph, diff snippet(s)
  4. **Connection Map** — cross-file relationship table
  5. **Footer** — file count, mode, generation timestamp
- Diff snippet styling: code blocks with syntax-aware coloring (additions green, removals red), filename label above each snippet
- Responsive layout — readable at laptop width (1200px) and narrower
- Dark/light neutral palette — professional, readable, consistent with Phase 0–2 report design language
- Write to `.claude/reviews/YYYYMMDD-HHMMSS-review.html` (creates directory if not present)
- Chat response after write: `Review generated in quick mode. {N} files changed. Report written to: .claude/reviews/{ts}-review.html`

### Out of Scope
- SVG dependency graph (S-005 extends this template)
- Deep mode method-level sections (S-005)
- JavaScript interactivity beyond basic progressive enhancement (collapse/expand is OK if it degrades gracefully)

---

## Acceptance Criteria

1. Report renders correctly offline in Chrome, Firefox, and Edge with no console errors
2. All CSS is inlined in `<style>` block — `grep -c "<link" report.html` returns 0
3. No CDN references — `grep "cdn\." report.html` returns no matches
4. No external font imports — `grep "@import url" report.html` returns no matches
5. Story chapters render in order with narrative paragraph appearing BEFORE the inline diff
6. Diff snippets show + lines in green, - lines in red, context lines in neutral
7. Connection table renders with all required columns
8. Report is readable without any JavaScript enabled
9. `.claude/reviews/` directory created automatically if it does not exist
10. Chat response contains exact file path of written report

---

## HTML Structure

```html
<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>{project-name} — Code Review {date}</title>
  <style>
    /* All CSS inlined here */
  </style>
</head>
<body>
  <header id="header">
    <h1>{project-name}</h1>
    <div class="meta">
      <span class="date">{date}</span>
      <span class="badge badge-{mode}">{MODE}</span>
    </div>
  </header>

  <section id="arc">
    <h2>Session Arc</h2>
    <p>{session_arc}</p>
  </section>

  <section id="story">
    <h2>The Story</h2>
    <!-- One article per chapter -->
    <article class="chapter">
      <h3>{chapter.heading}</h3>
      <p>{chapter.narrative}</p>
      <!-- One code-change block per diff in this chapter -->
      <div class="code-change">
        <span class="filename">{diff.filepath}</span>
        <pre class="diff">{diff.snippet}</pre>
      </div>
    </article>
  </section>

  <section id="connections">
    <h2>Connection Map</h2>
    <table>
      <thead>
        <tr>
          <th>File</th>
          <th>Changed Because Of</th>
          <th>Relationship</th>
          <th>Impact</th>
        </tr>
      </thead>
      <tbody>
        <!-- One row per connection_table entry -->
      </tbody>
    </table>
  </section>

  <footer id="footer">
    <span>{file_count} files changed</span>
    <span>{mode} mode</span>
    <span>Generated {timestamp}</span>
  </footer>
</body>
</html>
```

---

## Design Tokens

| Token | Value | Usage |
|-------|-------|-------|
| Background | `#0f172a` | Page background (dark) |
| Surface | `#1e293b` | Card/section backgrounds |
| Border | `#334155` | Section separators |
| Text primary | `#f1f5f9` | Body text |
| Text muted | `#94a3b8` | Labels, metadata |
| Accent | `#3b82f6` | Headings, links |
| Diff add | `#166534` bg / `#bbf7d0` text | Added lines |
| Diff remove | `#7f1d1d` bg / `#fecaca` text | Removed lines |
| Diff context | `#1e293b` bg / `#94a3b8` text | Context lines |
| Badge quick | `#0369a1` bg | Quick mode badge |
| Badge deep | `#7c3aed` bg | Deep mode badge |

These tokens align with the Phase 0–2 HTML report design system established by the ui-designer agent.

---

## .gitignore Note
On first run, the skill should check if `.claude/reviews/` is in `.gitignore`. If not, append it. This prevents review reports from being committed accidentally.

---

## Interface Contract (Extended by S-005)
S-005 adds to this template:
- A `<section id="graph">` between connections and footer for the SVG dependency graph
- Extended chapter structure with method-level breakdown subsections
- S-005 passes the same `narrative` block schema plus additional `per_file_deep[]` and `graph_data` fields
