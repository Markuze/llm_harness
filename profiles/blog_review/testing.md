# Testing Guide

## Validation entrypoint

- `profiles/blog_review/scripts/run_external_validation.sh --out-dir <dir> --test-result-file <path>`

## Current validation contract

This profile does not require runtime or external testing inside the
harness.

The wrapper exists only to record that manual testing is deferred.

Treat validation as passed when:
- the wrapper exits 0
- `test_result.txt` contains `result=pass`
- `test_result.txt` contains `scripted_validation_result=pass`
- the summary says that manual testing is deferred outside the harness

## Failure interpretation

Failures in this profile are limited to:
- broken wrapper behavior
- malformed `test_result.txt`
- future profile misconfiguration

They are not product/runtime failures unless you later replace the stub
with a real validation flow.

## Notes for the coordinator

- do not wait for runtime testing in this profile
- do not treat the stub wrapper as evidence of runtime correctness
- stop is allowed when the branch is upstream-ready from code review,
  patch-series quality, and local patch-hygiene perspective
