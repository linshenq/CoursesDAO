# CoursesDAO

A decentralized autonomous organization (DAO) for educational governance, enabling democratic voting on course content selection, curriculum updates, and academic standards through student-faculty collaboration on the Stacks blockchain.

## Overview

CoursesDAO provides a transparent, blockchain-based platform for educational institutions to involve students and faculty in curriculum decision-making. The smart contract implements a weighted voting system where both students and faculty must reach approval thresholds for proposals to pass, ensuring balanced representation in academic governance.

## Features

### Member Management
- Role-based access control with three distinct roles: Student, Faculty, and Admin
- Weighted voting power system (Faculty members have 2x voting power)
- Active/inactive member status management
- Automated member tracking and counting by role

### Proposal System
- Create proposals for new courses, curriculum updates, or standard changes
- Configurable voting duration (1-30 days)
- Multi-category proposal types for different academic initiatives
- Detailed proposal metadata including title, description, and course type

### Democratic Voting
- Dual-threshold voting requiring both student and faculty approval
- Student approval threshold: 50%
- Faculty approval threshold: 60%
- One vote per member per proposal
- Vote tracking and member participation history
- Admin votes count toward both student and faculty pools

### Governance Features
- Transparent vote counting separated by role
- Automatic proposal finalization after voting period
- Real-time proposal status tracking (Active, Passed, Rejected, Expired)
- Comprehensive voting results and analytics

## Technical Specifications

### Blockchain Details
- **Blockchain**: Stacks
- **Language**: Clarity (Version 3)
- **Epoch**: Latest
- **Contract Version**: 1.0.0

### Smart Contract Architecture

#### Constants
- **Error Codes**: 100-108 for various error conditions
- **Status Codes**: Active (1), Passed (2), Rejected (3), Expired (4)
- **Roles**: Student (1), Faculty (2), Admin (3)
- **Thresholds**: Student 50%, Faculty 60% (represented as basis points)

#### Data Structures

**Members Map**
```clarity
{
  role: uint,
  voting-power: uint,
  joined-at: uint,
  active: bool
}
```

**Proposals Map**
```clarity
{
  proposer: principal,
  title: (string-ascii 100),
  description: (string-utf8 500),
  course-type: (string-ascii 50),
  status: uint,
  student-yes: uint,
  student-no: uint,
  faculty-yes: uint,
  faculty-no: uint,
  created-at: uint,
  voting-ends-at: uint,
  executed: bool
}
```

**Votes Map**
```clarity
{
  vote: bool,
  voted-at: uint
}
```

