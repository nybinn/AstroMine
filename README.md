# AstroMine

A decentralized smart contract platform for trading speculative derivatives based on future asteroid mining operations and space resource extraction on the Stacks blockchain.

## Overview

AstroMine enables users to create and trade derivative contracts for asteroid mining resources that have not yet been extracted. The platform supports futures contracts on various space resources including platinum, gold, rare earth elements, water ice, and iron. Users can take long or short positions on these derivatives, with settlements based on oracle-provided resource prices.

## Features

- **Derivative Contract Creation**: Create custom futures contracts for asteroid mining resources with configurable strike prices, quantities, and expiry dates
- **Long/Short Positions**: Take bullish or bearish positions on future space resource prices
- **Multiple Resource Types**: Support for five different asteroid resource categories
- **Oracle-Based Price Feeds**: Decentralized price oracle system for settlement accuracy
- **Automated Settlement**: Contracts automatically settle at expiry based on oracle prices
- **Collateralized Trading**: All positions require upfront collateral or payment
- **Balance Management**: Integrated deposit and withdrawal system for STX tokens
- **Administrative Controls**: Contract pause mechanism and platform fee configuration

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Version**: 1.0.0
- **Clarity Version**: 3
- **Default Platform Fee**: 2.5% (250 basis points)

### Supported Resource Types

1. Platinum (`resource-platinum` = 1)
2. Gold (`resource-gold` = 2)
3. Rare Earth Elements (`resource-rare-earth` = 3)
4. Water Ice (`resource-water-ice` = 4)
5. Iron (`resource-iron` = 5)

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity runtime packaged as a CLI
- Node.js (v14 or higher)
- npm or yarn

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd AstroMine
```

2. Navigate to the contract directory:
```bash
cd AstroMine_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify the contract syntax:
```bash
clarinet check
```

5. Run tests:
```bash
npm test
```

## Usage Examples

### Depositing Funds

Before trading, users must deposit STX into the contract:

```clarity
(contract-call? .AstroMine deposit u1000000) ;; Deposit 1 STX (1000000 micro-STX)
```

### Creating a Derivative Contract

Create a futures contract for platinum mining:

```clarity
(contract-call? .AstroMine create-derivative
  u1           ;; resource-type: platinum
  u100         ;; quantity: 100 units
  u5000000     ;; strike-price: 5 STX per unit
  u52560       ;; expiry-block: approximately 1 year (assuming 10-min blocks)
)
```

### Taking a Long Position

Bet that the resource price will increase:

```clarity
(contract-call? .AstroMine take-long-position
  u1    ;; derivative-id
  u10   ;; units to purchase
)
```

### Taking a Short Position

Bet that the resource price will decrease:

```clarity
(contract-call? .AstroMine take-short-position
  u1    ;; derivative-id
  u10   ;; units to sell
)
```

### Settling a Contract

After expiry, anyone can trigger settlement:

```clarity
(contract-call? .AstroMine settle-derivative u1)
```

### Claiming Settlement

Users claim their profits after settlement:

```clarity
(contract-call? .AstroMine claim-settlement u1)
```

### Withdrawing Funds

Withdraw STX from the contract:

```clarity
(contract-call? .AstroMine withdraw u1000000) ;; Withdraw 1 STX
```

## Contract Functions Documentation

### Public Functions

#### Administrative Functions

**`set-oracle (oracle principal) (authorized bool)`**
- Authorizes or revokes oracle privileges
- Only callable by contract owner
- Returns: `(response bool uint)`

**`set-contract-paused (paused bool)`**
- Pauses or unpauses contract operations
- Only callable by contract owner
- Returns: `(response bool uint)`

**`set-platform-fee (fee-percentage uint)`**
- Updates the platform fee percentage (in basis points)
- Only callable by contract owner
- Returns: `(response bool uint)`

#### Oracle Functions

**`update-resource-price (resource-type uint) (price uint)`**
- Updates the oracle price for a specific resource type
- Only callable by authorized oracles
- Records the block height of the update
- Returns: `(response bool uint)`

#### Trading Functions

**`create-derivative (resource-type uint) (quantity uint) (strike-price uint) (expiry-block uint)`**
- Creates a new derivative contract
- Parameters:
  - `resource-type`: Resource identifier (1-5)
  - `quantity`: Number of units in the contract
  - `strike-price`: Settlement price in micro-STX
  - `expiry-block`: Block height when contract expires
- Returns: `(response uint uint)` - derivative ID on success

**`deposit (amount uint)`**
- Deposits STX into user's contract balance
- Transfers STX from user to contract
- Returns: `(response bool uint)`

**`withdraw (amount uint)`**
- Withdraws STX from user's contract balance
- Returns: `(response bool uint)`

