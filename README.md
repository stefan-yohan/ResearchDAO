# ResearchDAO

On-chain voting platform for research publication decisions and conference presentation selection through multi-reviewer consensus and delegation support.

## Overview

ResearchDAO is a decentralized governance system built on the Stacks blockchain using Clarity smart contracts. It provides a transparent, immutable framework for academic research communities to make collective decisions about research publications and conference presentations through a structured voting process.

## Features

- **Multi-Reviewer Consensus**: Proposals require minimum reviewer participation with weighted voting support
- **Dual Proposal Types**: Support for both publication and presentation proposals
- **Vote Delegation**: Reviewers can delegate voting power to trusted peers for specific proposals
- **Weighted Voting**: Custom vote weights for reviewers to reflect expertise or reputation
- **Time-Bound Voting**: Configurable voting periods with automatic expiration
- **Three Vote Options**: Accept, reject, or abstain on each proposal
- **Transparent Results**: All votes and results stored immutably on-chain
- **Access Control**: Owner-managed reviewer authorization system
- **Proposal Cancellation**: Proposers and contract owner can cancel proposals before finalization

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Contract Version**: 1.0.0
- **Max Title Length**: 256 ASCII characters
- **Max Description Length**: 1024 UTF-8 characters
- **Default Vote Weight**: 1 (customizable per reviewer)

### Data Structures

#### Proposals
Stores all proposal information including metadata, voting statistics, and results:
- Title and description
- Proposer principal
- Proposal type (publication/presentation)
- Time tracking (created block, voting end block)
- Minimum reviewer requirement
- Vote tallies (accept, reject, abstain)
- Finalization status and result

#### Reviewers
Tracks authorized reviewers and their activity:
- Active status
- Total reviews completed
- Join block height

#### Votes
Records individual votes with full audit trail:
- Vote choice (accept/reject/abstain)
- Voting block height
- Vote weight applied

#### Delegations
Manages vote delegation relationships:
- Delegator and delegate principals
- Delegation block height
- Per-proposal scoping

