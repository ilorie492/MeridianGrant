# Meridian Grant Distribution Platform

A decentralized grant funding platform built on the Stacks blockchain, enabling transparent and community-driven allocation of funding resources through smart contract governance.

## Overview

Meridian is a comprehensive grant distribution platform that streamlines the process of funding allocation, application management, and community-driven decision making. The platform leverages blockchain technology to ensure transparency, immutability, and democratic participation in funding decisions.

## Key Features

### Funding Treasury Management
- Create and manage multiple funding treasuries
- Support for any SIP-010 compliant fungible token
- Configurable funding thresholds and limits
- Real-time treasury allocation tracking

### Application System
- Structured funding applications with detailed deliverables
- Milestone-based funding distribution
- Application status tracking (pending, approved, rejected, completed)
- Applicant-driven deliverable completion

### Community Governance
- Democratic voting system for funding decisions
- Configurable consensus thresholds
- Transparent vote tallying and results
- Protection against double voting

### Security & Access Control
- Role-based access control
- Administrator-only treasury management
- Applicant-only deliverable completion
- Comprehensive input validation

## Architecture

The platform consists of several interconnected components:

- **Funding Treasuries**: Central repositories for funding allocation
- **Funding Applications**: Structured requests for funding with deliverables
- **Community Voting**: Democratic decision-making mechanism
- **Deliverable Tracking**: Milestone-based progress monitoring

## Smart Contract Functions

### Treasury Management
- `create-funding-treasury`: Initialize new funding treasury
- `finalize-funding-application`: Approve or reject applications based on community votes

### Application Lifecycle
- `submit-funding-application`: Submit new funding requests
- `cast-community-vote`: Participate in community voting
- `complete-deliverable`: Mark deliverables as completed

### Read-Only Functions
- `get-community-vote-counts`: Retrieve voting statistics for applications

## Configuration Parameters

- **Minimum Funding Threshold**: 1,000,000 units (configurable)
- **Maximum Funding Threshold**: 1,000,000,000 units (configurable)
- **Minimum Community Votes**: 3 votes required
- **Approval Consensus Rate**: 50% support needed for approval

## Getting Started

### Prerequisites
- Stacks blockchain environment
- SIP-010 compliant fungible token contract
- Clarity smart contract deployment tools

### Deployment
1. Deploy the Meridian smart contract to Stacks blockchain
2. Initialize funding treasuries with appropriate token contracts
3. Configure governance parameters as needed
4. Begin accepting community applications

### Usage Example

```clarity
;; Create a funding treasury
(contract-call? .meridian create-funding-treasury u100000000 .my-token)

;; Submit a funding application
(contract-call? .meridian submit-funding-application 
    u1 ;; treasury-id
    u5000000 ;; requested-funding
    (list {description: "Phase 1 Development", funding-amount: u5000000, completion-status: false})
)

;; Vote on an application
(contract-call? .meridian cast-community-vote u1 true) ;; support the application
```

## Error Codes

| Code | Description |
|------|-------------|
| u100 | Administrator access required |
| u101 | Resource not found |
| u102 | Access denied |
| u103 | Invalid operation state |
| u104 | Insufficient treasury funds |
| u105 | Invalid funding amount |
| u106 | Invalid token contract |
| u107 | Invalid deliverable |
| u108 | Insufficient community votes |
| u109 | No community participation |

## Contributing

We welcome contributions to the Meridian platform. Please ensure all contributions include:
- Comprehensive testing
- Clear documentation
- Security considerations
- Gas optimization

## Security

This smart contract handles financial transactions and should be thoroughly audited before mainnet deployment. Please report any security vulnerabilities through responsible disclosure channels.
