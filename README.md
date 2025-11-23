# FarmScore

A protocol that scores yield farming addresses based on strategy performance and sustainability, creating a synthetic yield derivative on the Stacks blockchain.

## Overview

FarmScore is a Clarity smart contract that evaluates yield farming addresses by tracking their strategy performance and sustainability practices. The protocol mints synthetic yield derivative tokens (farm-yield-token) based on calculated scores, creating a tokenized representation of farming performance.

## Features

- **Farm Registration System**: Register farming addresses with initial STX stake to participate in the scoring system
- **Strategy Management**: Add and track multiple farming strategies per farm with risk levels and sustainability flags
- **Dynamic Scoring Algorithm**: Score calculation incorporates performance metrics, sustainability bonuses, and time-based decay
- **Synthetic Yield Tokens**: Automatic minting of fungible tokens based on farm performance and yield generation
- **Historical Tracking**: Period-based history recording for performance analysis
- **Oracle Integration**: Authorized updaters system for decentralized score updates
- **Staking Mechanism**: STX staking requirement for farm participation with stake management
- **Protocol Governance**: Owner-controlled pause functionality and parameter adjustments

## Technical Specifications

| Specification | Value |
|--------------|-------|
| Blockchain | Stacks |
| Language | Clarity 3 |
| Token Standard | SIP-010 Fungible Token |
| Maximum Score | 1000 |
| Minimum Score | 0 |
| Score Decay Rate | 1% per period |
| Sustainability Bonus | 50 points |
| Performance Multiplier | 100 |
| Update Cooldown | 144 blocks (~24 hours) |
| Score Period | 1008 blocks (~1 week) |
| Default Min Stake | 1,000,000 microSTX (1 STX) |

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Operation restricted to contract owner |
| u101 | err-not-found | Farm or resource not found |
| u102 | err-already-registered | Farm already registered |
| u103 | err-invalid-score | Score value out of valid range |
| u104 | err-invalid-amount | Invalid amount specified |
| u105 | err-insufficient-balance | Insufficient token balance |
| u106 | err-cooldown-active | Update cooldown period active |
| u107 | err-not-authorized | Caller not authorized |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) v1.0.0 or higher
- [Stacks CLI](https://docs.stacks.co/docs/cli/) (for deployment)

### Setup

1. Clone the repository:
```bash
git clone https://github.com/your-org/FarmScore.git
cd FarmScore
```

2. Install dependencies:
```bash
cd FarmScore_contract
clarinet requirements
```

3. Run tests:
```bash
clarinet test
```

4. Check contract syntax:
```bash
clarinet check
```

## Usage Examples

### Register a Farm

Register a new farm with an initial stake of 10 STX:

```clarity
(contract-call? .FarmScore register-farm u10000000)
```

### Add a Strategy

Add a sustainable, low-risk strategy to your farm:

```clarity
(contract-call? .FarmScore add-strategy "STX-LP-Strategy" u25 true)
```

Parameters:
- `name`: Strategy identifier (max 64 ASCII characters)
- `risk-level`: Risk score from 0-100
- `is-sustainable`: Boolean flag for sustainability

### Update Farm Score (Authorized Updaters Only)

Update a farm's performance score and yield:

```clarity
(contract-call? .FarmScore update-farm-score
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7
    u85
    u5000000)
```

Parameters:
- `farm`: Principal address of the farm
- `new-performance`: Performance rating 0-100
- `yield-amount`: Yield generated in the period

### Transfer Yield Tokens

Transfer synthetic yield tokens to another address:

```clarity
(contract-call? .FarmScore transfer-yield-tokens u1000 'SP3FGQ8Z7JY9BWYZ5WM53E0M9NK7WHJF0691NZ159)
```

### Manage Stake

Add additional stake:
```clarity
(contract-call? .FarmScore add-stake u5000000)
```

Withdraw stake (deactivates farm):
```clarity
(contract-call? .FarmScore withdraw-stake)
```

### Query Functions

Get farm data:
```clarity
(contract-call? .FarmScore get-farm-data 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

Get farm score:
```clarity
(contract-call? .FarmScore get-farm-score 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

Get projected score with decay:
```clarity
(contract-call? .FarmScore get-projected-score 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

Get protocol statistics:
```clarity
(contract-call? .FarmScore get-protocol-stats)
```

## Contract Functions Documentation

### Public Functions

#### Farm Management

| Function | Parameters | Description |
|----------|------------|-------------|
| `register-farm` | `initial-stake: uint` | Register a new farm with STX stake. Initializes score at 500. |
| `add-strategy` | `name: string-ascii, risk-level: uint, is-sustainable: bool` | Add a strategy to caller's farm |
| `add-stake` | `amount: uint` | Add additional STX stake to farm |
| `withdraw-stake` | none | Withdraw all stake and deactivate farm |

#### Score Management

| Function | Parameters | Description |
|----------|------------|-------------|
| `update-farm-score` | `farm: principal, new-performance: uint, yield-amount: uint` | Update farm score and mint tokens (authorized only) |
| `update-sustainability-rating` | `farm: principal, new-rating: uint` | Update farm sustainability rating (authorized only) |

#### Token Operations

| Function | Parameters | Description |
|----------|------------|-------------|
| `transfer-yield-tokens` | `amount: uint, recipient: principal` | Transfer synthetic yield tokens |

#### Admin Functions

| Function | Parameters | Description |
|----------|------------|-------------|
| `add-authorized-updater` | `updater: principal` | Add authorized score updater (owner only) |
| `remove-authorized-updater` | `updater: principal` | Remove authorized updater (owner only) |
| `set-protocol-paused` | `paused: bool` | Pause/unpause protocol (owner only) |
| `set-min-stake` | `new-min: uint` | Set minimum stake requirement (owner only) |

### Read-Only Functions

| Function | Parameters | Returns |
|----------|------------|---------|
| `get-farm-data` | `farm: principal` | Complete farm data tuple |
| `get-farm-score` | `farm: principal` | Current farm score |
| `get-farm-strategy` | `farm: principal, strategy-id: uint` | Strategy details |
| `get-farm-history` | `farm: principal, period: uint` | Historical period data |
| `get-yield-token-balance` | `account: principal` | Token balance |
| `get-total-yield-tokens` | none | Total token supply |
| `get-protocol-stats` | none | Protocol statistics |
| `is-authorized-updater` | `updater: principal` | Authorization status |
| `get-projected-score` | `farm: principal` | Score with decay applied |
| `get-current-period` | none | Current scoring period |

## Deployment Guide

### Local Development

1. Start a local Clarinet console:
```bash
clarinet console
```

2. Deploy and interact with the contract in the REPL environment.

### Testnet Deployment

1. Configure your Stacks wallet in Clarinet.toml:
```toml
[accounts.deployer]
mnemonic = "your mnemonic phrase"
```

2. Deploy to testnet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Ensure thorough testing on testnet
2. Review all contract parameters
3. Generate mainnet deployment:
```bash
clarinet deployments generate --mainnet
clarinet deployments apply --mainnet
```

### Post-Deployment Setup

1. Add authorized updaters (oracles):
```clarity
(contract-call? .FarmScore add-authorized-updater 'SP_ORACLE_ADDRESS)
```

2. Set appropriate minimum stake if needed:
```clarity
(contract-call? .FarmScore set-min-stake u5000000)
```

## Security Notes

### Access Control

- **Owner Functions**: Contract owner (deployer) has exclusive access to admin functions including adding/removing updaters, pausing protocol, and setting parameters
- **Authorized Updaters**: Only designated principals can update farm scores and sustainability ratings
- **Farm Owners**: Can only manage their own farms (register, add strategies, stake management)

### Important Considerations

1. **Stake Requirements**: Farms must maintain stake to remain active. Withdrawing stake deactivates the farm.

2. **Update Cooldown**: Score updates are rate-limited to 144 blocks (~24 hours) to prevent manipulation.

3. **Score Decay**: Inactive farms experience score decay at 1% per scoring period, incentivizing regular updates.

4. **Token Minting**: Synthetic tokens are minted based on score and yield. Formula: `tokens = (yield * score) / 100`

5. **Protocol Pause**: Owner can pause the protocol in emergencies, blocking registrations, strategy additions, and score updates.

6. **Oracle Trust**: The scoring system relies on authorized updaters (oracles) for accurate performance data. Ensure oracle selection is decentralized and trustworthy.

### Audit Recommendations

- Conduct a professional security audit before mainnet deployment
- Implement multi-sig for owner functions
- Consider time-locked admin actions for transparency
- Monitor oracle behavior and implement slashing mechanisms if needed

## Data Structures

### Farm Data
```clarity
{
    score: uint,                    ;; Current farm score (0-1000)
    total-yield: uint,              ;; Cumulative yield generated
    strategies-count: uint,         ;; Number of strategies
    last-update-block: uint,        ;; Last score update block
    registered-block: uint,         ;; Registration block
    sustainability-rating: uint,    ;; Sustainability score (0-100)
    is-active: bool,                ;; Active status
    staked-amount: uint             ;; STX staked
}
```

### Strategy Data
```clarity
{
    name: (string-ascii 64),        ;; Strategy name
    performance: uint,              ;; Performance score
    risk-level: uint,               ;; Risk level (0-100)
    created-block: uint,            ;; Creation block
    is-sustainable: bool            ;; Sustainability flag
}
```

### History Data
```clarity
{
    period-score: uint,             ;; Score for the period
    period-yield: uint,             ;; Yield for the period
    tokens-minted: uint             ;; Tokens minted in period
}
```

## License

MIT License

## Contributing

Contributions are welcome. Please submit pull requests with clear descriptions of changes and ensure all tests pass.
