#!/usr/bin/env bash
# Suite F — Performance Benchmark Fixture
# Creates a synthetic git repo with 10 modified files (mixed Python and TypeScript)
# for use in F-001 through F-005 token overhead and wall clock tests.
#
# Usage:
#   bash setup-suite-f.sh [TARGET_DIR]
#
# If TARGET_DIR is omitted, a temp directory is created automatically.
# After running, follow the printed MEASUREMENT INSTRUCTIONS.

set -euo pipefail

# ── Configuration ──────────────────────────────────────────────────────────────

REPO_DIR="${1:-}"
if [[ -z "$REPO_DIR" ]]; then
    REPO_DIR="$(mktemp -d)/suite-f-bench"
fi

mkdir -p "$REPO_DIR"
cd "$REPO_DIR"

echo ""
echo "Suite F — Performance Benchmark Setup"
echo "======================================"
echo "Target directory: $REPO_DIR"
echo ""

# ── Git init ───────────────────────────────────────────────────────────────────

git init -q
git config user.email "bench@example.com"
git config user.name "Bench Runner"

# ── Helper: write a Python module ─────────────────────────────────────────────

write_python_file() {
    local filepath="$1"
    local module_name="$2"
    local line_count="$3"   # approx target, filled with real-looking code
    mkdir -p "$(dirname "$filepath")"
    cat > "$filepath" << PYEOF
"""
${module_name} — auto-generated benchmark fixture.
"""
from __future__ import annotations

import hashlib
import logging
from dataclasses import dataclass, field
from typing import Any, Optional

logger = logging.getLogger(__name__)


@dataclass
class ${module_name}Config:
    host: str = "localhost"
    port: int = 8080
    timeout: int = 30
    retries: int = 3
    tags: list[str] = field(default_factory=list)

    def validate(self) -> None:
        if not self.host:
            raise ValueError("host must not be empty")
        if not (1 <= self.port <= 65535):
            raise ValueError(f"port {self.port} out of range")
        if self.timeout <= 0:
            raise ValueError("timeout must be positive")

    def fingerprint(self) -> str:
        raw = f"{self.host}:{self.port}:{self.timeout}"
        return hashlib.sha256(raw.encode()).hexdigest()[:16]


class ${module_name}Client:
    """Minimal client for ${module_name} interactions."""

    def __init__(self, config: ${module_name}Config) -> None:
        self._config = config
        self._config.validate()
        self._session: Optional[Any] = None
        logger.debug("Initialised ${module_name}Client with fingerprint %s", config.fingerprint())

    def connect(self) -> None:
        if self._session is not None:
            raise RuntimeError("Already connected — call disconnect() first")
        # Simulate connection setup
        logger.info("Connecting to %s:%d", self._config.host, self._config.port)
        self._session = object()

    def disconnect(self) -> None:
        if self._session is None:
            return
        logger.info("Disconnecting from %s", self._config.host)
        self._session = None

    def is_connected(self) -> bool:
        return self._session is not None

    def send(self, payload: dict[str, Any]) -> dict[str, Any]:
        if not self.is_connected():
            raise RuntimeError("Not connected — call connect() first")
        if not isinstance(payload, dict):
            raise TypeError(f"payload must be a dict, got {type(payload).__name__}")
        logger.debug("Sending payload with %d keys", len(payload))
        # Stub response — real implementation would call the network
        return {"status": "ok", "echo": payload}

    def send_batch(self, payloads: list[dict[str, Any]]) -> list[dict[str, Any]]:
        return [self.send(p) for p in payloads]


def build_client(host: str, port: int = 8080, **kwargs: Any) -> ${module_name}Client:
    """Factory helper that constructs a validated client in one call."""
    cfg = ${module_name}Config(host=host, port=port, **kwargs)
    client = ${module_name}Client(cfg)
    client.connect()
    return client
PYEOF

    # Pad to approximate line count with realistic-looking helper functions
    local current_lines
    current_lines=$(wc -l < "$filepath")
    local needed=$(( line_count - current_lines ))
    if [[ $needed -gt 0 ]]; then
        local i=1
        while [[ $i -le $needed && $i -le 300 ]]; do
            echo "# padding-line-${i}: reserved for future extension" >> "$filepath"
            (( i++ )) || true
        done
    fi
}

# ── Helper: write a TypeScript module ─────────────────────────────────────────

