A decentralized credit union system built on the Stacks blockchain using Clarity smart contracts. This platform enables transparent, on-chain financial services including member savings accounts, loan management, and dividend distribution.

## Overview

The Community Credit Union contract provides a fully transparent financial cooperative where members can:

- Open and manage savings accounts with deposits and withdrawals
- Apply for and receive loans with defined interest rates
- Make loan repayments tracked on-chain
- Receive dividend payouts based on their savings balance
- Participate in a trustless, community-owned financial institution

## Core Features

### Member Management
- Join the credit union as a verified member
- Track membership status and account balances
- View individual member statistics and activity

### Savings Accounts
- Deposit STX tokens into personal savings accounts
- Withdraw funds when needed (minimum balance enforced)
- Earn dividends based on savings balance
- Real-time balance tracking

### Loan System
- Request loans with specified amounts and terms
- Automated approval based on creditworthiness
- Fixed interest rate calculations
- Repayment tracking with automatic balance updates
- Loan status monitoring (active, paid, defaulted)

### Dividend Distribution
- Periodic dividend payouts to all members
- Proportional distribution based on savings balance
- Transparent dividend rate setting by contract owner
- Historical dividend tracking

### Treasury Management
- Centralized pool for all credit union funds
- Loan disbursements from treasury
- Interest collection increases treasury
- Owner-controlled reserve management

## Technical Specifications

- **Language**: Clarity
- **Blockchain**: Stacks
- **Token**: STX (native Stacks token)
- **Architecture**: Single contract, no trait dependencies

## Security Features

- Member-only access controls
- Minimum balance requirements
- Loan-to-savings ratio limits
- Owner-only administrative functions
- Immutable transaction records

## Contract Functions

### Public Functions
- `join-credit-union` - Become a member
- `deposit-savings` - Add funds to savings
- `withdraw-savings` - Remove funds from savings
- `request-loan` - Apply for a loan
- `repay-loan` - Make loan payments
- `claim-dividend` - Collect dividend payouts

### Administrative Functions
- `distribute-dividends` - Issue dividends to members
- `set-dividend-rate` - Update dividend percentage
- `set-interest-rate` - Modify loan interest rate

### Read-Only Functions
- `get-member-info` - Retrieve member details
- `get-loan-info` - Check loan status
- `get-total-treasury` - View total funds
- `calculate-dividend` - Preview dividend amount

## Usage

### For Members

1. Join the credit union by calling `join-credit-union`
2. Deposit STX tokens using `deposit-savings`
3. Request loans when needed via `request-loan`
4. Repay loans through `repay-loan`
5. Claim dividends using `claim-dividend`

### For Administrators

1. Set appropriate interest rates with `set-interest-rate`
2. Configure dividend rates via `set-dividend-rate`
3. Distribute dividends periodically using `distribute-dividends`

## Development

### Prerequisites
- Clarinet CLI installed
- Node.js and npm

### Setup
```bash
clarinet check
clarinet test
```

### Project Structure
```
community-credit-union/
├── contracts/
│   └── credit-union.clar
├── tests/
├── settings/
├── docs/
├── Clarinet.toml
├── package.json
└── README.md
```

## Economic Model

The credit union operates on a sustainable economic model:

1. **Capital Formation**: Members deposit savings into the treasury
2. **Lending**: Treasury funds are lent to qualified members at interest
3. **Revenue**: Interest payments increase treasury reserves
4. **Returns**: Dividends distribute profits back to members proportionally

## Governance

This smart contract version uses a simple owner-controlled governance model where the contract deployer manages key parameters. Future versions could integrate DAO voting mechanisms.

## License

MIT License

## Contributing

Contributions welcome. Please ensure all code passes `clarinet check` before submitting.
