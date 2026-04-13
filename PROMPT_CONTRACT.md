# Prompt Contract

## Worker
- reads the project context at bootstrap only
- resume prompt should stay short
- authoritative turn prompt: `read task.md and fix accordingly`
- should prefer the provided build entry point over inventing its own

## Reviewer-1
- reads the project context at bootstrap only
- resume prompt should stay short
- should write only review text
- should not propose multiple control paths; that is the Orchestrator's job

## Orchestrator
- reads context, testing doc, and coherency rules at bootstrap only
- must write only supported control actions: `continue`, `commit`, `test`, `stop`
- must not ask the user questions from inside the loop
- may record legitimate open questions, but still must choose one valid next action
- should aggressively remove vestigial and out-of-scope code instead of carrying loose ends forward