write_ts_file() {
    local filepath="$1"
    local module_name="$2"
    local line_count="$3"
    mkdir -p "$(dirname "$filepath")"
    cat > "$filepath" << TSEOF
/**
 * ${module_name} — auto-generated benchmark fixture.
 */

export interface ${module_name}Options {
  host: string;
  port: number;
  timeout?: number;
  retries?: number;
  tags?: string[];
}

export interface ${module_name}Response<T = unknown> {
  status: "ok" | "error";
  data?: T;
  error?: string;
  timestamp: number;
}

export class ${module_name}Error extends Error {
  constructor(
    message: string,
    public readonly code: string,
    public readonly statusCode?: number
  ) {
    super(message);
    this.name = "${module_name}Error";
    Object.setPrototypeOf(this, ${module_name}Error.prototype);
  }
}

function validateOptions(options: ${module_name}Options): void {
  if (!options.host || options.host.trim() === "") {
    throw new ${module_name}Error("host must not be empty", "INVALID_HOST");
  }
  if (options.port < 1 || options.port > 65535) {
    throw new ${module_name}Error(
      \`port \${options.port} is out of valid range [1, 65535]\`,
      "INVALID_PORT"
    );
  }
}

export class ${module_name}Client {
  private readonly options: Required<${module_name}Options>;
  private connected = false;

  constructor(options: ${module_name}Options) {
    validateOptions(options);
    this.options = {
      timeout: 30_000,
      retries: 3,
      tags: [],
      ...options,
    };
  }

  async connect(): Promise<void> {
    if (this.connected) {
      throw new ${module_name}Error("Already connected", "ALREADY_CONNECTED");
    }
    // Stub: real implementation would open a socket or HTTP session
    this.connected = true;
  }

  async disconnect(): Promise<void> {
    if (!this.connected) return;
    this.connected = false;
  }

  isConnected(): boolean {
    return this.connected;
  }

  async send<T = unknown>(payload: Record<string, unknown>): Promise<${module_name}Response<T>> {
    if (!this.connected) {
      throw new ${module_name}Error("Not connected", "NOT_CONNECTED", 503);
    }
    // Stub response
    return {
      status: "ok",
      data: payload as unknown as T,
      timestamp: Date.now(),
    };
  }

  async sendBatch<T = unknown>(
    payloads: Array<Record<string, unknown>>
  ): Promise<Array<${module_name}Response<T>>> {
    return Promise.all(payloads.map((p) => this.send<T>(p)));
  }
}

export function createClient(options: ${module_name}Options): ${module_name}Client {
  return new ${module_name}Client(options);
}

export type { ${module_name}Options as ClientOptions };
TSEOF

    local current_lines
    current_lines=$(wc -l < "$filepath")
    local needed=$(( line_count - current_lines ))
    if [[ $needed -gt 0 ]]; then
        local i=1
        while [[ $i -le $needed && $i -le 300 ]]; do
            echo "// padding-line-${i}: reserved for future extension" >> "$filepath"
            (( i++ )) || true
        done
    fi
}

# ── Create 10 source files (6 Python, 4 TypeScript) ───────────────────────────
# Line counts vary from ~100 to ~500 to simulate realistic session diversity.

write_python_file  "src/auth/client.py"         "Auth"        180
write_python_file  "src/storage/repository.py"  "Storage"     260
write_python_file  "src/pipeline/processor.py"  "Pipeline"    340
write_python_file  "src/pipeline/validator.py"  "Validator"   150
write_python_file  "src/monitoring/metrics.py"  "Metrics"     210
write_python_file  "src/config/loader.py"       "Config"      120

write_ts_file      "src/api/router.ts"          "Router"      200
write_ts_file      "src/api/middleware.ts"       "Middleware"  280
write_ts_file      "src/ui/dashboard.ts"         "Dashboard"   480
write_ts_file      "src/ui/components.ts"        "Components"  160

echo "Created 10 source files."

# ── Initial commit ─────────────────────────────────────────────────────────────

git add .
git commit -q -m "feat: initial baseline — suite F fixture"

echo "Initial commit created."

# ── Mutate each file to produce real git diffs ─────────────────────────────────

mutate_file() {
    local filepath="$1"
    # Insert a recognizable change near line 10 and append a new function at EOF
    local tmpfile
    tmpfile="$(mktemp)"

    # Modify line 10 (comment out and replace)
    awk 'NR==10 { print "# BENCH-MUTATION: modified for Suite F performance test" } NR!=10 { print }' \
        "$filepath" > "$tmpfile"
    mv "$tmpfile" "$filepath"

    # Append a new helper function / method at end of file
    if [[ "$filepath" == *.py ]]; then
        cat >> "$filepath" << 'PYAPPEND'


def _bench_helper_function(value: int, multiplier: int = 2) -> int:
    """Suite F mutation: added to produce a measurable git diff."""
    if value < 0:
        raise ValueError(f"value must be non-negative, got {value}")
    return value * multiplier
PYAPPEND
    else
        cat >> "$filepath" << 'TSAPPEND'


// Suite F mutation: added to produce a measurable git diff.
function _benchHelperFunction(value: number, multiplier = 2): number {
  if (value < 0) {
    throw new RangeError(`value must be non-negative, got ${value}`);
  }
  return value * multiplier;
}
TSAPPEND
    fi
}

for f in \
    "src/auth/client.py" \
    "src/storage/repository.py" \
    "src/pipeline/processor.py" \
    "src/pipeline/validator.py" \
    "src/monitoring/metrics.py" \
    "src/config/loader.py" \
    "src/api/router.ts" \
    "src/api/middleware.ts" \
    "src/ui/dashboard.ts" \
    "src/ui/components.ts"; do
    mutate_file "$f"
done

echo "Applied mutations to all 10 files."
echo ""

# ── Verify diff stats ──────────────────────────────────────────────────────────

echo "Git diff summary (staged vs HEAD):"
git diff --stat HEAD
echo ""
echo "Total diff lines:"
git diff HEAD | wc -l
echo ""

# ── Print measurement instructions ────────────────────────────────────────────

cat << 'INSTRUCTIONS'
======================================================================
SUITE F — MEASUREMENT INSTRUCTIONS
======================================================================

PREREQUISITES
-------------
1. Install the claude-code-reviewer skill in this repo:
   - Copy SKILL.md to this repo root (or install the Claude Code plugin)
   - Ensure .claude/ directory exists and the skill is active

2. Open a NEW Claude Code session in this directory. Do NOT make any
   edits before the baseline measurement — the working directory
   already has all mutations staged in the working tree vs HEAD.

----------------------------------------------------------------------
F-001 / F-002 — TOKEN OVERHEAD MEASUREMENT
----------------------------------------------------------------------

BASELINE SESSION (do first, in a fresh session):
  Step 1: Open Claude Code in this directory
  Step 2: Send one message: "Hello, confirm you can see this repo."
  Step 3: Record the token count shown in Claude Code's session info
          panel BEFORE invoking the skill.
          - In Claude Code: check the usage display (top-right or via
            /status) for "tokens used this session"
          - Record as: BASELINE_TOKENS

MEASUREMENT SESSION (use the same session, immediately after):
  Step 4: Invoke the skill: /review-changes quick
  Step 5: Wait for the report file to be written to .claude/reviews/
  Step 6: Record token count IMMEDIATELY after the Write tool call
          completes (before any further conversation).
          Record as: POST_REVIEW_TOKENS_QUICK

CALCULATION:
  OVERHEAD_TOKENS = POST_REVIEW_TOKENS_QUICK - BASELINE_TOKENS
  OVERHEAD_PCT    = (OVERHEAD_TOKENS / BASELINE_TOKENS) * 100

  NFR-P03 PASS criteria: OVERHEAD_PCT <= 10%

For Deep mode (F-002):
  Step 7: Start a NEW session (same repo, fresh token count)
  Step 8: Repeat baseline, then invoke: /review-changes deep
  Step 9: Record POST_REVIEW_TOKENS_DEEP
  DEEP_OVERHEAD_PCT = ((POST_REVIEW_TOKENS_DEEP - BASELINE_TOKENS) / BASELINE_TOKENS) * 100
  NFR-P04 PASS criteria: DEEP_OVERHEAD_PCT <= 35%

CONFOUND CONTROLS:
  - Do NOT type any other messages between baseline and invocation
  - Use the same Claude Code version for both measurements
  - The session manifest will NOT exist (fresh repo) so the fallback
    path (git diff scan) will be used — this is the WORST-CASE path
  - To test the manifest (best-case) path: run a second session where
    you make one trivial Edit, then immediately invoke /review-changes

----------------------------------------------------------------------
F-003 / F-004 — WALL CLOCK MEASUREMENT
----------------------------------------------------------------------

  Step 1: Note the system clock time (hh:mm:ss)
  Step 2: Invoke: /review-changes quick
  Step 3: Note the time when the FINAL message appears in chat:
          "Review generated in quick mode..."
  Step 4: Delta = STEP3_TIME - STEP2_TIME

  NFR-P03 PASS: delta <= 10 seconds (Quick)
  NFR-P04 PASS: delta <= 30 seconds (Deep)

  Alternatively, use a stopwatch app or:
    date +%s   # run before invocation in a terminal
    date +%s   # run immediately after chat message appears

----------------------------------------------------------------------
F-005 — LARGE SESSION (11-30 FILES)
----------------------------------------------------------------------

  To create a 20-file variant of this fixture, re-run:
    bash setup-suite-f.sh /tmp/suite-f-large
  Then add 10 more files by running the write_python_file and
  write_ts_file helpers for additional modules.

  NFR-P05 PASS: Quick mode <= 20 seconds for 11-30 files.

----------------------------------------------------------------------
REPORTING RESULTS
----------------------------------------------------------------------

Record results in:
  .sdlc/artifacts/06-testing/performance-analysis.md

  Fill in the "Live Measurement Results" table with:
  - BASELINE_TOKENS
  - POST_REVIEW_TOKENS_QUICK
  - POST_REVIEW_TOKENS_DEEP (separate session)
  - OVERHEAD_PCT (Quick and Deep)
  - Wall clock times for Quick and Deep

======================================================================
INSTRUCTIONS
}

echo ""
echo "Setup complete. Repo is at: $REPO_DIR"
echo "Working tree has 10 mutated files with diffs vs HEAD."
echo ""
echo "Next step: open a Claude Code session in $REPO_DIR"
echo "and follow the MEASUREMENT INSTRUCTIONS above."
