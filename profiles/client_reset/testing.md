# Testing Guide

## Local prerequisite

The authoritative local prerequisite is `profiles/client_reset/scripts/build.sh`.
Do not treat the branch as upstream-ready unless the current patch stack
builds first.

## External validation entrypoint

Use:

```bash
profiles/client_reset/scripts/run_external_validation.sh --out-dir <dir> --test-result-file <path>
```

The wrapper is the Ceph SSH-based validation flow reused from the
previous workflow.

## Pass contract

Treat validation as passed only if all of these are true:
- the wrapper exits 0
- `test_result.txt` contains `result=pass`
- `test_result.txt` contains `scripted_validation_result=pass`
- the validation log reports the expected Ceph success marker

For upstream readiness, remote validation pass is required on the
current patch stack, not on an earlier branch state.

## Failure interpretation

Environment failures include:
- SSH connectivity failure
- reboot or ready-probe failure
- mount/setup failure unrelated to the rebased code
- missing remote artifacts caused by lab instability

Product failures include:
- Ceph validation stages failing
- kernel warnings, hangs, or dmesg issues caused by the rebased series
- consistency or corner-case failures
- wrapper-detected failure markers from the actual test run

If the failure is clearly environmental and no code change is needed,
the coordinator may choose `test` to rerun validation.

If the failure indicates a code or patch-series problem, the
coordinator should choose `continue`.

## Notes for the coordinator

- Do not choose `stop` unless both local build and remote validation
  have passed on the branch you consider final.
- Validation pass alone is not enough if the patch series is still not
  acceptable for upstream submission.
