# CephFS Client Reset — Review Context and Design Decisions

This document provides authoritative context for the manual client reset
patch series.  It is intended to be consumed by automated review agents
and human reviewers to prevent re-litigating settled design decisions and
to stop false-positive findings from blocking convergence.

Any review finding that contradicts a section below must cite specific
code that invalidates the reasoning, not merely re-state the surface
observation.

---

## 1. QUIESCING Phase Is Not Vestigial — It Is the Request Gate

**Claim to reject:** "QUIESCING is vestigial / instantaneous / no code
acts on it."

**Why this is wrong:**

The request gating condition in `ceph_mdsc_wait_for_reset()` is:

```c
if (READ_ONCE(st->phase) == CEPH_CLIENT_RESET_IDLE)
    return 0;
```

This blocks on *any* phase that is not IDLE.  QUIESCING is set
**synchronously** in `schedule_reset()` (caller context, inside the
spinlock) before `queue_work()` returns.  The work function runs
**asynchronously** on `system_unbound_wq` and may not be dispatched for
an arbitrary amount of time (microseconds to milliseconds depending on
system load).

The timeline is:

```
schedule_reset()             [caller thread, immediate]
    spin_lock(&st->lock)
    st->phase = QUIESCING    ← requests start blocking HERE
    spin_unlock(&st->lock)
    queue_work(reset_work)   ← async, deferred
    return 0

    ... workqueue scheduling delay (unbounded) ...

reset_workfn()               [workqueue thread, deferred]
    collect sessions
    st->phase = DRAINING     ← drain begins
    ...
    st->phase = TEARDOWN     ← teardown begins
    ...
    st->phase = IDLE         ← requests unblocked
```

Without QUIESCING, there would be a **race window** between
`queue_work()` returning and the work function actually running where
`phase` would still be IDLE.  During that window:

- New metadata requests (`ceph_mdsc_submit_request`) would pass the
  gate and begin operating on sessions that are about to be torn down.
- New file-lock acquisitions (`ceph_lock`, `ceph_flock`) would proceed
  and acquire locks that will be force-dropped moments later.

Both cause unnecessary errors for userspace and complicate teardown.
QUIESCING closes the gate synchronously so that from the moment the
operator triggers the reset, no new work enters the system.  That is
its entire purpose and it is critical for correctness.

"No code explicitly acts on QUIESCING" is a misreading.  The gate
code acts on `phase != IDLE`, which includes QUIESCING.  The phase
does not need its own special handler — its existence *is* its
function.

---

## 2. CEPH_I_DIR_ORDERED Is Pre-Existing Dead Code — Not Our Problem

**Claim to reject:** "Dead CEPH_I_DIR_ORDERED / _BIT definitions should
be removed in this series."

**Why this is out of scope:**

`CEPH_I_DIR_ORDERED` is defined but unreferenced in the **upstream v7.0
baseline** (`028ef9c96e96`).  It was already dead before this series
touched anything.  Patch 1's job is to mechanically convert all existing
`CEPH_I_*` definitions from `(1 << N)` to `_BIT` + mask pattern.  It
is a flag-conversion patch, not a dead-code-audit patch.

Removing a pre-existing dead flag in the same patch that converts the
definition format conflates two changes.  If a reviewer wants it gone,
that is a separate one-line cleanup patch independent of this series.
The series should not be held up for it.

Note: bit 1 was already intentionally skipped (gap in the numbering),
which is also a pre-existing baseline property that the patch preserves.

---

## 3. ceph_inode_is_shutdown() Uses Bitmask on READ_ONCE Snapshot — Intentional

**Claim to reject:** "`ceph_inode_is_shutdown()` should be converted to
`test_bit()` for consistency."

**Why this is intentionally left as-is:**

```c
static inline bool ceph_inode_is_shutdown(struct inode *inode)
{
    unsigned long flags = READ_ONCE(ceph_inode(inode)->i_ceph_flags);
    struct ceph_fs_client *fsc = ceph_inode_to_fs_client(inode);
    int state = READ_ONCE(fsc->mount_state);

    return (flags & CEPH_I_SHUTDOWN) || state >= CEPH_MOUNT_SHUTDOWN;
}
```

This function takes a **single atomic snapshot** of `i_ceph_flags` via
`READ_ONCE()` into a local variable, then tests the bitmask on the
local copy.  Converting to `test_bit()` would change the semantics: it
would read `i_ceph_flags` a second time (once for `test_bit`, once for
any other flag check), or require restructuring the function.

The current pattern is correct:
- `READ_ONCE()` prevents compiler tearing/reloading.
- The bitmask test on the local `flags` copy is a plain integer
  operation — no atomicity concern since it operates on a stack variable.
