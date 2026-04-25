# BLOG Ceph Patchset Context

This file is the working guardrail for the current BLOG/Ceph patch series.
It should keep the design intent explicit and separate that from the remaining
problems that still need to be fixed.

## Design Goals

1. Preserve the original BLOG functionality for binary trace recording and
   later recovery/deserialization.
2. Keep the Ceph integration bounded to Ceph code instead of adding a
   permanent `task_struct` field or a cross-subsystem core hook.
3. Cache the BLOG context on demand through `struct ceph_journal_info` in
   `current->journal_info`, only for the duration of a Ceph VFS entry/exit
   window.
4. Preserve the existing `mds_req` behavior that also relies on
   `current->journal_info`, especially for xattr and trace-related paths.
5. Make the patchset reviewable and bisectable:
   each patch should compile, avoid forward references, and have a tight scope.
6. Keep logging behavior safe when BLOG is unavailable:
   if the cached BLOG context is absent, or when `DEBUG_FS=n`, Ceph must fall
   back to normal `dout`/`doutc` behavior instead of silently dropping logs.
7. Improve the memory story enough for upstream review:
   smaller per-context buffers, runtime-sized preallocation, and a smaller
   retained free list.
8. Keep concurrency rules explicit and correct:
   no unsafe reset against active writers, correct task-context lookup, and no
   silent corruption in reserve/commit paths.
9. Preserve end-to-end observability through debugfs and selftests when BLOG
   is enabled.

## What The Current Patchset Does Well

1. The series is now split into a reviewable 15-patch shape that broadly
   matches the breakup plan.
2. The old hard build break from using `&current` in the rhashtable lookup is
   fixed.
3. `struct ceph_journal_info` now carries both the cached BLOG context and the
   `mds_req`, which preserves the Ceph state-handling intent.
4. `bout` and `boutc` now fall back to `dout` and `doutc` when there is no
   cached BLOG context.
5. When `DEBUG_FS=n`, Ceph no longer instantiates the BLOG module context, so
   the fallback policy is now aligned with the desired design.
6. The per-context buffer size is reduced from the earlier large default to
   `128KB`.
7. Preallocation is now runtime-sized with `num_possible_cpus() * 4 + 128`,
   and the retained pool is smaller via `num_possible_cpus() + 32`.
8. The debugfs `clear` path no longer directly resets active contexts from the
   reader side; it now defers reset to the writer side.
9. The series includes selftest scaffolding and a smoke test for Ceph BLOG.

## What Is Still Lacking

### Hard blockers

1. The current `CEPH_BLOG_LOG` and `CEPH_BLOG_LOG_CLIENT` macros still fail to
   build for zero-argument log sites because they expand to an empty `if`
   body around `blog_ser(...)`. This is currently a real compile blocker under
   a normal kernel build with warnings treated as errors.
2. The patchset is therefore not yet upstream-ready.

### Correctness issues still to fix

1. Client ID allocation still has an off-by-one bug: ID `255` is never used
   even though the declared Ceph BLOG client space allows `1..255`.
2. First-use source registration is still racy. Two CPUs can hit the same
   callsite at once, allocate multiple source IDs, and permanently waste one.
   This may not corrupt a single log line, but it is still sloppy and can
   exhaust the source table earlier than necessary.

### Semantics that are improved but still awkward

1. `debugfs clear` is intentionally deferred now. That avoids the writer race,
   but read-after-clear can still show stale entries for contexts that have not
   written again yet. This behavior may be acceptable, but it must be either
   tightened or documented very clearly in the review notes and commit message.
2. The logging path still assumes a single outstanding reservation per context.
   That rule is now documented and guarded, but it remains a fragile contract
   and should stay explicit in both comments and review notes.

### Validation still missing

1. The updated series needs another clean build pass after fixing the macro
   blocker.
2. The key Ceph/BLOG checkpoints should be revalidated after each fix:
   build, `git diff --check`, and if possible the Ceph BLOG selftest flow.

## Immediate Fix Order

1. Fix the `CEPH_BLOG_LOG*` macro build failure for zero-argument messages.
2. Fix the client ID off-by-one handling.
3. Tighten or serialize first-use source ID registration.
4. Decide whether deferred `clear` semantics are acceptable as-is or need a
   stronger contract.
5. Re-run build and review validation.

## Non-Negotiable Constraints

1. Do not reintroduce a permanent Ceph-specific field into `task_struct`.
2. Do not drop the `struct ceph_journal_info` approach.
3. Do not regress the `mds_req` behavior carried in `journal_info`.
4. Do not silently drop Ceph logs when BLOG is unavailable.
5. Keep the series bisectable and avoid forward references between patches.
6. Prefer smaller, reviewable fixes over another large rewrite patch.

## Current Series Shape

The current branch has the following patch order after `v7.0-rc1`:

1. `lib/blog: add build plumbing and public headers`
2. `lib/blog: add BLOG serialization and deserialization`
3. `lib/blog: add BLOG pagefrag storage`
4. `lib/blog: add BLOG magazine allocator`
5. `lib/blog: add logger core and per-module context management`
6. `ceph: add CONFIG_CEPH_BLOG and Ceph BLOG scaffolding`
7. `ceph: switch MDS request plumbing to struct ceph_journal_info`
8. `ceph: add BLOG debugfs interface`
9. `ceph: add bout and boutc wrappers for BLOG`
10. `ceph: convert VFS-facing paths to bout and boutc`
11. `ceph: convert metadata and session paths to bout and boutc`
12. `ceph: convert remaining helper paths to bout and boutc`
13. `selftests: register ceph_blog and add build scaffolding`
14. `selftests: add Ceph BLOG collection helpers`
15. `selftests: add Ceph BLOG smoke test`

## Working Rule For The Next Iteration

When editing this series, measure each change against the design goals first.
If a fix improves behavior but violates the goals above, it is the wrong fix.
