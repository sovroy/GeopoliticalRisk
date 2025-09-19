# GeopoliticalRisk

A synthetic assets smart contract for tracking political instability and sovereign risk across nations on the Stacks blockchain.

## Overview

GeopoliticalRisk is a decentralized platform that enables users to create synthetic positions based on geopolitical risk scores of different countries. The contract allows authorized oracles to update country risk assessments and users to create financial instruments that reflect changes in political stability and sovereign risk.

## Features

- **Risk Score Management**: Authorized oracles can update country-specific risk scores (0-1000 scale)
- **Synthetic Asset Creation**: Users can create positions that gain/lose value based on risk score changes
- **Collateral System**: STX-based collateral backing for all synthetic positions
- **Oracle Authorization**: Owner-controlled oracle system for trusted data feeds
- **Position Management**: Full lifecycle management of synthetic positions (create, monitor, close)
- **Fungible Token Integration**: Built-in synthetic token minting and burning

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Token Standard**: Fungible Token (SIP-010)
- **Clarity Version**: 2
- **Epoch**: 2.5

### Risk Scoring System
- Scale: 0-1000 (where 1000 represents highest risk)
- Updates: Block-height timestamped
- Coverage: Global country tracking with 3-letter country codes

### Collateral Requirements
- Base Currency: STX (microSTX denomination)
- Minimum Position: 1 microSTX
- Oracle Fee: 1 STX (1,000,000 microSTX)

## Installation

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js 16+ (for testing environment)
- Stacks wallet for deployment

### Setup
```bash
# Clone the repository
git clone <repository-url>
cd GeopoliticalRisk

# Navigate to contract directory
cd GeopoliticalRisk_contract

# Install dependencies
npm install

# Check contract syntax
clarinet check

# Run tests
clarinet test
```

## Usage Examples

### 1. Initialize Contract (Owner Only)
```clarity
(contract-call? .GeopoliticalRisk initialize)
```

### 2. Add Authorized Oracle (Owner Only)
```clarity
(contract-call? .GeopoliticalRisk add-oracle 'SP1234567890ABCDEF...)
```

### 3. Update Country Risk Score (Oracle Only)
```clarity
(contract-call? .GeopoliticalRisk update-country-risk "USA" u150 "United States")
```

### 4. Deposit Collateral
```clarity
(contract-call? .GeopoliticalRisk deposit-collateral u10000000) ;; 10 STX
```

### 5. Create Synthetic Position
```clarity
(contract-call? .GeopoliticalRisk create-synthetic-position "USA" u5000000) ;; 5 STX position
```

### 6. Check Position Value
```clarity
(contract-call? .GeopoliticalRisk calculate-position-value tx-sender "USA")
```

### 7. Close Position
```clarity
(contract-call? .GeopoliticalRisk close-synthetic-position "USA" u5000000)
```

## Contract Functions

### Public Functions

#### Administrative Functions
- `initialize()` - Initialize contract (owner only)
- `add-oracle(principal)` - Authorize oracle (owner only)
- `remove-oracle(principal)` - Remove oracle authorization (owner only)

#### Oracle Functions
- `update-country-risk(country-code, risk-score, country-name)` - Update country risk data

#### User Functions
- `deposit-collateral(amount)` - Deposit STX as collateral
- `withdraw-collateral(amount)` - Withdraw available collateral
- `create-synthetic-position(country-code, amount)` - Create new synthetic position
- `close-synthetic-position(country-code, amount)` - Close existing position

### Read-Only Functions
- `get-country-risk(country-code)` - Retrieve country risk data
- `get-user-collateral(user)` - Get user's collateral balance
- `get-synthetic-position(user, country-code)` - Get position details
- `is-oracle-authorized(oracle)` - Check oracle authorization status
- `get-total-countries()` - Get total tracked countries
- `get-oracle-fee()` - Get current oracle fee
- `calculate-position-value(user, country-code)` - Calculate current position value

### Private Functions
- `calculate-payout(amount, entry-risk, current-risk)` - Calculate position payout based on risk changes

## Data Structures

### Country Risk Data
```clarity
{
  risk-score: uint,        ;; 0-1000 scale
  last-updated: uint,      ;; Block height
  oracle: principal,       ;; Updating oracle
  name: (string-ascii 50)  ;; Country name
}
```

### Synthetic Positions
```clarity
{
  amount: uint,           ;; Position size in microSTX
  entry-risk-score: uint, ;; Risk score at position creation
  created-at: uint        ;; Block height of creation
}
```

### User Collateral
```clarity
{
  balance: uint  ;; Available collateral in microSTX
}
```

## Deployment Guide

### Local Development
```bash
# Start local blockchain
clarinet integrate

# Deploy contract
clarinet deploy --devnet
```

### Testnet Deployment
```bash
# Configure network in Clarinet.toml
clarinet deploy --testnet
```

### Mainnet Deployment
```bash
# Ensure thorough testing and audit completion
clarinet deploy --mainnet
```

## Security Considerations

### Access Control
- Contract owner has exclusive rights to oracle management
- Only authorized oracles can update risk scores
- Users can only manage their own positions and collateral

### Risk Management
- All positions require STX collateral backing
- Risk scores are capped at maximum value (1000)
- Position calculations prevent integer overflow/underflow

### Oracle Security
- Multi-oracle support for data redundancy
- Oracle authorization can be revoked by owner
- Time-stamped updates for audit trails

### Known Limitations
- Oracle centralization risk (owner-controlled authorization)
- No built-in slashing mechanism for malicious oracles
- Position liquidation must be manually triggered by users

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| 100 | ERR_UNAUTHORIZED | Caller not authorized for operation |
| 101 | ERR_INVALID_COUNTRY | Invalid country code provided |
| 102 | ERR_INVALID_RISK_SCORE | Risk score exceeds maximum (1000) |
| 103 | ERR_INSUFFICIENT_BALANCE | Insufficient collateral balance |
| 104 | ERR_ORACLE_NOT_AUTHORIZED | Oracle not authorized to update data |
| 105 | ERR_COUNTRY_NOT_FOUND | Country data not found |
| 106 | ERR_INVALID_AMOUNT | Invalid amount (must be > 0) |

## Contributing

1. Fork the repository
2. Create a feature branch
3. Write comprehensive tests
4. Ensure all tests pass: `clarinet test`
5. Submit a pull request

## License

[License information to be added]

## Disclaimer

This smart contract is for educational and experimental purposes. Users should conduct thorough due diligence and understand the risks before deploying or interacting with this contract on mainnet. Geopolitical risk assessment and synthetic assets involve significant financial risks.