# FlyPoint

A Clarity smart contract that tokenizes loyalty rewards (airline miles) as a fungible currency derivative, enabling permissionless transfer and integration with synthetic redemption markets on the Stacks blockchain.

## Overview

FlyPoint transforms traditional loyalty rewards into a blockchain-based fungible token, allowing users to transfer, trade, and redeem their points across multiple platforms and partners. The contract implements the SIP-010 fungible token standard and provides a comprehensive framework for partner management and redemption markets.

## Features

- **SIP-010 Compliant**: Fully implements the Stacks fungible token standard
- **Partner Authorization System**: Allows authorized partners (airlines, hotels, etc.) to mint tokens
- **Redemption Markets**: Supports synthetic redemption markets for converting points to various rewards
- **User Metadata Tracking**: Tracks earning and spending history for each user
- **Admin Controls**: Comprehensive administrative functions for partner and market management
- **Transfer Controls**: Configurable transfer enablement and contract pause functionality
- **Burn Mechanism**: Users can burn tokens for redemption purposes

## Technical Specifications

### Token Details
- **Token Name**: FlyPoint
- **Token Symbol**: FLY
- **Decimals**: 6
- **Standard**: SIP-010 Fungible Token
- **Blockchain**: Stacks (Bitcoin Layer)
- **Language**: Clarity
- **Clarity Version**: 3

### Contract Architecture

#### Data Structures

**Authorized Partners**
- Partner principal address
- Name (max 50 ASCII characters)
- Active status
- Total minted tokens
- Conversion rate per 1 STX

**Redemption Markets**
- Unique market ID
- Provider principal
- Description (UTF-8, max 256 characters)
- Points rate per unit
- Active status
- Total redeemed amount

**User Metadata**
- Total earned tokens
- Total spent tokens
- Partner source

### Error Codes