**`take-long-position (derivative-id uint) (units uint)`**
- Opens a long position on a derivative
- Requires sufficient balance to cover cost (units * strike price)
- Cannot be called on expired or settled derivatives
- Returns: `(response bool uint)`

**`take-short-position (derivative-id uint) (units uint)`**
- Opens a short position on a derivative
- Requires collateral equal to units * strike price
- Cannot be called on expired or settled derivatives
- Returns: `(response bool uint)`

**`settle-derivative (derivative-id uint)`**
- Settles a derivative using current oracle price
- Can only be called after expiry block
- Can be called by anyone
- Returns: `(response bool uint)`

**`claim-settlement (derivative-id uint)`**
- Claims settlement payout for a user's position
- Calculates profit/loss based on settlement price vs strike price
- Clears the position after claiming
- Returns: `(response uint uint)` - total payout amount

### Read-Only Functions

**`get-derivative (derivative-id uint)`**
- Returns derivative contract details
- Returns: `(optional {creator, resource-type, quantity, strike-price, expiry-block, settled, settlement-price})`

**`get-position (user principal) (derivative-id uint)`**
- Returns user's position in a specific derivative
- Returns: `(optional {long-position, short-position})`

**`get-user-balance (user principal)`**
- Returns user's STX balance in the contract
- Returns: `{balance: uint}`

**`get-resource-price (resource-type uint)`**
- Returns current oracle price for a resource
- Returns: `(optional {price, last-updated})`

**`get-contract-status`**
- Returns contract operational status
- Returns: `{paused, next-derivative-id, platform-fee}`

**`is-oracle (oracle principal)`**
- Checks if an address is an authorized oracle
- Returns: `{authorized: bool}`

**`calculate-payout (derivative-id uint) (user principal) (hypothetical-settlement-price uint)`**
- Calculates potential payout at a given settlement price
- Useful for estimating profits before settlement
- Returns: `(response uint uint)`

## Deployment Guide

### Local Development Network

1. Start the Clarinet console:
```bash
clarinet console
```

2. Deploy the contract in the console:
```clarity
(contract-call? .AstroMine get-contract-status)
```

### Testnet Deployment

1. Configure your deployment settings in `Clarinet.toml`

2. Deploy to testnet:
```bash
clarinet deployments apply -p testnet
```

3. Verify deployment:
```bash
clarinet deployments check -p testnet
```

### Mainnet Deployment

1. Update the deployment plan for mainnet

2. Deploy:
```bash
clarinet deployments apply -p mainnet
```

3. Initialize oracle addresses after deployment:
```clarity
(contract-call? .AstroMine set-oracle 'SP... true)
```

## Security Notes

### Smart Contract Security

- **Reentrancy Protection**: Contract uses checks-effects-interactions pattern
- **Access Control**: Owner-only functions for critical administrative operations
- **Oracle Authorization**: Only authorized oracles can update prices
- **Balance Validation**: All transfers validate sufficient balance before execution
- **Expiry Enforcement**: Positions cannot be opened on expired derivatives
- **Settlement Protection**: Derivatives can only be settled once

### Best Practices for Users

1. **Verify Derivatives**: Always check derivative details before taking positions
2. **Monitor Expiry**: Track expiry blocks to avoid taking positions on soon-to-expire contracts
3. **Oracle Trust**: Understand that oracle prices determine settlement outcomes
4. **Collateral Requirements**: Ensure sufficient balance before opening positions
5. **Price Volatility**: Space resource derivatives are highly speculative
6. **Settlement Timing**: Claim settlements promptly after contract expiry

### Known Limitations

- No partial position closing mechanism (must claim entire settlement)
- Platform fee is configured but not currently enforced in position functions
- No built-in dispute resolution for oracle price feeds
- Positions are cleared only upon settlement claim
- No automatic liquidation mechanism for under-collateralized positions

### Audit Status

This contract has not been professionally audited. Use at your own risk. Consider obtaining a third-party security audit before mainnet deployment with significant value.

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Action requires contract owner privileges |
| u101 | err-not-found | Requested resource not found |
| u102 | err-unauthorized | Caller lacks required authorization |
| u103 | err-invalid-amount | Amount must be greater than zero |
| u104 | err-insufficient-balance | Insufficient balance for operation |
| u105 | err-already-exists | Resource already exists or is settled |
| u106 | err-expired | Derivative contract has expired |
| u107 | err-not-expired | Operation requires expired contract |
| u108 | err-invalid-price | Price must be greater than zero |

## License

This project is provided as-is for educational and experimental purposes.

## Contributing

Contributions are welcome. Please submit pull requests with comprehensive tests and documentation.

## Disclaimer

This is experimental software for speculative derivatives on hypothetical future space mining operations. The resources referenced do not currently exist in tradable form. This platform is for entertainment and educational purposes. Trade at your own risk.
