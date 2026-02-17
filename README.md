# ShareGov

A decentralized corporate governance protocol built on the Stacks blockchain that enables token-weighted voting and multi-signature execution for shareholder resolutions.

## Overview

ShareGov provides a transparent and secure smart contract solution for managing corporate governance on-chain. The protocol enables shareholders to create proposals, vote proportionally to their token holdings, and execute approved resolutions through a multi-signature mechanism. This ensures democratic decision-making while maintaining security through required approvals from authorized signers.

## Features

- **Token-Based Shareholding**: Mint and transfer governance tokens representing share ownership
- **Weighted Voting**: Voting power proportional to token holdings
- **Proposal Management**: Create, vote on, and track proposals with detailed metadata
- **Configurable Governance Parameters**:
  - Adjustable voting periods
  - Customizable quorum requirements
  - Flexible approval thresholds
  - Configurable multi-signature requirements
- **Multi-Signature Execution**: Require multiple authorized signers before executing passed proposals
- **Proposal Lifecycle Management**: Track proposals through active, passed, rejected, and executed states
- **Transparent Voting Records**: On-chain recording of all votes and signatures
- **Access Control**: Owner-only administrative functions and authorized signer management

## Technical Specifications

### Blockchain Platform
- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity
- **Clarity Version**: 3
- **Epoch**: Latest

### Default Governance Parameters

| Parameter | Default Value | Description |
|-----------|---------------|-------------|
| Voting Period | 1440 blocks | Approximately 10 days (assuming ~10 min/block) |
| Quorum Percentage | 30% | Minimum participation rate of total token supply |
| Approval Threshold | 51% | Minimum approval rate of votes cast |
| Required Signatures | 3 | Number of multi-sig signatures needed for execution |

### Proposal States