## Installation

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity smart contract development tool
- [Node.js](https://nodejs.org/) (v14 or higher)
- [Stacks Wallet](https://www.hiro.so/wallet) for deployment and interaction

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd CoursesDAO
```

2. Navigate to the contract directory:
```bash
cd CoursesDAO_contract
```

3. Install dependencies:
```bash
npm install
```

4. Run Clarinet tests:
```bash
clarinet test
```

5. Start local development environment:
```bash
clarinet console
```

## Usage Examples

### Initialize the Contract

```clarity
(contract-call? .CoursesDAO initialize)
```

### Register Members

Register a student:
```clarity
(contract-call? .CoursesDAO register-member 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM u1)
```

Register a faculty member:
```clarity
(contract-call? .CoursesDAO register-member 'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG u2)
```

### Create a Proposal

```clarity
(contract-call? .CoursesDAO create-proposal
  "Introduction to Blockchain"
  u"A comprehensive course covering blockchain fundamentals, smart contracts, and decentralized applications"
  "new-course"
  u1440) ;; ~10 day voting period
```

### Vote on a Proposal

Vote YES on proposal ID 0:
```clarity
(contract-call? .CoursesDAO vote-on-proposal u0 true)
```

Vote NO on proposal ID 0:
```clarity
(contract-call? .CoursesDAO vote-on-proposal u0 false)
```

### Check Proposal Status

```clarity
(contract-call? .CoursesDAO get-proposal u0)
```

### Get Proposal Results

```clarity
(contract-call? .CoursesDAO get-proposal-results u0)
```

### Finalize a Proposal

After the voting period ends:
```clarity
(contract-call? .CoursesDAO finalize-proposal u0)
```

### Query Member Information

```clarity
(contract-call? .CoursesDAO get-member 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

### Get Member Statistics

```clarity
(contract-call? .CoursesDAO get-member-counts)
(contract-call? .CoursesDAO get-member-vote-count 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

## Contract Functions Documentation

### Public Functions

#### `initialize()`
Initializes the contract and registers the contract owner as an admin.
- **Access**: Owner only
- **Returns**: `(response bool uint)`

#### `register-member(member: principal, member-role: uint)`
Registers a new member with specified role.
- **Access**: Owner only
- **Parameters**:
  - `member`: Principal address of the new member
  - `member-role`: Role identifier (1=Student, 2=Faculty, 3=Admin)
- **Returns**: `(response bool uint)`

#### `update-member-status(member: principal, active: bool)`
Updates a member's active status.
- **Access**: Owner only
- **Parameters**:
  - `member`: Principal address of the member
  - `active`: Boolean status (true=active, false=inactive)
- **Returns**: `(response bool uint)`

#### `create-proposal(title, description, course-type, voting-duration)`
Creates a new proposal for voting.
- **Access**: Active members only
- **Parameters**:
  - `title`: Proposal title (max 100 ASCII characters)
  - `description`: Detailed description (max 500 UTF-8 characters)
  - `course-type`: Category ("new-course", "curriculum-update", "standard-change")
  - `voting-duration`: Duration in blocks (144-4320, approximately 1-30 days)
- **Returns**: `(response uint uint)` - Returns new proposal ID on success

#### `vote-on-proposal(proposal-id: uint, vote-yes: bool)`
Casts a vote on an active proposal.
- **Access**: Active members only
- **Parameters**:
  - `proposal-id`: ID of the proposal
  - `vote-yes`: true for yes, false for no
- **Returns**: `(response bool uint)`
- **Restrictions**: One vote per member per proposal, only during voting period

#### `finalize-proposal(proposal-id: uint)`
Finalizes a proposal after the voting period ends.
- **Access**: Anyone (after voting period ends)
- **Parameters**:
  - `proposal-id`: ID of the proposal to finalize
- **Returns**: `(response {passed: bool, status: uint} uint)`

### Read-Only Functions

#### `get-member(member: principal)`
Retrieves member information.
- **Returns**: `(optional {role, voting-power, joined-at, active})`

#### `get-proposal(proposal-id: uint)`
Retrieves proposal details.
- **Returns**: `(optional {proposer, title, description, ...})`

#### `get-vote(proposal-id: uint, voter: principal)`
Retrieves a specific vote record.
- **Returns**: `(optional {vote, voted-at})`

#### `get-member-vote-count(member: principal)`
Returns the total number of votes cast by a member.
- **Returns**: `uint`

#### `get-proposal-nonce()`
Returns the current proposal ID counter.
- **Returns**: `uint`

#### `get-member-counts()`
Returns total counts of students and faculty.
- **Returns**: `{students: uint, faculty: uint}`

#### `has-proposal-passed(proposal-id: uint)`
Checks if a proposal has met approval thresholds.
- **Returns**: `bool`

#### `get-proposal-results(proposal-id: uint)`
Retrieves comprehensive voting results for a proposal.
- **Returns**: `(response {student-yes, student-no, faculty-yes, faculty-no, student-approval, faculty-approval, passed, status} uint)`

## Deployment Guide

### Local Deployment (Devnet)

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy the contract:
```clarity
(contract-call? .CoursesDAO initialize)
```

### Testnet Deployment

1. Configure testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deploy --testnet
```

3. Initialize the contract:
```bash
clarinet run initialize --testnet
```

### Mainnet Deployment

1. Review and update `settings/Mainnet.toml`

2. Ensure thorough testing on testnet

3. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

4. Verify contract deployment on [Stacks Explorer](https://explorer.stacks.co/)

5. Initialize the contract through your Stacks wallet

## Security Considerations

### Access Control
- **Owner Privileges**: Only the contract owner can register members and update member status
- **Member Verification**: All voting functions verify active member status
- **Role Validation**: Member roles are validated during registration

### Voting Integrity
- **One Vote Per Member**: The contract prevents double voting through the votes map
- **Time-Based Enforcement**: Proposals can only be voted on during their active period
- **Immutable Votes**: Once cast, votes cannot be changed or removed
- **Transparent Counting**: All vote tallies are publicly verifiable on-chain

### Proposal Security
- **Duration Limits**: Voting periods are constrained between 1-30 days to prevent abuse
- **Status Checks**: Proposals can only be finalized once and must be in active status
- **Threshold Requirements**: Both student and faculty thresholds must be met for passage

### Best Practices
- Regularly audit member lists and remove inactive participants
- Use appropriate voting durations based on proposal importance
- Monitor proposal creation to prevent spam
- Verify proposal finalization after voting periods end
- Keep faculty/student ratios balanced for fair representation

### Known Limitations
- The contract owner has significant privileges (member management)
- No mechanism for removing or editing proposals once created
- Vote changes are not permitted after casting
- No automatic proposal expiration cleanup

### Recommendations
- Implement multi-signature controls for owner functions in production
- Consider adding proposal cancellation functionality for proposers
- Monitor gas costs for large-scale voting operations
- Establish off-chain governance processes for dispute resolution
- Regular security audits before mainnet deployment

## Project Structure

```
CoursesDAO/
├── README.md
└── CoursesDAO_contract/
    ├── Clarinet.toml
    ├── package.json
    ├── tsconfig.json
    ├── contracts/
    │   └── CoursesDAO.clar
    ├── settings/
    │   ├── Devnet.toml
    │   ├── Testnet.toml
    │   └── Mainnet.toml
    └── .vscode/
        ├── settings.json
        └── tasks.json
```

## Contributing

Contributions are welcome. Please ensure:
- All code follows Clarity best practices
- Tests are included for new functionality
- Documentation is updated accordingly
- Security implications are considered

## License

This project's license should be specified by the project maintainers.

## Support

For issues, questions, or contributions, please open an issue in the project repository.

## Acknowledgments

Built on the Stacks blockchain using Clarity smart contract language, enabling secure and transparent educational governance.