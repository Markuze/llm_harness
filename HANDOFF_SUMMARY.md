# Handoff Summary

## What this pack is for

This pack is meant to survive being moved out of the Linux tree and used to start a dedicated `agentic-harness` repository and a fresh conversation.

It captures three things:
- the current implementation, copied verbatim under `references/`
- the extraction plan and generic repo shape
- the design decisions made during the build-out of the current harness

## Current harness capabilities
- three-role loop: Worker, Reviewer-1, Orchestrator
- session resume is the default; `--reset` forces fresh bootstrap
- non-reset startup runs an Orchestrator coherency pass before the main loop
- control-state normalization and coherency recovery for invalid `.agentic_env`
- local build, review, commit, external test, post-test orchestration flow
- stop-file / signal-aware early stop checkpoints
- remote validation wrapper with artifact fetch and `dmesg` collection

## What is project-specific today
- the context file contents
- the testing doc contents
- the coherency rules contents
- the build command
- the external validation wrapper behavior
- the review base commit

## What should become generic in the new repo
- the core loop script
- control-state and coherency recovery behavior
- status logging
- role contract and prompt assembly
- profile loading and file layout
