# NeighborGov

A decentralized local democracy smart contract for transparent community decision-making and HOA-alternative governance. Built on the Stacks blockchain using Clarity, NeighborGov enables neighborhood communities to manage shared resources, make collective decisions, and allocate funds through tokenized voting.

## Overview

NeighborGov provides a blockchain-based governance system for local communities seeking transparent, democratic alternatives to traditional homeowner associations (HOAs). Members contribute funds to a community treasury, receive governance tokens proportional to their contributions, and participate in proposal-based decision-making.

## Features

- **Tokenized Governance**: Members receive governance tokens (neighbor-token) based on their financial contributions (1 token per 1 STX)
- **Democratic Voting**: One-token-one-vote system with configurable quorum and approval thresholds
- **Proposal System**: Create and vote on three types of proposals:
  - Funding proposals for community projects
  - Rule changes for governance parameters
  - General community decisions
- **Community Treasury**: Pooled fund management with transparent allocation through voting
- **Membership Management**: Join, contribute, deactivate, and reactivate membership
- **Voting Power Tracking**: Dynamic voting power based on token holdings
- **Proposal Execution**: Automatic execution of passed proposals after voting period ends
- **Vote Transparency**: All votes and proposal outcomes are permanently recorded on-chain

## Technical Specifications

### Blockchain Platform
- **Network**: Stacks
- **Language**: Clarity 3
- **Token Standard**: SIP-010 Fungible Token (neighbor-token)

### Governance Parameters

| Parameter | Value | Description |
|-----------|-------|-------------|
| Voting Period | 1440 blocks (~10 days) | Duration for active voting on proposals |
| Quorum | 20% | Minimum participation required for valid vote |
| Approval Threshold | 51% | Percentage of yes votes needed to pass |
| Minimum Contribution | 1,000,000 microSTX (1 STX) | Entry requirement for membership |

### Contract Constants