- **Active (1)**: Proposal is open for voting
- **Passed (2)**: Proposal met quorum and approval requirements
- **Rejected (3)**: Proposal failed to meet requirements
- **Executed (4)**: Proposal has been executed

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Only contract owner can perform this action |
| u101 | err-not-found | Proposal not found |
| u102 | err-unauthorized | Caller not authorized |
| u103 | err-already-voted | Voter has already voted on this proposal |
| u104 | err-proposal-not-active | Proposal is not in active state |
| u105 | err-proposal-not-passed | Proposal has not passed |
| u106 | err-already-executed | Proposal has already been executed |
| u107 | err-insufficient-votes | Insufficient token balance |
| u108 | err-invalid-params | Invalid parameters provided |
| u109 | err-already-signed | Signer has already signed this proposal |
| u110 | err-insufficient-signatures | Not enough signatures for execution |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity runtime for development and testing
- [Node.js](https://nodejs.org/) (v16 or higher) - For running tests
- [npm](https://www.npmjs.com/) - Package manager

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd ShareGov
```

2. Navigate to the contract directory:
```bash
cd ShareGov_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify installation:
```bash
clarinet check
```

## Usage Examples

### Initializing Token Distribution

The contract owner must first mint tokens to shareholders:

```clarity
;; Mint 1000 tokens to a shareholder
(contract-call? .ShareGov mint-tokens 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7 u1000)
```

### Creating a Proposal

Any token holder can create a proposal:

```clarity
(contract-call? .ShareGov create-proposal
  "Approve Q4 Budget"
  u"Proposal to approve the Q4 2026 budget allocation of 500,000 STX for operational expenses"
  none  ;; optional execution-data
)
```

### Voting on a Proposal

Token holders vote with their full token balance:

```clarity
;; Vote in favor of proposal #0
(contract-call? .ShareGov vote u0 true)

;; Vote against proposal #0
(contract-call? .ShareGov vote u0 false)
```

### Finalizing a Proposal

After the voting period ends, anyone can finalize the proposal:

```clarity
(contract-call? .ShareGov finalize-proposal u0)
```

### Multi-Signature Execution

Authorized signers must sign before execution:

```clarity
;; Authorized signers sign the proposal
(contract-call? .ShareGov sign-proposal u0)

;; Once required signatures are collected, execute
(contract-call? .ShareGov execute-proposal u0)
```

### Transferring Tokens

Shareholders can transfer tokens to other principals:

```clarity
(contract-call? .ShareGov transfer-tokens 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7 u100)
```

## Contract Functions Documentation

### Public Functions

#### Administrative Functions (Owner Only)

**`mint-tokens`**
```clarity
(mint-tokens (recipient principal) (amount uint)) -> (response bool uint)
```
Mints new governance tokens to a recipient. Only callable by contract owner.

**`set-authorized-signer`**
```clarity
(set-authorized-signer (signer principal) (authorized bool)) -> (response bool uint)
```
Adds or removes an authorized signer for multi-sig execution.

**`set-voting-period`**
```clarity
(set-voting-period (blocks uint)) -> (response bool uint)
```
Updates the voting period duration in blocks.

**`set-quorum-percentage`**
```clarity
(set-quorum-percentage (percentage uint)) -> (response bool uint)
```
Sets the minimum quorum percentage (0-100).

**`set-approval-threshold`**
```clarity
(set-approval-threshold (threshold uint)) -> (response bool uint)
```
Sets the approval threshold percentage (0-100).

**`set-required-signatures`**
```clarity
(set-required-signatures (count uint)) -> (response bool uint)
```
Sets the number of required signatures for proposal execution.

#### Token Management

**`transfer-tokens`**
```clarity
(transfer-tokens (recipient principal) (amount uint)) -> (response bool uint)
```
Transfers tokens from the sender to a recipient.

#### Governance Functions

**`create-proposal`**
```clarity
(create-proposal (title (string-ascii 256)) (description (string-utf8 1024)) (execution-data (optional (buff 2048)))) -> (response uint uint)
```
Creates a new proposal. Returns the proposal ID. Requires sender to hold at least one token.

**`vote`**
```clarity
(vote (proposal-id uint) (vote-for bool)) -> (response bool uint)
```
Casts a vote on an active proposal. Vote weight equals token balance. Each address can vote once per proposal.

**`finalize-proposal`**
```clarity
(finalize-proposal (proposal-id uint)) -> (response uint uint)
```
Finalizes a proposal after the voting period ends. Determines if proposal passed or rejected based on quorum and approval threshold.

**`sign-proposal`**
```clarity
(sign-proposal (proposal-id uint)) -> (response bool uint)
```
Signs a passed proposal. Only callable by authorized signers.

**`execute-proposal`**
```clarity
(execute-proposal (proposal-id uint)) -> (response bool uint)
```
Executes a passed proposal that has collected sufficient signatures.

### Read-Only Functions

**`get-balance`**
```clarity
(get-balance (account principal)) -> (response uint uint)
```
Returns the token balance of an account.

**`get-total-supply`**
```clarity
(get-total-supply) -> (response uint uint)
```
Returns the total token supply.

**`get-proposal`**
```clarity
(get-proposal (proposal-id uint)) -> (response (optional proposal-data) uint)
```
Returns detailed information about a proposal.

**`get-vote`**
```clarity
(get-vote (proposal-id uint) (voter principal)) -> (response (optional vote-data) uint)
```
Returns vote information for a specific voter on a proposal.

**`get-proposal-count`**
```clarity
(get-proposal-count) -> (response uint uint)
```
Returns the total number of proposals created.

**`is-authorized-signer`**
```clarity
(is-authorized-signer (signer principal)) -> (response bool uint)
```
Checks if an address is an authorized signer.

**`get-signature-count`**
```clarity
(get-signature-count (proposal-id uint)) -> (response uint uint)
```
Returns the number of signatures collected for a proposal.

**`has-signed`**
```clarity
(has-signed (proposal-id uint) (signer principal)) -> (response bool uint)
```
Checks if a specific signer has signed a proposal.

**`get-governance-params`**
```clarity
(get-governance-params) -> (response params-data uint)
```
Returns current governance parameters (voting period, quorum, threshold, required signatures).

## Testing

The project includes a comprehensive test suite using Vitest and Clarinet SDK.

### Running Tests

```bash
# Run all tests
npm test

# Run tests with coverage and cost analysis
npm run test:report

# Watch mode for development
npm run test:watch
```

### Test Structure

Tests are located in `tests/ShareGov.test.ts` and cover:
- Token minting and transfers
- Proposal creation and lifecycle
- Voting mechanisms
- Multi-signature execution
- Access control and error handling

## Deployment Guide

### Local Development

1. Start the Clarinet console:
```bash
clarinet console
```

2. Deploy and interact with the contract in the REPL.

### Testnet Deployment

1. Configure your testnet deployment settings in `Clarinet.toml`

2. Deploy to testnet:
```bash
clarinet deployments apply -p deployments/default.testnet-plan.yaml
```

### Mainnet Deployment

1. Thoroughly test on testnet before mainnet deployment

2. Configure mainnet deployment plan

3. Deploy to mainnet:
```bash
clarinet deployments apply -p deployments/default.mainnet-plan.yaml
```

4. Initialize the contract:
   - Set authorized signers
   - Configure governance parameters
   - Mint initial token distribution
   - Verify all settings before announcing to shareholders

## Security Considerations

### Access Control

- **Owner Privileges**: The contract owner has significant control over governance parameters and token minting. Consider implementing a multi-sig owner or transitioning ownership to a DAO contract.
- **Authorized Signers**: Only add trusted parties as authorized signers. Review and audit the list regularly.

### Voting Security

- **Vote Weight**: Votes are weighted by token balance at the time of voting. Shareholders should be aware that transferring tokens after voting does not change their vote weight.
- **One Vote Per Address**: Each address can only vote once per proposal. Consider the implications of token concentration.

### Proposal Execution

- **Execution Data**: The optional execution-data field (up to 2048 bytes) can store arbitrary data. Implement additional validation if this field will trigger automated actions.
- **Finality**: Once a proposal is executed, it cannot be undone. Ensure thorough review before execution.

### Best Practices

1. **Test Thoroughly**: Use testnet for comprehensive testing before mainnet deployment
2. **Audit Code**: Consider professional security audits for production use
3. **Governance Parameters**: Set appropriate voting periods, quorum, and approval thresholds for your organization
4. **Key Management**: Secure private keys for the contract owner and authorized signers
5. **Emergency Procedures**: Establish procedures for handling security incidents
6. **Transparency**: Document all governance decisions and make voting records accessible to shareholders

### Known Limitations

- Token transfers during an active vote do not affect vote weight
- No delegation mechanism for voting rights
- Proposals cannot be canceled once created
- No time-lock mechanism for execution after signature collection

## Project Structure

```
ShareGov/
├── ShareGov_contract/
│   ├── contracts/
│   │   └── ShareGov.clar          # Main smart contract
│   ├── tests/
│   │   └── ShareGov.test.ts       # Test suite
│   ├── settings/                   # Clarinet settings
│   ├── Clarinet.toml              # Clarinet configuration
│   ├── package.json               # Node.js dependencies
│   ├── tsconfig.json              # TypeScript configuration
│   └── vitest.config.js           # Test configuration
└── README.md                       # This file
```

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass
5. Submit a pull request with a clear description

## License

This project is open source. Please review the license terms before use in production environments.

## Support

For issues, questions, or contributions, please open an issue on the project repository.

## Version

Current Version: 1.0.0

## Acknowledgments

Built with Clarity on the Stacks blockchain, leveraging Bitcoin's security for corporate governance.
