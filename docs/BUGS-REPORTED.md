# GitHub Issues Filed

Documentation of bugs encountered and reported while operating a Tempo RPC node on Moderato testnet.

## Overview

During my node operation from January–February 2026, I encountered recurring gas validation errors at multiple block heights. These issues were documented via GitHub issues to help the Tempo team improve testnet stability.

---

## Issue #1: Gas Validation Error at Block 301,479

**Version:** v1.0.0-rc.3  
**Date:** January 2026  
**Status:** Filed

### Error

```
ERROR Stage encountered a validation error: block gas used mismatch: 
got 2970646, expected 2968546
stage=Execution bad_block=301479
```

### Description

Node syncs successfully until block 301,479, then encounters a gas validation mismatch. The difference of 2,100 gas causes the node to fail validation and enter an infinite retry loop, unable to progress.

### Impact

- Node stuck for 5+ hours
- Could not sync past this block
- Required waiting for new release

---

## Issue #2: Gas Validation Error at Block 4,943,007

**Version:** v1.1.4  
**Date:** February 15, 2026  
**Status:** Filed

### Error

```
ERROR Stage encountered a validation error: block gas used mismatch: 
got 43673686, expected 43649570
stage=Execution bad_block=4943007
```

### Description

After upgrading to v1.1.4, node encountered another gas validation error at a different block height. RPC remained frozen at block 4,942,324 while consensus layer continued receiving live blocks (5,063,936+).

### Impact

- Node stuck in unwind loop
- Multiple restarts produced identical error
- Network-level issue affecting all v1.1.4 nodes

---

## Issue #3: Recurring Sync Failures (v1.3.1)

**Version:** v1.3.1  
**Date:** February 25, 2026  
**Status:** Filed (final issue before shutdown)

### Error

```
ERROR Stage encountered a validation error: block gas used mismatch: 
got 17205410, expected 17184872
stage=Execution bad_block=6033686
```

### Description

Pattern of recurring gas validation errors at multiple block heights:

- Block 208,657 (January 13)
- Block 4,943,007 (February 15)
- Block 6,033,686 (February 23)
- Additional blocks between 6,031,548 – 6,146,728

Node repeatedly syncs to a certain block, hits gas validation error, unwinds to last valid state, and repeats indefinitely.

### Impact

- Testnet unreliable for continuous operation
- Node operators unable to maintain sustained sync
- Demonstrates recurring issue across multiple versions

---

## Pattern Analysis

| Block | Version | Gas Difference | Date |
|-------|---------|----------------|------|
| 301,479 | rc.3 | 2,100 | Jan 2026 |
| 4,943,007 | v1.1.4 | 24,116 | Feb 15 |
| 6,033,686 | v1.3.1 | 20,538 | Feb 23 |

**Observation:** Gas validation mismatches occur at different block heights across different versions, suggesting an underlying issue in gas calculation or block production rather than a one-time bug.

---

## Why I Filed These Issues

1. **Help the team** — Detailed bug reports with logs help developers reproduce and fix issues
2. **Document the problem** — Creates a record for other operators experiencing the same issues
3. **Show engagement** — Demonstrates active participation in testnet, not just passive operation
4. **Improve the network** — Contributes to testnet stability before mainnet launch

---

## Filing Good Bug Reports

When I filed these issues, I included:

- Tempo version and commit hash
- OS and hardware specs
- Full error message with context
- Steps to reproduce
- Block numbers and gas values
- Impact description

This level of detail helps developers quickly understand and address the issue.

---

## Outcome

My node operation ended February 25, 2026 when VPS subscription expired. Despite recurring issues, I:

- Maintained node through multiple version upgrades (rc.3 → v1.3.1)
- Filed 3 detailed GitHub issues documenting bugs
- Contributed to testnet by identifying recurring patterns
- Backed up validator keys for potential future participation

The bugs I reported help improve Tempo for all future operators.
