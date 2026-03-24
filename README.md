# Propgate-Proposal-Fee-Mechanism

# PropGate

**PropGate** is an on-chain proposal submission and fee management protocol built on the Stacks blockchain using the Clarity smart contract language.

It enables decentralized proposal creation, reviewer coordination, and fee-gated access to governance content.

---

## Overview

PropGate provides a transparent and programmable system for:

- Submitting proposals on-chain
- Charging access fees for proposal review
- Assigning reviewer weights
- Managing proposal lifecycle and ownership

All operations are enforced through deterministic Clarity smart contracts.

---

## Core Concepts

### 1. Proposals
A proposal represents a governance or content submission defined by:
- Title
- Body
- Content hash (off-chain reference)
- Submission fee
- Deliberation duration

Each proposal is owned by a **proposer**.

---

### 2. Proposers
Proposers:
- Submit proposals
- Set fees and deliberation windows
- Assign reviewer weights
- Receive fee payments
- Control proposal lifecycle

---

### 3. Reviewers
Reviewers are assigned weights (in BPS) that determine their share in potential fee distributions.

- `10000 BPS = 100%`

---

### 4. Fee Payers
Users who:
- Pay to access proposals
- Receive time-bound access based on deliberation period

---

## Data Structures

### `proposal-queue`
Stores proposal metadata:
- proposer
- proposal-title
- proposal-body
- content-hash
- submitted-block
- submission-fee
- deliberation-days
- proposal-open

---

### `reviewer-weights`
Tracks reviewer allocation:
- proposal-id
- reviewer
- weight-bps

---

### `fee-payments`
Stores access/payment records:
- payment-expiry
- submission-tier
- fee-amount

---

## Read-Only Functions

### `read-proposal(proposal-id)`
Returns proposal details.

### `read-fee-payment(proposal-id, payer)`
Returns payment record.

### `read-reviewer-weight(proposal-id, reviewer)`
Returns reviewer allocation.

### `payment-still-valid(proposal-id, payer)`
Checks if access is still valid.

### `proposal-count()`
Returns total proposals created.

### `proposal-id-valid(proposal-id)`
Checks if a proposal exists.

---

## Public Functions

### 1. Submit Proposal

```clarity
(submit-proposal title body hash fee deliberation-days)
```

Creates a new proposal.

**Requirements:**
- Fee > 0
- Deliberation period > 0

---

### 2. Assign Reviewer Weight

```clarity
(assign-reviewer-weight proposal-id reviewer weight-bps)
```

Assigns or updates reviewer allocation.

**Constraints:**
- Only proposer can call
- Max = 10000 BPS

---

### 3. Pay Submission Fee

```clarity
(pay-submission-fee proposal-id tier)
```

Grants access to a proposal.

**Process:**
- Transfers STX fee to proposer
- Stores access record with expiry

---

### 4. Distribute Fee Pool

```clarity
(distribute-fee-pool proposal-id amount)
```

**Note:** Placeholder function (distribution logic not implemented yet)

---

### 5. Amend Proposal

```clarity
(amend-proposal id title body fee days open)
```

Updates proposal metadata.

**Restrictions:**
- Only proposer
- Valid fee and duration

---

### 6. Delegate Proposal Ownership

```clarity
(delegate-proposal-ownership proposal-id delegate)
```

Transfers proposal ownership.

---

## Error Codes

| Code | Meaning |
|------|--------|
| u1 | Proposer only |
| u2 | Proposal duplicate |
| u3 | Proposal missing |
| u4 | Invalid input |
| u5 | Queue closed |
| u6 | Fee payment failed |
| u7 | Weight overflow |
| u8 | Fee not set |
| u9 | Deliberation cannot be zero |
| u10 | Invalid proposal ID |
| u11 | Null reviewer |

---

## Current Limitations

- No enforcement of reviewer payout distribution
- No DAO governance integration
- No spam protection beyond fees
- No proposal versioning/history tracking
- Fee distribution logic not implemented

---

## Future Improvements

- Automated reviewer reward distribution
- DAO-based proposal governance
- Proposal voting and quorum systems
- Content moderation layers
- Multi-tier access control
- Off-chain storage integrations (IPFS/Arweave)

---

## Development

### Requirements
- Stacks blockchain
- Clarity tooling (Clarinet recommended)

### Suggested Workflow
1. Clone repository
2. Write tests using Clarinet
3. Deploy to testnet
4. Interact via wallet or scripts

---

## License

MIT License

---

## Contributing

Contributions are welcome. Please open issues or submit pull requests.
