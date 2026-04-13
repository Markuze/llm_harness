# CephFS Client Reset — Consolidated Context

Single source of truth for the current state of the feature.
All other files in this directory are historical references.

## Problem

The CephFS kernel client can enter a stuck state where client and MDS
disagree on cap ownership. Common case: MDS waits for a cap revoke the
client doesn't think it holds. Neither side progresses. Previously the
only fix was unmount + remount.

Manual reset provides a root-only debugfs escape hatch to break the
stalemate without unmounting.

## Branch state

Base: Linux 7.0-rc1. Branch: `client_reset_rebase`.

| # | Commit | Description |
|---|--------|-------------|
| 1 | `03a3092e3730` | Convert inode flags to named bit positions |
| 2 | `19455ba9cf4e` | Bounded timeout + diagnostics in `wait_caps_flush()` |
| 3 | `0d23058ae234` | Manual client session reset via debugfs |
| 4 | `5844e9229260` | Rework `mds_peer_reset()` for robust session recovery |
| 5 | `3e4c16e24e35` | Add client reset selftests |
| 6 | `7f895a679dea` | Replace reconnect with direct session teardown (v2) |
| 7 | `8ab95ecca641` | State machine, drain phase, outcome reporting |
| 8 | `c69c730ecf73` | DO NOT COMMIT: `run_validation.sh` |
| 9 | `80bce8b2bd33` | DO NOT COMMIT: `client_reset_testing.md` |

Commits 8-9 are development-only and must be dropped before submission.

## Design evolution

**v1** (commit 3): Used `send_mds_reconnect()` to replay client caps to
the MDS. Failed because the MDS only accepts `CLIENT_RECONNECT` during
its own RECONNECT phase (after MDS restart). An active MDS responds
with `SESSION_CLOSE`. Every reset went through the error path
("reconnect denied"). Worse, reconnect replays the wrong caps — the
exact state causing the stalemate.

**v2** (commits 6-7): Direct session teardown modeled on
`check_new_map()` forced-close path. Discards all client-side cap
state. Preceded by a bounded drain phase that gives healthy in-flight
state a chance to persist.

## Current architecture

### State machine

```
IDLE → QUIESCING → DRAINING → TEARDOWN → IDLE
```

| Phase | What happens | Gating |
|-------|-------------|--------|
| IDLE | No reset active | Requests and locks proceed normally |
| QUIESCING | Reset accepted, work queued | New metadata requests and lock acquisitions blocked |
| DRAINING | Best-effort flush of dirty state | Same blocking |
| TEARDOWN | Hard session teardown | Same blocking |

Phase stored as `enum ceph_client_reset_phase` in
`struct ceph_client_reset_state`. All transitions under `st->lock`.

### Drain phase (DRAINING)

Before teardown, three things are flushed concurrently:

1. `send_flush_mdlog()` per session — MDS journals unsafe ops
2. `ceph_flush_dirty_caps()` — pushes dirty cap state
3. `ceph_flush_cap_releases()` — sends pending cap releases

Bounded 5s wait (`CEPH_CLIENT_RESET_DRAIN_SEC`) on `cap_flushing_wq`.
Non-stuck state drains in milliseconds. Stuck state times out — that's
expected and intentional.

### Teardown (TEARDOWN)

Before the per-session loop, `SESSION_REQUEST_CLOSE` is sent on each
collected session so the MDS releases state (caps, locks) immediately
instead of waiting for the reconnect timeout.  A brief `msleep(100)`
follows to let the messages transmit before connections are closed.

For each collected session:

1. Validate session still registered (race guard against `mds_peer_reset`)
2. Set `s_state = CEPH_MDS_SESSION_CLOSED`
3. `__unregister_session()` — closes connection, removes from array
4. `__wake_requests()` — wake queued requests
5. `cleanup_session_requests()` — remove in-flight requests
6. `remove_session_caps()` — discard all caps
7. `kick_requests()` — re-dispatch, will open fresh session

### What survives reset

- Dirty caps that flushed during drain
- Unsafe metadata ops that MDS journaled during drain
- Cap releases sent before teardown

### What is lost

- Dirty caps that didn't flush (stuck — the target)
- Unsafe metadata ops not journaled (stuck or slow)
- File locks (always lost, `CEPH_I_ERROR_FILELOCK` set)
- Page cache (invalidated asynchronously after cap removal)

### Request blocking

