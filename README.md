
A blockchain-based platform that enables transparent public opinion collection and policy voting through on-chain recorded feedback mechanisms.

## Overview

This system provides a decentralized infrastructure for gathering and recording citizen feedback on legislative proposals. Every opinion, vote, and policy interaction is permanently stored on-chain, ensuring transparency, immutability, and public accountability.

## Core Features

### Legislative Proposal Management
- Create and manage legislative proposals with detailed metadata
- Track proposal status (active, voting, closed, executed)
- Set voting periods and participation thresholds
- Record proposal outcomes and execution timestamps

### Citizen Participation
- Register citizens with verified participation rights
- Cast votes (support, oppose, abstain) on active proposals
- Submit detailed feedback comments with voting power weight
- Earn participation tokens for engaging with the system

### Token-Based Incentives
- Reward active participants with governance tokens
- Token distribution based on participation frequency
- Balance-based voting weight for future proposals
- Track cumulative participation statistics

### Transparent Vote Recording
- Immutable vote history for each proposal
- Public visibility of all voting outcomes
- Detailed vote tallies and participation rates
- Time-stamped feedback submissions

### Administrative Controls
- Designated contract owner with management privileges
- Proposal creation and closure mechanisms
- Emergency proposal cancellation capabilities
- System-wide participation statistics

## Technical Architecture

Built with Clarity smart contract language, the system uses:
- Map-based storage for proposals, votes, and citizen records
- STX token integration for participation rewards
- Event-driven feedback recording
- Role-based access control patterns

## Data Structures

### Proposals
Each proposal contains:
- Unique identifier
- Title and description
- Creator address
- Voting period timestamps
- Vote tallies (support/oppose/abstain)
- Status and execution data

### Citizens
Citizen records track:
- Participation token balance
- Vote history count
- Registration timestamp
- Active status

### Votes
Vote records store:
- Voter address
- Proposal identifier
- Vote choice
- Optional feedback text
- Submission timestamp

## Use Cases

1. **Municipal Policy Decisions**: Local governments gather resident input on zoning changes, budget allocations, and community programs
2. **National Legislation**: Citizens provide transparent feedback on proposed laws before parliamentary votes
3. **Organizational Governance**: DAOs and cooperatives manage member voting on operational decisions
4. **Public Referendums**: Transparent recording of referendum results with verifiable participation

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Stacks wallet for testing
- Basic understanding of Clarity language

### Installation
```bash
clarinet check
clarinet test
```

### Deployment
Deploy to devnet for testing:
```bash
clarinet integrate
```

## Security Considerations

- Only registered citizens can participate
- One vote per citizen per proposal
- Votes cannot be changed once cast
- Proposals cannot be modified after creation
- Administrative functions restricted to contract owner

## Future Enhancements

- Delegation mechanisms for representative voting
- Quadratic voting weight calculations
- Multi-signature proposal creation
- Time-weighted token accumulation
- Proposal amendment workflows
