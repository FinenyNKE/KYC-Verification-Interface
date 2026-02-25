# KYC Verification Interface — Stacks Smart Contract

A decentralized know-your-customer (KYC) verification status registry on the Stacks blockchain. Subjects post STX bonds to signal verification intent; bond size determines verification level. The compliance officer controls system access and can seize bonds for violations.

## Overview

The KYC Verification Interface provides a transparent, on-chain record of verification status without storing personal data. Verification level is a function of the bond posted relative to the treasury — larger bonds yield higher standing. Bonds can be redeemed proportionally, allowing the system to accommodate off-chain KYC workflows.

## Features

- **Bond-Based Verification**: Subjects post STX bonds to register verification status
- **Tiered Levels**: Verification level is proportional to bond size relative to the treasury
- **Bond Redemption**: Subjects can reclaim their proportional share of the treasury
- **Bond Seizure**: Compliance officer can slash bonds for policy violations
- **System Freeze**: All activity can be halted instantly by the compliance officer
- **Emergency Recovery**: Admin safety drain for contract recovery

## Contract Architecture

### Data Structures

| Map | Key | Value | Purpose |
|-----|-----|-------|---------|
| `identity-bonds` | `principal` | `uint` | Recorded bond amount per subject |
| `verification-level` | `principal` | `uint` | Proportional verification level |

### Key Constants

| Constant | Value | Description |
|----------|-------|-------------|
| `BOND-RATE` | `6` | 6 basis points (0.06%) resubmission fee |
| `PRECISION-BASE` | `10000` | Divisor for fee calculations |

## Function Reference

### Public Functions

#### `submit-for-verification (bond-amount uint)`
Posts `bond-amount` microSTX as a verification bond. Issues proportional verification level to the caller.

#### `redeem-bond (level uint)`
Redeems `level` units for their proportional share of the live treasury balance.

#### `resubmit-verification (bond-amount uint)`
Re-submits a verification with bond amount plus the processing fee.

#### `set-system-frozen (frozen bool)`
Compliance officer only. Freezes or unfreezes all contract operations.

#### `seize-bonds (amount uint)`
Compliance officer only. Seizes up to `amount` from the bond treasury (e.g. for AML violations).

#### `emergency-reclaim (amount uint)`
Compliance officer only. Unrestricted emergency withdrawal.

### Read-Only Functions

| Function | Returns |
|----------|---------|
| `get-identity-bond (principal)` | Bond posted by a subject |
| `get-verification-level (principal)` | Current verification level |
| `get-verified-count` | Total subjects in the registry |
| `get-bond-treasury` | Recorded treasury balance |
| `calculate-bond-fee (uint)` | Processing fee for a given amount |
| `get-treasury-balance` | Live STX balance of contract |
| `is-system-frozen` | Whether the system is active |

## Error Codes

| Code | Constant | Meaning |
|------|----------|---------|
| `u400` | `ERR-OFFICER-ONLY` | Caller is not the compliance officer |
| `u401` | `ERR-ALREADY-VERIFIED` | Subject is already verified |
| `u402` | `ERR-IDENTITY-NOT-FOUND` | No record for this subject |
| `u403` | `ERR-INVALID-LEVEL` | Requested level exceeds balance |
| `u404` | `ERR-SYSTEM-FROZEN` | System is currently frozen |
| `u405` | `ERR-VERIFICATION-PENDING` | Prior submission still pending |
| `u406` | `ERR-BOND-INSUFFICIENT` | Bond amount too low |
| `u407` | `ERR-TRANSFER-FAILED` | STX transfer failed |
| `u408` | `ERR-LEVEL-CALC-FAULT` | Division by zero in level calc |
| `u409` | `ERR-BOND-SHORTFALL` | Seizure exceeds treasury |
| `u410` | `ERR-RECLAIM-FAILED` | Emergency reclaim failed |