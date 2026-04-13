# Bootstrap Checklist For A New Standalone Repo

1. Copy the core loop script into `bin/agentic-loop.sh`.
2. Create `profiles/example/` with `profile.env`, `context.md`, `testing.md`, `loop_coherency_rules.md`, and scripts.
3. Point the loop defaults at the example profile.
4. Verify bootstrap/resume smoke test still works.
5. Verify a non-reset coherency pass works with saved state.
6. Verify external validation writes a valid `test_result.txt`.
7. Add shell linting and syntax checks in CI.
8. Add a minimal README with one reset run and one resume run example.