#### Vote Weights
Custom voting power assignments for reviewers

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) v2.0 or later
- Node.js v18 or later
- npm or yarn package manager

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd ResearchDAO
```

2. Install dependencies:
```bash
cd ResearchDAO_contract
npm install
```

3. Verify installation:
```bash
clarinet check
```

## Usage Examples

### Adding Reviewers (Contract Owner)

```clarity
;; Add a new reviewer to the platform
(contract-call? .ResearchDAO add-reviewer 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

### Setting Custom Vote Weights (Contract Owner)

```clarity
;; Assign a vote weight of 3 to a senior reviewer
(contract-call? .ResearchDAO set-vote-weight 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7 u3)
```

### Creating a Publication Proposal

```clarity
;; Create a proposal for a research publication
(contract-call? .ResearchDAO create-proposal
    "Novel Consensus Mechanism for Academic Validation"
    "This paper proposes a blockchain-based peer review system..."
    u1  ;; proposal-type-publication
    u144  ;; voting duration (approximately 1 day in blocks)
    u3  ;; minimum 3 reviewers required
)
```

### Creating a Presentation Proposal

```clarity
;; Create a proposal for conference presentation
(contract-call? .ResearchDAO create-proposal
    "Decentralized Science: A New Paradigm"
    "Presentation on DeSci applications in academic publishing..."
    u2  ;; proposal-type-presentation
    u288  ;; voting duration (approximately 2 days in blocks)
    u5  ;; minimum 5 reviewers required
)
```

### Casting a Vote

```clarity
;; Vote to accept a proposal
(contract-call? .ResearchDAO cast-vote u0 u1)  ;; proposal-id 0, vote-accept

;; Vote to reject a proposal
(contract-call? .ResearchDAO cast-vote u1 u2)  ;; proposal-id 1, vote-reject

;; Abstain from voting
(contract-call? .ResearchDAO cast-vote u2 u3)  ;; proposal-id 2, vote-abstain
```

### Delegating Voting Power

```clarity
;; Delegate voting power to another reviewer for a specific proposal
(contract-call? .ResearchDAO delegate-vote
    u0  ;; proposal-id
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7  ;; delegate principal
)
```

### Casting a Delegated Vote

```clarity
;; Cast vote on behalf of a delegator
(contract-call? .ResearchDAO cast-delegated-vote
    u0  ;; proposal-id
    u1  ;; vote-accept
    'SP1HTBVD3JG9C05J7HBJTHGR0GGW7KXW28M5JS8QE  ;; delegator principal
)
```

### Finalizing a Proposal

```clarity
;; Finalize proposal after voting period ends
(contract-call? .ResearchDAO finalize-proposal u0)
```

### Querying Proposal Information

```clarity
;; Get proposal details
(contract-call? .ResearchDAO get-proposal u0)

;; Check if voting is still active
(contract-call? .ResearchDAO is-voting-active u0)

;; Get current proposal count
(contract-call? .ResearchDAO get-proposal-nonce)
```

### Querying Reviewer Information

```clarity
;; Get reviewer status and statistics
(contract-call? .ResearchDAO get-reviewer 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)

;; Check if user is an active reviewer
(contract-call? .ResearchDAO is-active-reviewer 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)

;; Get reviewer's vote weight
(contract-call? .ResearchDAO get-vote-weight 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

### Querying Vote Information

```clarity
;; Get vote details for a specific voter on a proposal
(contract-call? .ResearchDAO get-vote u0 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)

;; Get delegation information
(contract-call? .ResearchDAO get-delegation 'SP1HTBVD3JG9C05J7HBJTHGR0GGW7KXW28M5JS8QE u0)
```

## Contract Functions Documentation

### Public Functions

#### add-reviewer
```clarity
(define-public (add-reviewer (new-reviewer principal)))
```
**Access**: Contract owner only
**Description**: Adds a new authorized reviewer to the platform
**Parameters**:
- `new-reviewer`: Principal address of the new reviewer
**Returns**: `(ok true)` on success
**Errors**:
- `err-owner-only` (u100): Caller is not the contract owner
- `err-already-exists` (u102): Reviewer already exists

#### remove-reviewer
```clarity
(define-public (remove-reviewer (reviewer principal)))
```
**Access**: Contract owner only
**Description**: Deactivates an existing reviewer
**Parameters**:
- `reviewer`: Principal address of the reviewer to remove
**Returns**: `(ok true)` on success
**Errors**:
- `err-owner-only` (u100): Caller is not the contract owner
- `err-not-found` (u101): Reviewer not found

#### set-vote-weight
```clarity
(define-public (set-vote-weight (reviewer principal) (weight uint)))
```
**Access**: Contract owner only
**Description**: Sets custom vote weight for a reviewer
**Parameters**:
- `reviewer`: Principal address of the reviewer
- `weight`: Vote weight value (must be > 0)
**Returns**: `(ok true)` on success
**Errors**:
- `err-owner-only` (u100): Caller is not the contract owner
- `err-invalid-params` (u107): Weight is zero or invalid
- `err-not-found` (u101): Reviewer not found

#### create-proposal
```clarity
(define-public (create-proposal
    (title (string-ascii 256))
    (description (string-utf8 1024))
    (proposal-type uint)
    (voting-duration uint)
    (min-reviewers uint)))
```
**Access**: Active reviewers only
**Description**: Creates a new proposal for voting
**Parameters**:
- `title`: Proposal title (max 256 ASCII characters)
- `description`: Detailed description (max 1024 UTF-8 characters)
- `proposal-type`: Type of proposal (u1 = publication, u2 = presentation)
- `voting-duration`: Duration in blocks for voting period
- `min-reviewers`: Minimum number of reviewers required
**Returns**: `(ok proposal-id)` with the new proposal ID
**Errors**:
- `err-unauthorized` (u103): Caller is not an active reviewer
- `err-invalid-params` (u107): Invalid proposal type, duration, or min-reviewers

#### cast-vote
```clarity
(define-public (cast-vote (proposal-id uint) (vote-choice uint)))
```
**Access**: Active reviewers only
**Description**: Casts a vote on an active proposal
**Parameters**:
- `proposal-id`: ID of the proposal to vote on
- `vote-choice`: Vote option (u1 = accept, u2 = reject, u3 = abstain)
**Returns**: `(ok true)` on success
**Errors**:
- `err-not-found` (u101): Proposal not found
- `err-unauthorized` (u103): Caller is not an active reviewer
- `err-voting-closed` (u105): Voting period has ended
- `err-already-voted` (u104): Caller has already voted
- `err-invalid-params` (u107): Invalid vote choice

#### delegate-vote
```clarity
(define-public (delegate-vote (proposal-id uint) (delegate principal)))
```
**Access**: Active reviewers only
**Description**: Delegates voting power to another reviewer for a specific proposal
**Parameters**:
- `proposal-id`: ID of the proposal
- `delegate`: Principal address to delegate voting power to
**Returns**: `(ok true)` on success
**Errors**:
- `err-not-found` (u101): Proposal not found
- `err-unauthorized` (u103): Caller or delegate is not an active reviewer
- `err-cannot-delegate-to-self` (u109): Cannot delegate to yourself
- `err-voting-closed` (u105): Voting period has ended
- `err-already-voted` (u104): Caller has already voted

#### cast-delegated-vote
```clarity
(define-public (cast-delegated-vote
    (proposal-id uint)
    (vote-choice uint)
    (delegator principal)))
```
**Access**: Designated delegates only
**Description**: Casts a vote on behalf of a delegator
**Parameters**:
- `proposal-id`: ID of the proposal
- `vote-choice`: Vote option (u1 = accept, u2 = reject, u3 = abstain)
- `delegator`: Principal who delegated voting power
**Returns**: `(ok true)` on success
**Errors**:
- `err-not-found` (u101): Proposal or delegation not found
- `err-unauthorized` (u103): Caller is not the designated delegate
- `err-voting-closed` (u105): Voting period has ended
- `err-already-voted` (u104): Delegator has already voted
- `err-invalid-params` (u107): Invalid vote choice

#### finalize-proposal
```clarity
(define-public (finalize-proposal (proposal-id uint)))
```
**Access**: Anyone (after voting ends)
**Description**: Finalizes a proposal after voting period ends and calculates result
**Parameters**:
- `proposal-id`: ID of the proposal to finalize
**Returns**: `(ok true)` on success
**Errors**:
- `err-not-found` (u101): Proposal not found
- `err-voting-active` (u106): Voting period has not ended
- `err-already-exists` (u102): Proposal already finalized
- `err-insufficient-votes` (u108): Minimum reviewer requirement not met

#### cancel-proposal
```clarity
(define-public (cancel-proposal (proposal-id uint)))
```
**Access**: Contract owner or proposal creator
**Description**: Cancels an active proposal
**Parameters**:
- `proposal-id`: ID of the proposal to cancel
**Returns**: `(ok true)` on success
**Errors**:
- `err-not-found` (u101): Proposal not found
- `err-unauthorized` (u103): Caller is neither owner nor proposer
- `err-already-exists` (u102): Proposal already finalized

### Read-Only Functions

#### get-proposal
```clarity
(define-read-only (get-proposal (proposal-id uint)))
```
**Description**: Retrieves complete proposal information
**Returns**: Optional proposal data or none

#### get-reviewer
```clarity
(define-read-only (get-reviewer (reviewer principal)))
```
**Description**: Retrieves reviewer information and statistics
**Returns**: Optional reviewer data or none

#### get-vote
```clarity
(define-read-only (get-vote (proposal-id uint) (voter principal)))
```
**Description**: Retrieves vote details for a specific voter on a proposal
**Returns**: Optional vote data or none

#### get-delegation
```clarity
(define-read-only (get-delegation (delegator principal) (proposal-id uint)))
```
**Description**: Retrieves delegation information
**Returns**: Optional delegation data or none

#### get-vote-weight
```clarity
(define-read-only (get-vote-weight (reviewer principal)))
```
**Description**: Retrieves vote weight for a reviewer (defaults to 1)
**Returns**: Vote weight data

#### is-active-reviewer
```clarity
(define-read-only (is-active-reviewer (reviewer principal)))
```
**Description**: Checks if a principal is an active reviewer
**Returns**: Boolean value

#### is-voting-active
```clarity
(define-read-only (is-voting-active (proposal-id uint)))
```
**Description**: Checks if voting is still active for a proposal
**Returns**: Boolean value

#### get-proposal-nonce
```clarity
(define-read-only (get-proposal-nonce))
```
**Description**: Returns the current proposal counter
**Returns**: Current nonce value

### Error Codes

- `u100` - `err-owner-only`: Action restricted to contract owner
- `u101` - `err-not-found`: Resource not found
- `u102` - `err-already-exists`: Resource already exists or operation already completed
- `u103` - `err-unauthorized`: Caller lacks required permissions
- `u104` - `err-already-voted`: Voter has already cast a vote
- `u105` - `err-voting-closed`: Voting period has ended
- `u106` - `err-voting-active`: Voting period is still active
- `u107` - `err-invalid-params`: Invalid function parameters
- `u108` - `err-insufficient-votes`: Minimum vote threshold not met
- `u109` - `err-cannot-delegate-to-self`: Cannot delegate to own address

### Constants

**Proposal Types**:
- `proposal-type-publication` (u1): Research publication proposal
- `proposal-type-presentation` (u2): Conference presentation proposal

**Vote Options**:
- `vote-accept` (u1): Accept the proposal
- `vote-reject` (u2): Reject the proposal
- `vote-abstain` (u3): Abstain from voting

## Deployment Guide

### Local Development

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy contract:
```clarity
(contract-call? .ResearchDAO add-reviewer tx-sender)
```

### Testnet Deployment

1. Configure deployment settings in `Clarinet.toml`

2. Generate deployment plan:
```bash
clarinet deployment generate --testnet
```

3. Deploy to testnet:
```bash
clarinet deployment apply -p <deployment-plan>
```

### Mainnet Deployment

1. Audit the contract thoroughly

2. Generate mainnet deployment plan:
```bash
clarinet deployment generate --mainnet
```

3. Review the deployment plan carefully

4. Deploy to mainnet:
```bash
clarinet deployment apply -p <deployment-plan> --mainnet
```

## Testing

Run the test suite:

```bash
npm test
```

Run tests with coverage and cost analysis:

```bash
npm run test:report
```

Run tests in watch mode:

```bash
npm run test:watch
```

## Security Notes

### Access Control
- **Owner Privileges**: Only the contract owner can add/remove reviewers and set vote weights. The owner is immutably set to the deployer address (`tx-sender` at deployment).
- **Reviewer Authorization**: Only active reviewers can create proposals and vote. Verify reviewer status before granting access.

### Voting Integrity
- **Single Vote Enforcement**: Each reviewer can only vote once per proposal. Attempting to vote again will fail with `err-already-voted`.
- **Delegation Restrictions**: Reviewers cannot delegate to themselves and can only delegate before casting their own vote.
- **Time-Based Voting**: Votes are only accepted during the active voting period. After `voting-end-block`, new votes are rejected.

### Proposal Finalization
- **Minimum Quorum**: Proposals require a minimum number of reviewer votes (set per proposal) to be finalized.
- **Result Calculation**: A proposal is accepted if `accept-votes > reject-votes`. Abstentions do not affect the outcome.
- **Immutability**: Once finalized, proposal results cannot be changed.

### Best Practices
1. **Reviewer Management**: Regularly audit the reviewer list and remove inactive or compromised accounts.
2. **Vote Weight Assignment**: Document the rationale for custom vote weights to maintain transparency.
3. **Proposal Parameters**: Set realistic voting durations and minimum reviewer requirements based on community size.
4. **Delegation Transparency**: Encourage reviewers to publicly communicate delegation decisions.
5. **Regular Audits**: Monitor on-chain activity for unusual patterns or potential gaming of the system.

### Known Limitations
- No mechanism to revoke delegations once set for a proposal
- No vote weight limits (owner can set arbitrarily high weights)
- Proposal cancellation does not refund any associated costs
- No edit functionality for proposals after creation

### Audit Recommendations
Before mainnet deployment, consider a professional security audit focusing on:
- Access control mechanisms
- Vote counting logic
- Delegation workflow
- Integer overflow/underflow scenarios
- Edge cases in proposal finalization

## License

ISC

## Contributing

Contributions are welcome. Please submit pull requests or open issues for bugs and feature requests.

## Support

For questions or support, please open an issue in the repository.