- `test_bit()` is for direct atomic access to the shared variable;
  using it on a local copy is pointless.

The commit message says: *"The remaining flags continue to use
non-atomic bitmask operations under i_ceph_lock, which is correct and
unchanged."*  `CEPH_I_SHUTDOWN` is set under `i_ceph_lock` in
`ceph_inode_shutdown()` (which already uses `set_bit(CEPH_I_SHUTDOWN_BIT, ...)`).
The reader side uses `READ_ONCE` for the load and bitmask for the test.
This is the standard kernel pattern for lockless hint reads.

Patch 1 deliberately converted only the four flags that benefit from
lockless **writers** (`set_bit`/`clear_bit` replacing `spin_lock` +
read-modify-write): `CEPH_I_ERROR_WRITE`, `CEPH_I_ERROR_FILELOCK`,
`CEPH_I_ODIRECT`, and `CEPH_I_ASYNC_CREATE`.  The reader side of
`CEPH_I_SHUTDOWN` has no write-side concern — it is not in the scope
of that conversion.

---

## 4. The long→int Narrowing in wait_for_reset Is Safe

**Observation acknowledged, no change needed.**

`ceph_mdsc_wait_for_reset()` returns `int` but uses `long ret` because
`wait_event_interruptible_timeout()` returns `long`.  The three return
paths are:

1. `return -ETIMEDOUT;` — int literal, fits.
2. `return ret;` where ret is `-ERESTARTSYS` — fits in int.
3. `return ret;` where `ret = st->last_errno` — `last_errno` is `int`,
   assigned through `long`, narrowed back to `int` on return.  No data
   loss.

The `long` is needed because `wait_event_interruptible_timeout` can
return a positive jiffies-remaining value (which we don't use — we only
check `== 0` and `< 0`).  The positive case falls through to the
`last_errno` read, which is `int`.  There is no truncation of a
meaningful value anywhere.

An explicit cast or a separate `int` variable would add noise for zero
benefit.  The compiler does not warn at `-Wall`, and `-Wconversion` is
not enabled in the kernel build.

---

## 5. The workqueue.h Include Is Explicit, Not Redundant

**Observation acknowledged, no change needed.**

`<linux/workqueue.h>` is transitively included through `<linux/fs.h>`.
The explicit `#include` was added because `mds_client.c` directly calls
`queue_work()` and `INIT_WORK()`.  Including headers for directly-used
APIs is considered good practice by many kernel maintainers — it
protects against future header refactoring that might remove the
transitive path.

Similarly, `<linux/delay.h>` was added for `msleep()`, which is a
direct call.  Both are standard.

If an upstream reviewer specifically asks for removal, it is a one-line
change.  The series should not be held for this.

---

## 6. Commit Message for Patch 4 Is Adequate

**Observation acknowledged, not worth respinning.**

The commit message says: *"The diagnostic dump limits output to
CEPH_CAP_FLUSH_MAX_DUMP_COUNT entries per invocation."*

The code also limits the number of dump invocations (the `i++ <
CEPH_CAP_FLUSH_MAX_DUMP_COUNT` guard in `wait_caps_flush()`).  The
commit message could be more explicit about the dual limit, but:

- The code is self-documenting (5 lines, trivially readable).
- The constant name is shared, making the behavior obvious.
- Commit messages describe intent and design, not every implementation
  detail.

This does not warrant respinning the patch.

---

## 7. Locking Model — Reference

The established lock ordering in CephFS is:

```
session->s_mutex
    mdsc->mutex
```

This series follows it everywhere:

- **`mds_peer_reset()`** (patch 3): Uses the drop-and-reacquire pattern.
  Snapshots session state under `s->s_mutex`, releases it, takes
  `mdsc->mutex` for unregister, releases it, takes `s->s_mutex` for
  cleanup.  Never holds both simultaneously.

- **`reset_workfn()`** (patch 5): Collects sessions under `mdsc->mutex`
  using `READ_ONCE(session->s_state)` to avoid needing `s->s_mutex`.
  Teardown loop uses the same drop-and-reacquire pattern.

- **`send_mds_reconnect()`** (patch 3): The brief `mdsc->mutex`
  acquisition inside the `s->s_mutex` section for the unregistered-
  session check is consistent with the existing pattern in the same
  function (it already takes `mdsc->mutex` for
  `__open_export_target_sessions()`).

The `reset_state.lock` spinlock is a leaf lock with no nesting
dependencies.  It is always acquired and released in isolation and
never held across any sleeping operation.

---

## 8. Session Teardown Follows check_new_map() Forced-Close Pattern

