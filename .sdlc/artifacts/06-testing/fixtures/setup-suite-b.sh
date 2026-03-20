#!/usr/bin/env bash
# =============================================================================
# Suite B — Language Agnosticism
# Creates 5 separate scratch repos, one per language:
#   suite-b-python/    (B-001)
#   suite-b-typescript/  (B-002)  — contains Map<string, User> generics
#   suite-b-csharp/    (B-003)  — contains List<T> generics
#   suite-b-go/        (B-004)
#   suite-b-rust/      (B-005)
# =============================================================================

set -euo pipefail

BASE="${TMPDIR:-/tmp}/reviewer-suite-b-$(date +%Y%m%d%H%M%S)"
mkdir -p "$BASE"

init_repo() {
    local dir="$1"
    mkdir -p "$dir"
    cd "$dir"
    git init
    git config user.email "test@example.com"
    git config user.name "Suite B Test"
}

# =============================================================================
# B-001 — Python
# =============================================================================
PYDIR="$BASE/suite-b-python"
init_repo "$PYDIR"

cat > cache.py << 'PYEOF'
class Cache:
    def __init__(self):
        self._store = {}

    def get(self, key):
        return self._store.get(key)

    def set(self, key, value):
        self._store[key] = value
PYEOF

git add cache.py
git commit -m "initial: simple cache"

cat > cache.py << 'PYEOF'
import time

class Cache:
    def __init__(self, ttl_seconds=300):
        self._store = {}
        self._ttl = ttl_seconds

    def get(self, key):
        entry = self._store.get(key)
        if entry is None:
            return None
        value, expires_at = entry
        if time.monotonic() > expires_at:
            del self._store[key]
            return None
        return value

    def set(self, key, value):
        self._store[key] = (value, time.monotonic() + self._ttl)

    def invalidate(self, key):
        self._store.pop(key, None)
PYEOF

# =============================================================================
# B-002 — TypeScript (with Map<string, User> generics)
# =============================================================================
TSDIR="$BASE/suite-b-typescript"
init_repo "$TSDIR"

cat > userRegistry.ts << 'TSEOF'
interface User {
  id: string;
  name: string;
}

class UserRegistry {
  private users: User[] = [];

  add(user: User): void {
    this.users.push(user);
  }

  findById(id: string): User | undefined {
    return this.users.find(u => u.id === id);
  }
}
TSEOF

git add userRegistry.ts
git commit -m "initial: user registry"

cat > userRegistry.ts << 'TSEOF'
interface User {
  id: string;
  name: string;
  roles: string[];
}

class UserRegistry {
  private readonly index: Map<string, User> = new Map<string, User>();

  add(user: User): void {
    if (this.index.has(user.id)) {
      throw new Error(`Duplicate user id: ${user.id}`);
    }
    this.index.set(user.id, { ...user });
  }

  findById(id: string): User | undefined {
    return this.index.get(id);
  }

  findByRole(role: string): User[] {
    return [...this.index.values()].filter(u => u.roles.includes(role));
  }

  remove(id: string): boolean {
    return this.index.delete(id);
  }
}
TSEOF

# =============================================================================
# B-003 — C# (with List<T> generics)
# =============================================================================
CSDIR="$BASE/suite-b-csharp"
init_repo "$CSDIR"

cat > OrderService.cs << 'CSEOF'
using System.Collections.Generic;

public class OrderService
{
    private readonly List<Order> _orders = new();

    public void PlaceOrder(Order order)
    {
        _orders.Add(order);
    }

    public List<Order> GetAll() => _orders;
}
CSEOF

git add OrderService.cs
git commit -m "initial: order service"

cat > OrderService.cs << 'CSEOF'
using System;
using System.Collections.Generic;
using System.Linq;

public class OrderService
{
    private readonly List<Order> _orders = new();

    public void PlaceOrder(Order order)
    {
        if (order == null) throw new ArgumentNullException(nameof(order));
        if (order.Items == null || !order.Items.Any())
            throw new InvalidOperationException("Order must contain at least one item.");
        _orders.Add(order);
    }

    public List<Order> GetAll() => _orders.ToList();

    public List<Order> GetByStatus(OrderStatus status) =>
        _orders.Where(o => o.Status == status).ToList();

    public Order? FindById(Guid id) =>
        _orders.FirstOrDefault(o => o.Id == id);
}
CSEOF

# =============================================================================
# B-004 — Go
# =============================================================================
GODIR="$BASE/suite-b-go"
init_repo "$GODIR"

cat > queue.go << 'GOEOF'
package queue

type Queue struct {
    items []interface{}
}

func (q *Queue) Enqueue(item interface{}) {
    q.items = append(q.items, item)
}

func (q *Queue) Dequeue() interface{} {
    if len(q.items) == 0 {
        return nil
    }
    item := q.items[0]
    q.items = q.items[1:]
    return item
}
GOEOF

git add queue.go
git commit -m "initial: basic queue"

cat > queue.go << 'GOEOF'
package queue

import "sync"

