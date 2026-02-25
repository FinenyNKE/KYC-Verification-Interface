# KYC Verification Smart Contract

## Overview

The **KYC Verification Smart Contract** is an on-chain identity verification system deployed on the **Stacks blockchain**.  
It allows users to submit identity proofs by staking a bond and receiving a verification level.  
A designated **Compliance Officer** can approve, reject, or adjust verification levels.  
The contract also supports system freeze, bond management, and emergency reclaim mechanisms.

This system is suitable for applications requiring **on-chain KYC**, such as DeFi platforms, NFT marketplaces, or other regulated digital services.

---

## Features

### User Features
- Submit identity for verification with a bond.
- Redeem or resubmit verification bonds.
- Track verification level and bond balance.
- Check pending verification status.

### Compliance Officer Features
- Approve or reject pending verifications.
- Slash bonds of rejected verifications.
- Freeze or unfreeze the system in emergencies.
- Emergency reclaim of contract funds.
- Seize bonds for compliance reasons.
- Manually adjust verification levels.
- Reset pending verification requests.

### Security & Governance
- Operator-only functions for sensitive actions.
- Bond-based incentive ensures compliance.
- Pending verification tracking prevents duplicate submissions.
- Maximum verification level enforced.
- System-wide freeze in case of attack or maintenance.

---

## Constants & Parameters

| Constant | Description |
|----------|-------------|
| `COMPLIANCE-OFFICER` | The principal that manages approvals, slashing, and system controls |
| `BOND-RATE` | Bond fee rate for verification submissions (0.06% = 6 basis points) |
| `PRECISION-BASE` | Denominator for basis point calculations (10000) |
| `MAX-VERIFICATION-LEVEL` | Maximum allowed verification level (5) |

---

## Data Variables

| Variable | Description |
|----------|-------------|
| `verified-count` | Total verified identities |
| `bond-treasury` | STX held as verification bonds |
| `system-frozen` | Indicates if the system is frozen |
| `audit-in-progress` | Indicates if an audit is ongoing |
| `pending-count` | Number of pending verifications |

---

## Maps

| Map | Description |
|-----|-------------|
| `identity-bonds` | Records bond amount for each identity (principal) |
| `verification-level` | Tracks verification level per identity |
| `pending-verifications` | Tracks pending verification submissions |

---

## Core Functions

### Read-Only

| Function | Description |
|----------|-------------|
| `get-identity-bond(subject)` | Returns the STX bond of a user |
| `get-verification-level(subject)` | Returns the verification level of a user |
| `get-pending-status(subject)` | Returns `true` if the user has a pending verification |
| `get-verified-count()` | Total verified identities |
| `get-bond-treasury()` | Total STX in bond treasury |
| `calculate-bond-fee(amount)` | Calculates the processing fee for a bond submission |
| `get-treasury-balance()` | Contract’s live STX balance |
| `is-system-frozen()` | Returns system freeze status |

### User Functions

| Function | Description |
|----------|-------------|
| `submit-for-verification(bond-amount)` | Submit identity and bond for verification |
| `redeem-bond(level)` | Redeem bond after verification or re-submission |
| `resubmit-verification(bond-amount)` | Resubmit verification with processing fee |

### Compliance Officer Functions

| Function | Description |
|----------|-------------|
| `approve-verification(subject)` | Approve pending verification |
| `reject-verification(subject, slash-amount)` | Reject pending verification and slash bond |
| `set-system-frozen(frozen)` | Freeze/unfreeze the system |
| `seize-bonds(amount)` | Seize bonds for compliance purposes |
| `emergency-reclaim(amount)` | Emergency withdrawal of funds |
| `increase-verification-level(subject, levels)` | Manually increase verification level |
| `decrease-verification-level(subject, levels)` | Manually decrease verification level |
| `reset-pending(subject)` | Reset pending verification request |

---

## Error Codes

| Error | Code | Description |
|-------|------|-------------|
| `ERR-OFFICER-ONLY` | u400 | Function restricted to compliance officer |
| `ERR-ALREADY-VERIFIED` | u401 | Identity already verified |
| `ERR-IDENTITY-NOT-FOUND` | u402 | Identity not registered |
| `ERR-INVALID-LEVEL` | u403 | Level operation invalid (too high or low) |
| `ERR-SYSTEM-FROZEN` | u404 | System is frozen |
| `ERR-VERIFICATION-PENDING` | u405 | Verification already pending |
| `ERR-BOND-INSUFFICIENT` | u406 | Insufficient bond |
| `ERR-TRANSFER-FAILED` | u407 | STX transfer failed |
| `ERR-LEVEL-CALC-FAULT` | u408 | Error calculating verification level |
| `ERR-BOND-SHORTFALL` | u409 | Not enough bond for slashing |
| `ERR-RECLAIM-FAILED` | u410 | Emergency reclaim failed |
| `ERR-NO-PENDING` | u411 | No pending verification to act on |
| `ERR-LEVEL-OVERFLOW` | u412 | Verification level exceeds maximum |

---

## Usage Example

```clarity
;; User submits identity for verification
(submit-for-verification u5000000)

;; Officer approves verification
(approve-verification 'ST1EXAMPLE...')

;; Check verification level
(get-verification-level 'ST1EXAMPLE...')