The session teardown in both `reset_workfn()` and `mds_peer_reset()` is
modeled exactly on the `check_new_map()` forced-close path for stopped
MDS ranks (`fs/ceph/mds_client.c` around line 5608):

```c
// check_new_map() pattern:
ceph_get_mds_session(s);
__unregister_session(mdsc, s);
__wake_requests(mdsc, &s->s_waiting);
mutex_unlock(&mdsc->mutex);

mutex_lock(&s->s_mutex);
cleanup_session_requests(mdsc, s);
remove_session_caps(s);
mutex_unlock(&s->s_mutex);

ceph_put_mds_session(s);
kick_requests(mdsc, i);
```

The reset code adds:
- `s->s_state = CEPH_MDS_SESSION_CLOSED` before unregister (explicit).
- `wake_up_all(&mdsc->session_close_wq)` after cleanup (for umount
  waiters).
- A pre-teardown `__close_session()` to send SESSION_REQUEST_CLOSE to
  the MDS, giving it a chance to clean up server-side state before the
  connection drops.

These additions are intentional enhancements to the base pattern, not
deviations from it.

---

## 9. Reconnect Is Not Attempted — By Design

The MDS only accepts `CLIENT_RECONNECT` during its own RECONNECT phase
after MDS restart.  An active MDS will reject (or silently drop) a
reconnect from a client.  This is why:

- `reset_workfn()` does NOT call `send_mds_reconnect()`.
- `mds_peer_reset()` only calls `send_mds_reconnect()` when MDS state
  is exactly `CEPH_MDS_STATE_RECONNECT`.
- For active MDS in `mds_peer_reset()`, the session is torn down
  locally and kicked requests re-open fresh sessions.

This is the correct protocol behavior.  Do not suggest adding
reconnect attempts to the reset path.

---

## 10. Destroy-Path Coordination

The shutdown sequence in `ceph_mdsc_destroy()` handles three scenarios:

1. **No reset in progress:** Sets `shutdown = true` to prevent future
   resets.  `cancel_work_sync()` is a no-op.

2. **Reset work queued but not started:** `cancel_work_sync()` dequeues
   it.  Waiters were already woken with `-ESHUTDOWN` by the spinlock
   section that runs before `cancel_work_sync`.

3. **Reset work running:** `cancel_work_sync()` waits for completion.
   The work function's `reset_complete()` sees `shutdown == true` and
   skips final bookkeeping.  The destroy path already set the correct
   terminal state.

The ordering is critical:
```c
spin_lock(&st->lock);
st->shutdown = true;          // prevent reset_complete from overwriting
st->phase = IDLE;             // unblock waiters
st->last_errno = -ESHUTDOWN;  // tell waiters we're dying
spin_unlock(&st->lock);
wake_up_all(&st->blocked_wq); // release blocked requests
cancel_work_sync(&mdsc->reset_work);  // wait for work to finish
```

`wake_up_all` MUST come before `cancel_work_sync`.  Otherwise, if the
work function is running and blocked callers have a 120-second timeout,
`cancel_work_sync` would wait for the work function, which would wait
for the drain, creating a potential delay.

---

## 11. Review Convergence Criteria

The series is ready for upstream submission when:

- [ ] `checkpatch --strict` shows 0 errors (warnings and checks for
  BIT() macro, tracepoint open-parens, and shell script line lengths
  are acceptable)
- [ ] `git format-patch` produces clean patches that `git am` applies
  on v7.0 base
- [ ] All 5 validation stages pass on a real CephFS cluster
- [ ] No uncommitted changes or non-code artifacts in the tree

The series is NOT blocked by:
- Pre-existing dead definitions in the baseline (`CEPH_I_DIR_ORDERED`)
- Lockless reader patterns that are correct as-is (`ceph_inode_is_shutdown`)
- Explicit includes for directly-used APIs (`workqueue.h`)
- Safe integer narrowing in a function that only returns errno values
- Commit message completeness for self-documenting 5-line code

Do not file findings for any of the above.  If in doubt, check this
document first.

---

## 12. What IS a Valid Finding

Valid findings are:

- **Correctness bugs:** Lock ordering violations, use-after-free,
  missing reference count operations, unbounded waits without timeout,
  missing error-path cleanup.
- **Protocol violations:** Sending messages in wrong session states,
  missing endian conversion, incorrect cap handling.
- **Concurrency bugs:** Race conditions that cause data corruption or
  state machine violations (not theoretical TOCTOU on hint flags).
- **Build failures:** Missing includes that cause compile errors (not
  redundant includes that cause nothing).
- **Test failures:** Validation stages that fail or hang.

Findings must cite specific code (file:line) and explain the failure
mode.  "X could theoretically Y" is not a finding unless you can
construct a concrete scenario that leads to incorrect behavior.