```clarity
voting-period: u1440          ; ~10 days assuming 10-minute blocks
quorum-percentage: u20        ; 20% of members must vote
approval-threshold: u51       ; 51% approval needed
```

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Operation restricted to contract owner |
| u101 | err-not-member | Caller is not a registered member |
| u102 | err-already-member | Address is already a member |
| u103 | err-invalid-proposal | Proposal does not exist |
| u104 | err-proposal-not-active | Voting period has ended |
| u105 | err-already-voted | Member has already voted on proposal |
| u106 | err-insufficient-votes | Quorum not met |
| u107 | err-proposal-expired | Proposal voting period expired |
| u108 | err-proposal-not-passed | Proposal did not meet approval threshold |
| u109 | err-already-executed | Proposal has already been executed |
| u110 | err-invalid-amount | Invalid amount specified |
| u111 | err-insufficient-funds | Community fund has insufficient balance |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity runtime for development and testing
- [Node.js](https://nodejs.org/) (v16 or higher)
- [Stacks Wallet](https://wallet.hiro.so/) for mainnet deployment

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd NeighborGov
```

2. Navigate to the contract directory:
```bash
cd NeighborGov_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify contract syntax:
```bash
clarinet check
```

5. Run tests:
```bash
clarinet test
```

## Usage Examples

### Joining the Neighborhood

Members join by contributing STX to the community fund and receiving governance tokens:

```clarity
;; Join with 5 STX contribution (5,000,000 microSTX)
(contract-call? .NeighborGov join-neighborhood u5000000)
;; Returns: (ok true)
;; Member receives 5 governance tokens
```

### Contributing Additional Funds

Existing members can increase their voting power by contributing more:

```clarity
;; Contribute additional 3 STX
(contract-call? .NeighborGov contribute-to-fund u3000000)
;; Returns: (ok true)
;; Member receives 3 additional governance tokens
```

### Creating a Proposal

Members can create proposals for community decisions:

```clarity
;; Create a funding proposal
(contract-call? .NeighborGov create-proposal
  "Community Garden"
  "Allocate funds to build a shared community garden with irrigation system"
  "funding"
  u2000000  ;; 2 STX requested
  (some 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM))  ;; recipient
;; Returns: (ok u1)  ;; proposal-id
```

```clarity
;; Create a rule change proposal
(contract-call? .NeighborGov create-proposal
  "Update Voting Period"
  "Extend voting period from 10 days to 14 days for complex decisions"
  "rule-change"
  u0
  none)
;; Returns: (ok u2)
```

### Voting on Proposals

Members vote with their full voting power:

```clarity
;; Vote yes on proposal #1
(contract-call? .NeighborGov vote-on-proposal u1 true)
;; Returns: (ok true)

;; Vote no on proposal #2
(contract-call? .NeighborGov vote-on-proposal u2 false)
;; Returns: (ok true)
```

### Executing Passed Proposals

After the voting period ends and if the proposal passes:

```clarity
;; Execute proposal #1 (after voting period + quorum + approval met)
(contract-call? .NeighborGov execute-proposal u1)
;; Returns: (ok true)
;; Funds are deducted from community treasury
```

### Querying Contract State

#### Check Member Information
```clarity
(contract-call? .NeighborGov get-member 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
;; Returns: (some {joined-at: u100, voting-power: u5, is-active: true})
```

#### Check Proposal Status
```clarity
(contract-call? .NeighborGov check-proposal-status u1)
;; Returns: (ok {quorum-met: true, approval-met: true, voting-ended: true, can-execute: true})
```

#### Check Community Fund Balance
```clarity
(contract-call? .NeighborGov get-community-fund)
;; Returns: (ok u10000000)  ;; 10 STX
```

#### Get Voting Power
```clarity
(contract-call? .NeighborGov get-voting-power 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
;; Returns: (ok u5)
```

#### Check Token Balance
```clarity
(contract-call? .NeighborGov get-token-balance 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
;; Returns: (ok u5)
```

## Contract Functions Documentation

### Public Functions

#### join-neighborhood
```clarity
(define-public (join-neighborhood (initial-contribution uint)))
```
Registers a new member and mints governance tokens.

**Parameters:**
- `initial-contribution`: Amount in microSTX (minimum 1,000,000)

**Returns:** `(ok true)` on success

**Errors:**
- `err-already-member`: Address is already registered
- `err-invalid-amount`: Contribution below minimum

---

#### contribute-to-fund
```clarity
(define-public (contribute-to-fund (amount uint)))
```
Allows existing members to contribute additional funds and increase voting power.

**Parameters:**
- `amount`: Additional contribution in microSTX

**Returns:** `(ok true)` on success

**Errors:**
- `err-not-member`: Caller is not a member
- `err-invalid-amount`: Amount is zero or invalid

---

#### create-proposal
```clarity
(define-public (create-proposal
  (title (string-ascii 100))
  (description (string-ascii 500))
  (proposal-type (string-ascii 20))
  (amount uint)
  (recipient (optional principal))))
```
Creates a new proposal for community voting.

**Parameters:**
- `title`: Proposal title (max 100 characters)
- `description`: Detailed description (max 500 characters)
- `proposal-type`: "funding", "rule-change", or "general"
- `amount`: Requested amount for funding proposals (0 for others)
- `recipient`: Recipient address for funding proposals (none for others)

**Returns:** `(ok proposal-id)` on success

**Errors:**
- `err-not-member`: Caller is not an active member
- `err-invalid-proposal`: Invalid proposal parameters
- `err-invalid-amount`: Invalid funding amount
- `err-insufficient-funds`: Requested amount exceeds community fund

---

#### vote-on-proposal
```clarity
(define-public (vote-on-proposal (proposal-id uint) (vote-yes bool)))
```
Casts a vote on an active proposal.

**Parameters:**
- `proposal-id`: ID of the proposal to vote on
- `vote-yes`: true for yes, false for no

**Returns:** `(ok true)` on success

**Errors:**
- `err-not-member`: Caller is not an active member
- `err-invalid-proposal`: Proposal does not exist
- `err-proposal-expired`: Voting period has ended
- `err-already-voted`: Member has already voted

---

#### execute-proposal
```clarity
(define-public (execute-proposal (proposal-id uint)))
```
Executes a proposal that has passed voting requirements.

**Parameters:**
- `proposal-id`: ID of the proposal to execute

**Returns:** `(ok true)` on success

**Errors:**
- `err-invalid-proposal`: Proposal does not exist
- `err-proposal-not-active`: Voting period has not ended
- `err-already-executed`: Proposal already executed
- `err-insufficient-votes`: Quorum not met
- `err-proposal-not-passed`: Approval threshold not met

---

#### deactivate-membership
```clarity
(define-public (deactivate-membership))
```
Temporarily deactivates caller's membership (retains tokens and data).

**Returns:** `(ok true)` on success

**Errors:**
- `err-not-member`: Caller is not a member

---

#### reactivate-membership
```clarity
(define-public (reactivate-membership))
```
Reactivates a previously deactivated membership.

**Returns:** `(ok true)` on success

**Errors:**
- `err-not-member`: Caller is not a member

---

### Read-Only Functions

#### get-member
```clarity
(define-read-only (get-member (member principal)))
```
Retrieves member information.

**Returns:** `(some {joined-at: uint, voting-power: uint, is-active: bool})` or `none`

---

#### get-proposal
```clarity
(define-read-only (get-proposal (proposal-id uint)))
```
Retrieves proposal details.

**Returns:** Proposal data or `none`

---

#### get-vote
```clarity
(define-read-only (get-vote (proposal-id uint) (voter principal)))
```
Retrieves a specific vote record.

**Returns:** `(some {vote: bool, voting-power: uint})` or `none`

---

#### get-total-members
```clarity
(define-read-only (get-total-members))
```
Returns the total number of members.

**Returns:** `(ok uint)`

---

#### get-proposal-count
```clarity
(define-read-only (get-proposal-count))
```
Returns the total number of proposals created.

**Returns:** `(ok uint)`

---

#### get-community-fund
```clarity
(define-read-only (get-community-fund))
```
Returns the current community fund balance in microSTX.

**Returns:** `(ok uint)`

---

#### get-voting-power
```clarity
(define-read-only (get-voting-power (member principal)))
```
Returns a member's current voting power.

**Returns:** `(ok uint)`

---

#### get-token-balance
```clarity
(define-read-only (get-token-balance (account principal)))
```
Returns a member's governance token balance.

**Returns:** `(ok uint)`

---

#### get-member-contributions
```clarity
(define-read-only (get-member-contributions (member principal)))
```
Returns total contributions made by a member.

**Returns:** `(ok uint)`

---

#### check-proposal-status
```clarity
(define-read-only (check-proposal-status (proposal-id uint)))
```
Checks if a proposal can be executed.

**Returns:** `(ok {quorum-met: bool, approval-met: bool, voting-ended: bool, can-execute: bool})`

## Deployment Guide

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deploy --testnet
```

3. Verify deployment:
```bash
clarinet console --testnet
```

### Mainnet Deployment

1. Configure mainnet settings in `settings/Mainnet.toml`

2. Ensure you have sufficient STX for deployment fees

3. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

4. Verify the contract on [Stacks Explorer](https://explorer.stacks.co/)

### Post-Deployment

After deployment, note the contract address and share it with community members. Members can interact with the contract using:
- [Stacks Wallet](https://wallet.hiro.so/)
- [Hiro Platform](https://platform.hiro.so/)
- Custom frontend applications
- Clarinet console for testing

## Security Notes

### Current Implementation Limitations

1. **STX Transfer Mechanism**: The current implementation tracks fund allocation but does not implement actual STX transfers. For production use, the contract should:
   - Accept and hold STX deposits using `stx-transfer?`
   - Implement `stx-transfer?` in the `execute-proposal` function
   - Add proper error handling for failed transfers

2. **Voting Power Calculation**: The `get-total-voting-power` function uses token supply as a proxy. This may include inactive members' tokens. Consider implementing active member iteration for more accurate calculations.

3. **No Proposal Cancellation**: Once created, proposals cannot be cancelled. Consider adding a cancellation mechanism for the proposer or through a super-majority vote.

4. **Token Transfers**: Members can transfer governance tokens to non-members, potentially allowing vote buying. Consider implementing transfer restrictions or delegation mechanisms.

### Best Practices

1. **Audit Recommendations**: Have the contract professionally audited before mainnet deployment with real funds
2. **Start Small**: Begin with small contribution amounts and test all functions thoroughly
3. **Governance Evolution**: Use rule-change proposals to update governance parameters as the community grows
4. **Member Education**: Ensure all members understand the voting process and proposal types
5. **Backup Mechanisms**: Establish off-chain communication channels for emergency coordination
6. **Legal Compliance**: Consult legal counsel regarding local regulations for community governance and fund management

### Known Considerations

- **Block Time Variability**: Stacks block times can vary; monitor actual voting periods
- **Scalability**: Large communities may require optimized member iteration functions
- **Privacy**: All votes are public and permanent on the blockchain
- **Immutability**: Deployed contracts cannot be modified; plan upgrade paths carefully
- **Gas Costs**: Complex proposals with many voters may have higher execution costs

### Recommended Security Measures

1. Test thoroughly on testnet before mainnet deployment
2. Implement multi-signature control for critical contract updates
3. Set reasonable initial limits on proposal funding amounts
4. Monitor contract activity regularly for unusual patterns
5. Maintain emergency contact information for all active members
6. Document all governance decisions off-chain for legal compliance
7. Consider implementing time-locks for large fund transfers
8. Regular community audits of treasury and proposal outcomes

## Contributing

Contributions are welcome! Please consider:
- Adding comprehensive test coverage
- Implementing STX transfer functionality
- Creating a frontend interface
- Improving voting power calculations
- Adding proposal categories and filters
- Implementing delegation mechanisms

## License

This project is provided as-is for community governance purposes. Review and modify according to your community's needs and legal requirements.

## Support

For questions, issues, or feature requests, please open an issue in the repository.

## Version

Current Version: 1.0.0

## Acknowledgments

Built with Clarity on the Stacks blockchain, enabling Bitcoin-secured smart contracts for local governance.