| Code | Error | Description |
|------|-------|-------------|
| u100 | err-owner-only | Operation restricted to contract owner |
| u101 | err-not-authorized | Caller not authorized for this operation |
| u102 | err-insufficient-balance | Insufficient token balance |
| u103 | err-invalid-amount | Invalid amount provided (must be > 0) |
| u104 | err-partner-not-found | Partner does not exist |
| u105 | err-partner-suspended | Partner is not active |
| u106 | err-redemption-not-found | Redemption market not found |
| u107 | err-redemption-expired | Redemption market is inactive |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) v2.0 or higher
- [Node.js](https://nodejs.org/) v16 or higher (for testing)
- [Stacks Wallet](https://www.hiro.so/wallet) (for deployment)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd flyPoint
```

2. Navigate to the contract directory:
```bash
cd flyPoint_contract
```

3. Install dependencies:
```bash
npm install
```

4. Check contract syntax:
```bash
clarinet check
```

5. Run tests:
```bash
clarinet test
```

## Usage Examples

### For Users

#### Check Your Balance
```clarity
(contract-call? .flyPoint get-balance tx-sender)
```

#### Transfer Tokens
```clarity
(contract-call? .flyPoint transfer u1000000 tx-sender 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7 none)
```

#### Burn Tokens
```clarity
(contract-call? .flyPoint burn u500000)
```

#### Redeem in Market
```clarity
(contract-call? .flyPoint redeem-in-market u1 u1000000)
```

#### View User Metadata
```clarity
(contract-call? .flyPoint get-user-metadata tx-sender)
```

### For Partners

#### Mint Tokens (Authorized Partners Only)
```clarity
(contract-call? .flyPoint mint u5000000 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

#### Check Partner Information
```clarity
(contract-call? .flyPoint get-partner-info 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

### For Administrators

#### Add Authorized Partner
```clarity
(contract-call? .flyPoint add-partner
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7
    "United Airlines"
    u1000)
```

#### Update Partner Status
```clarity
(contract-call? .flyPoint update-partner-status
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7
    false)
```

#### Create Redemption Market
```clarity
(contract-call? .flyPoint create-redemption-market
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7
    u"Flight Booking Discount - 10% off"
    u100000)
```

#### Update Market Rate
```clarity
(contract-call? .flyPoint update-market-rate u1 u150000)
```

#### Pause Contract
```clarity
(contract-call? .flyPoint set-contract-paused true)
```

#### Disable Transfers
```clarity
(contract-call? .flyPoint set-transfer-enabled false)
```

## Contract Functions Documentation

### SIP-010 Standard Functions

#### `transfer`
Transfers tokens from sender to recipient.

**Parameters:**
- `amount` (uint): Amount of tokens to transfer
- `sender` (principal): Address sending tokens (must be tx-sender)
- `recipient` (principal): Address receiving tokens
- `memo` (optional buff 34): Optional memo for the transfer

**Returns:** `(response bool uint)`

#### `get-name`
Returns the token name.

**Returns:** `(response (string-ascii 9) uint)`

#### `get-symbol`
Returns the token symbol.

**Returns:** `(response (string-ascii 3) uint)`

#### `get-decimals`
Returns the number of decimals.

**Returns:** `(response uint uint)`

#### `get-balance`
Returns the token balance for an account.

**Parameters:**
- `account` (principal): Address to check balance

**Returns:** `(response uint uint)`

#### `get-total-supply`
Returns the total token supply.

**Returns:** `(response uint uint)`

#### `get-token-uri`
Returns the token metadata URI.

**Returns:** `(response (optional uint) uint)`

### Custom Functions

#### `mint`
Mints new tokens to a recipient (authorized partners only).

**Parameters:**
- `amount` (uint): Amount to mint
- `recipient` (principal): Address to receive tokens

**Returns:** `(response bool uint)`

**Authorization:** Authorized partners only

#### `burn`
Burns tokens from the caller's balance.

**Parameters:**
- `amount` (uint): Amount to burn

**Returns:** `(response bool uint)`

#### `redeem-in-market`
Redeems points in a specific market by burning tokens.

**Parameters:**
- `market-id` (uint): Market identifier
- `amount` (uint): Amount to redeem

**Returns:** `(response bool uint)`

#### `add-partner`
Adds a new authorized partner (admin only).

**Parameters:**
- `partner` (principal): Partner address
- `name` (string-ascii 50): Partner name
- `conversion-rate` (uint): Rate per 1 STX

**Returns:** `(response bool uint)`

**Authorization:** Contract owner only

#### `update-partner-status`
Updates partner active status (admin only).

**Parameters:**
- `partner` (principal): Partner address
- `active` (bool): New status

**Returns:** `(response bool uint)`

**Authorization:** Contract owner only

#### `create-redemption-market`
Creates a new redemption market (admin only).

**Parameters:**
- `provider` (principal): Market provider address
- `description` (string-utf8 256): Market description
- `rate` (uint): Points required per unit

**Returns:** `(response uint uint)` - Returns market ID

**Authorization:** Contract owner only

#### `update-market-status`
Updates market active status (admin only).

**Parameters:**
- `market-id` (uint): Market identifier
- `active` (bool): New status

**Returns:** `(response bool uint)`

**Authorization:** Contract owner only

#### `update-market-rate`
Updates market redemption rate (admin only).

**Parameters:**
- `market-id` (uint): Market identifier
- `new-rate` (uint): New rate

**Returns:** `(response bool uint)`

**Authorization:** Contract owner only

#### `set-contract-paused`
Toggles contract pause state (admin only).

**Parameters:**
- `paused` (bool): Pause state

**Returns:** `(response bool uint)`

**Authorization:** Contract owner only

#### `set-transfer-enabled`
Toggles transfer functionality (admin only).

**Parameters:**
- `enabled` (bool): Transfer enabled state

**Returns:** `(response bool uint)`

**Authorization:** Contract owner only

### Read-Only Functions

#### `get-partner-info`
Returns information about an authorized partner.

**Parameters:**
- `partner` (principal): Partner address

**Returns:** `(optional partner-data)`

#### `get-market-info`
Returns information about a redemption market.

**Parameters:**
- `market-id` (uint): Market identifier

**Returns:** `(optional market-data)`

#### `get-user-metadata`
Returns metadata for a user.

**Parameters:**
- `user` (principal): User address

**Returns:** `(optional user-metadata)`

#### `is-contract-paused`
Checks if contract is paused.

**Returns:** `(response bool uint)`

#### `is-transfer-enabled`
Checks if transfers are enabled.

**Returns:** `(response bool uint)`

#### `get-contract-owner`
Returns the contract owner address.

**Returns:** `(response principal uint)`

## Deployment Guide

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

3. Verify deployment:
```bash
clarinet console --testnet
```

### Mainnet Deployment

1. Configure your mainnet settings in `settings/Mainnet.toml`

2. Review the contract thoroughly:
```bash
clarinet check
clarinet test
```

3. Generate deployment plan:
```bash
clarinet deployments generate --mainnet
```

4. Review the deployment plan carefully

5. Deploy to mainnet:
```bash
clarinet deployments apply --mainnet
```

6. Verify on Stacks Explorer:
   - Visit https://explorer.stacks.co/
   - Search for your contract address

### Post-Deployment Steps

1. **Initialize Partners**: Add authorized partners using `add-partner`
2. **Create Markets**: Set up redemption markets using `create-redemption-market`
3. **Test Functionality**: Perform test transactions on testnet before mainnet operations
4. **Monitor Events**: Watch for token mints, transfers, and redemptions
5. **Update Documentation**: Keep token URI metadata current

## Security Notes

### Security Best Practices

1. **Authorization Checks**: All privileged functions verify caller permissions
2. **Amount Validation**: All token operations validate amounts are greater than zero
3. **State Checks**: Contract operations respect pause and transfer-enabled flags
4. **Partner Validation**: Mint operations verify partner is active before execution
5. **Market Validation**: Redemption operations verify market is active and rate requirements met

### Known Considerations

1. **Centralization Risk**: Contract owner has significant control over partners and markets
2. **Partner Trust**: Authorized partners can mint unlimited tokens (within their authorization)
3. **No Token Cap**: Contract does not implement a maximum supply limit
4. **Irreversible Burns**: Token burns are permanent and cannot be undone
5. **Transfer Controls**: Admin can disable transfers, potentially locking user funds

### Recommended Practices

1. **Multi-Sig Ownership**: Consider using a multi-signature wallet for contract owner
2. **Partner Auditing**: Regularly audit partner minting activity and total-minted values
3. **Market Monitoring**: Monitor redemption markets for suspicious activity
4. **Rate Updates**: Update conversion and redemption rates based on market conditions
5. **Emergency Procedures**: Document procedures for pausing contract in emergencies
6. **Partner Vetting**: Thoroughly vet partners before authorization
7. **Regular Audits**: Conduct periodic security audits of the contract and its usage

### Audit Recommendations

Before mainnet deployment, consider:
- Professional smart contract audit
- Formal verification of critical functions
- Stress testing with high transaction volumes
- Penetration testing of admin functions
- Community review period

## Contributing

Contributions are welcome. Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass
5. Submit a pull request with detailed description

## License

This project is licensed under the MIT License. See LICENSE file for details.

## Support

For questions, issues, or feature requests:
- Open an issue on GitHub
- Contact the development team
- Refer to Clarity documentation: https://docs.stacks.co/clarity

## Acknowledgments

- Built on the Stacks blockchain
- Implements SIP-010 fungible token standard
- Powered by Clarity smart contract language
