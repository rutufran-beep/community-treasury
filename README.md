
A blockchain-based treasury management system that allows local citizens to collaboratively manage community funds through democratic voting. Citizens can propose development projects, vote using governance tokens, and automatically release funds when proposals reach approval thresholds.

## Overview

This smart contract creates a transparent and democratic way for communities to manage shared resources. Citizens earn governance tokens through participation and use them to influence how community funds are allocated to local development projects.

## Core Features

### Governance Token System
- Citizens receive governance tokens for participation
- Token-weighted voting ensures stakeholder influence
- Tokens remain locked during active voting periods
- Balance-based voting power calculation

### Project Proposal System
- Any citizen can submit development project proposals
- Proposals include funding amount, description, and beneficiary
- Automatic tracking of proposal status and voting periods
- Built-in proposal expiration mechanism

### Democratic Voting
- Citizens cast weighted votes (yes/no) using their token balance
- Real-time vote tallying and threshold checking
- Automatic fund disbursement when proposals pass
- Transparent vote tracking for all participants

### Treasury Management
- Citizens can deposit STX into the community treasury
- Automated fund distribution to approved projects
- Treasury balance tracking and transparency
- Secure withdrawal mechanisms for approved beneficiaries

## Contract Functions

### Administrative Functions
- `initialize-treasury`: Set up the contract with owner and initial parameters
- `mint-governance-tokens`: Distribute voting tokens to citizens
- `update-voting-threshold`: Adjust approval percentage requirements

### Proposal Functions
- `create-proposal`: Submit new project proposals for funding
- `cast-vote`: Vote on active proposals with token weight
- `execute-proposal`: Trigger fund release for approved proposals
- `cancel-proposal`: Remove proposals that haven't passed

### Treasury Functions
- `deposit-funds`: Add STX to the community treasury
- `get-treasury-balance`: Check current treasury funds
- `get-proposal-details`: View proposal information
- `get-vote-weight`: Check citizen voting power

## Data Structures

### Proposals
Each proposal contains:
- Unique identifier
- Proposer address
- Beneficiary address
- Requested funding amount
- Project description
- Vote counts (yes/no)
- Status (pending/active/approved/rejected/executed)
- Creation timestamp and voting deadline

### Citizens
Tracked information:
- Governance token balance
- Active vote commitments
- Participation history

## Security Features

- Owner-only administrative functions
- Balance checks before fund transfers
- Voting period enforcement
- Double-vote prevention
- Proposal status validation
- Treasury balance verification

## Usage Example

1. Initialize the treasury with a voting threshold
2. Citizens receive governance tokens
3. A citizen proposes a community garden project
4. Token holders vote on the proposal
5. If approved, funds automatically transfer to the beneficiary
6. The project is marked as executed

## Configuration

The contract includes configurable parameters:
- Voting threshold percentage (default: 60%)
- Voting period duration (default: 144 blocks ≈ 24 hours)
- Minimum proposal amount requirements
- Maximum simultaneous proposals per citizen

## Technical Requirements

- Built with Clarity smart contract language
- Compatible with Stacks blockchain
- Tested using Clarinet development environment
- No external contract dependencies
- No trait implementations required

## Development

```bash
# Check contract syntax
clarinet check

# Run contract tests
clarinet test

# Deploy to devnet
clarinet integrate
```

## License

MIT License - Community Treasury System