// Queue is a thread-safe FIFO queue with optional max capacity.
type Queue struct {
    mu       sync.Mutex
    items    []interface{}
    capacity int
}

// New returns a bounded queue; capacity <= 0 means unbounded.
func New(capacity int) *Queue {
    return &Queue{capacity: capacity}
}

// Enqueue adds an item. Returns false if the queue is at capacity.
func (q *Queue) Enqueue(item interface{}) bool {
    q.mu.Lock()
    defer q.mu.Unlock()
    if q.capacity > 0 && len(q.items) >= q.capacity {
        return false
    }
    q.items = append(q.items, item)
    return true
}

// Dequeue removes and returns the front item, or nil if empty.
func (q *Queue) Dequeue() interface{} {
    q.mu.Lock()
    defer q.mu.Unlock()
    if len(q.items) == 0 {
        return nil
    }
    item := q.items[0]
    q.items = q.items[1:]
    return item
}

// Len returns the current number of items in the queue.
func (q *Queue) Len() int {
    q.mu.Lock()
    defer q.mu.Unlock()
    return len(q.items)
}
GOEOF

# =============================================================================
# B-005 — Rust
# =============================================================================
RSDIR="$BASE/suite-b-rust"
init_repo "$RSDIR"

cat > retry.rs << 'RSEOF'
pub fn retry<F, T, E>(attempts: u32, f: F) -> Result<T, E>
where
    F: Fn() -> Result<T, E>,
{
    let mut last_err = None;
    for _ in 0..attempts {
        match f() {
            Ok(v) => return Ok(v),
            Err(e) => last_err = Some(e),
        }
    }
    Err(last_err.unwrap())
}
RSEOF

git add retry.rs
git commit -m "initial: simple retry"

cat > retry.rs << 'RSEOF'
use std::time::Duration;
use std::thread;

/// RetryConfig controls backoff behaviour between attempts.
pub struct RetryConfig {
    pub max_attempts: u32,
    pub initial_delay: Duration,
    pub backoff_factor: f64,
}

impl Default for RetryConfig {
    fn default() -> Self {
        RetryConfig {
            max_attempts: 3,
            initial_delay: Duration::from_millis(100),
            backoff_factor: 2.0,
        }
    }
}

/// Executes `f` up to `config.max_attempts` times with exponential backoff.
/// Returns the first `Ok` result or the last `Err` after all attempts are exhausted.
pub fn retry_with_backoff<F, T, E>(config: &RetryConfig, f: F) -> Result<T, E>
where
    F: Fn() -> Result<T, E>,
{
    let mut delay = config.initial_delay;
    let mut last_err = None;

    for attempt in 0..config.max_attempts {
        match f() {
            Ok(v) => return Ok(v),
            Err(e) => {
                last_err = Some(e);
                if attempt + 1 < config.max_attempts {
                    thread::sleep(delay);
                    delay = Duration::from_secs_f64(delay.as_secs_f64() * config.backoff_factor);
                }
            }
        }
    }
    Err(last_err.unwrap())
}
RSEOF

# =============================================================================
# Summary
# =============================================================================
echo ""
echo "============================================================"
echo "  Suite B setup complete."
echo "  Base directory: $BASE"
echo ""
echo "  Repos created:"
echo "    B-001 Python:      $BASE/suite-b-python"
echo "    B-002 TypeScript:  $BASE/suite-b-typescript"
echo "    B-003 C#:          $BASE/suite-b-csharp"
echo "    B-004 Go:          $BASE/suite-b-go"
echo "    B-005 Rust:        $BASE/suite-b-rust"
echo "============================================================"
echo ""
echo "NEXT STEPS — for each scenario, open the repo directory in Claude Code"
echo "with the claude-code-reviewer skill active, then run the command:"
echo ""
echo "  B-001 (Python):"
echo "    cd $BASE/suite-b-python && /review-changes quick"
echo "    Verify: coherent explanation of TTL cache addition"
echo "    Verify: no Python-specific hardcoded logic errors"
echo ""
echo "  B-002 (TypeScript — generics):"
echo "    cd $BASE/suite-b-typescript && /review-changes quick"
echo "    Verify: 'Map<string, User>' appears correctly in HTML (not broken tags)"
echo "    Verify: angle brackets are HTML-entity-escaped as &lt; and &gt; in diff blocks"
echo "    Verify: report renders in browser without malformed HTML"
echo ""
echo "  B-003 (C# — generics):"
echo "    cd $BASE/suite-b-csharp && /review-changes quick"
echo "    Verify: 'List<Order>' and 'List<T>' angle brackets are escaped in HTML"
echo "    Verify: 'List<Order>' appears in Connection Map without breaking table"
echo ""
echo "  B-004 (Go):"
echo "    cd $BASE/suite-b-go && /review-changes quick"
echo "    Verify: coherent explanation of mutex and capacity bounding"
echo ""
echo "  B-005 (Rust):"
echo "    cd $BASE/suite-b-rust && /review-changes quick"
echo "    Verify: coherent explanation of exponential backoff addition"
