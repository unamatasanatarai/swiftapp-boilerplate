---
description: Reduce CRAP scores below the threshold, file by file
argument-hint: [optional file path to focus on]
---
Follow tools/crap/DECRAPIFY.md exactly. Start with `crap check --recompute`.
Focus: $ARGUMENTS (if empty, take files in order of worst CRAP score).
Work one file at a time, verify with `make test` and `crap check`, and commit per file.