`ceph_mdsc_wait_for_reset()` blocks while `phase != IDLE`:
- Called from `ceph_mdsc_submit_request()` for metadata ops
- Called from `ceph_lock()` / `ceph_flock()` for new lock acquisitions
- Unlock paths remain allowed
- 120s timeout (`CEPH_CLIENT_RESET_WAIT_TIMEOUT_SEC`)
- Returns `last_errno` to all blocked callers on completion

### Debugfs interface

```
/sys/kernel/debug/ceph/<fsid>/reset/trigger       (write-only)
/sys/kernel/debug/ceph/<fsid>/reset/status        (read-only)
/sys/kernel/debug/ceph/<fsid>/reset/inject_error  (write-only)
```

Status fields:
```
phase: idle|quiescing|draining|teardown
trigger_count: N
success_count: N
failure_count: N
last_start_ms_ago: N
last_finish_ms_ago: N
last_errno: 0
last_reason: <string>
inject_error_pending: yes|no
drain_timed_out: yes|no
sessions_reset: N
blocked_requests: N
```

### Race safety

Session collection happens under `mdsc->mutex`, then released. Before
each teardown, the session slot is re-validated under `mdsc->mutex`:

```c
if (mds >= mdsc->max_sessions || mdsc->sessions[mds] != sessions[i])
    /* skip — already torn down by mds_peer_reset or handle_session */
```

This prevents the `BUG_ON` in `__unregister_session()` from firing.

### Interaction with mds_peer_reset

`mds_peer_reset()` handles MDS-initiated connection resets. It still
uses `send_mds_reconnect()` for the RECONNECTING case (valid — the MDS
IS in RECONNECT state).

If `mds_peer_reset` races with the manual reset workfn, the race guard
in the teardown loop handles it: if `mds_peer_reset` already tore down
the session, the workfn skips it.

## Key files

### Kernel

| File | What |
|------|------|
| `fs/ceph/mds_client.h` | `ceph_client_reset_phase` enum, `ceph_client_reset_state` struct, constants |
| `fs/ceph/mds_client.c` | `ceph_mdsc_schedule_reset()`, `ceph_mdsc_wait_for_reset()`, `ceph_mdsc_reset_workfn()`, `ceph_mdsc_reset_complete()`, `ceph_reset_phase_name()` |
| `fs/ceph/debugfs.c` | `reset_status_show()`, `reset_trigger_write()`, `reset_inject_error_write()` |
| `fs/ceph/locks.c` | `ceph_lock()`, `ceph_flock()` — reset gating for lock acquisition |

### Tests

| File | What |
|------|------|
| `reset_stress.sh` | Single-client stress: I/O + renames + reset injection |
| `validate_consistency.py` | Post-run validator: namespace, data, rename, recovery invariants |
| `reset_corner_cases.sh` | 5 targeted tests: inject_error, EBUSY, dirty_caps, flock, unmount |
| `run_validation.sh` | Single-command runner: all stages with per-stage timeouts |
| `client_stress.sh` | Multi-client stress actor |
| `cap_monkey.sh` | Multi-client chaos agent |
| `validate_concurrent.py` | Multi-client validator |

## Validation

```bash
sudo ./tools/testing/selftests/filesystems/ceph/run_validation.sh \
    --mount-point /mnt/mycephfs
```

5 stages, ~6 minutes, exit 0 = all pass. See `client_reset_testing.md`
for detailed expected output and failure analysis.

## Build

```bash
make -j$(nproc) LLVM=1 LLVM_IAS=1 CC='ccache clang' -s ARCH=x86_64
```

## Before submission

1. Drop the two DO NOT COMMIT commits (8, 9)
2. Consider squashing commits 6+7 into commit 3 (or keep as incremental patches)
3. Split commit 3 if reviewers request it (debugfs, workfn, blocking — see v1 review S6)
4. Update cover letter with v2 design rationale
5. Remove `client_reset_dir/` from the tree

## Historical documents in this directory

| File | What |
|------|------|
| `client_reset_v1.md` | v1 review findings + Slava response plan |
| `client_reset_design_v2.md` | v2 design doc (drain, teardown, what's lost) |
| `client_reset_sm_design.md` | State machine design spec |
| `client_reset_testing.md` | Detailed test plan with expected output |
| `codex_reset_v2_review.md` | Codex review of v2 implementation |
| `opus_reset_v2_review.md` | Opus review of v2 implementation |
