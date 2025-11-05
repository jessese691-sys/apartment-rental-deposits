# Apartment Rental Deposits

A blockchain-based residential rental platform for managing security deposits, damage claims, move-in/move-out inspections, and dispute resolution between tenants and landlords.

## Overview

The Apartment Rental Deposits platform provides a transparent, secure, and automated solution for handling security deposits in residential rental agreements. Built on the Stacks blockchain using Clarity smart contracts, this system ensures fair treatment for both tenants and landlords while minimizing disputes through clear documentation and automated processes.

## Features

### Core Functionality

- **Security Deposit Management**: Securely hold tenant security deposits in escrow
- **Property Condition Documentation**: Record detailed property condition during move-in and move-out
- **Damage Claims Processing**: Enable landlords to submit and process damage claims with supporting evidence
- **Dispute Resolution**: Provide a transparent mediation process for contested claims
- **Interest Accrual**: Automatically calculate and return deposits with accrued interest where applicable
- **Automated Refunds**: Process security deposit returns upon lease completion

### Smart Contract Features

- **rental-deposit-escrow**: Main contract handling deposit escrow, property inspections, damage claims, and dispute resolution

## System Architecture

### Deposit Lifecycle

1. **Deposit Creation**: Tenant deposits security amount at lease start
2. **Move-In Inspection**: Document initial property condition
3. **Active Lease**: Deposit held securely in escrow
4. **Move-Out Inspection**: Document final property condition
5. **Claim Processing**: Landlord submits damage claims if applicable
6. **Dispute Resolution**: Optional mediation for contested claims
7. **Deposit Return**: Remaining deposit plus interest returned to tenant

### User Roles

- **Tenant**: Deposits funds, disputes claims, receives refunds
- **Landlord**: Submits claims, provides evidence, receives approved deductions
- **Mediator**: Resolves disputes between parties (optional)
- **Contract Owner**: Manages system parameters and emergency functions

## Technical Details

### Blockchain Platform

- **Platform**: Stacks Blockchain
- **Language**: Clarity Smart Contracts
- **Development Tool**: Clarinet

### Data Structures

- Deposit records with lease details
- Property condition reports
- Damage claim submissions
- Dispute records and resolutions
- Transaction history and audit logs

## Getting Started

### Prerequisites

- Clarinet installed
- Node.js and npm
- Stacks wallet for deployment

### Installation

```bash
# Clone the repository
git clone https://github.com/jessese691-sys/apartment-rental-deposits.git

# Navigate to project directory
cd apartment-rental-deposits

# Install dependencies
npm install

# Run tests
clarinet test

# Check contract syntax
clarinet check
```

### Development

```bash
# Start Clarinet console
clarinet console

# Deploy to testnet
clarinet deploy --testnet
```

## Usage

### Creating a Deposit

Tenants can create a new deposit by calling the deposit creation function with:
- Lease agreement details
- Deposit amount
- Property address
- Lease duration

### Submitting Claims

Landlords can submit damage claims by providing:
- Damage description
- Repair cost estimate
- Supporting evidence (photos, receipts)
- Property condition comparison

### Disputing Claims

Tenants can dispute claims by:
- Reviewing submitted claims
- Providing counter-evidence
- Requesting mediation if needed

## Security

- All deposits are held in secure smart contract escrow
- Multi-signature requirements for dispute resolution
- Transparent transaction history
- Immutable record-keeping on blockchain
- Time-locked withdrawal mechanisms

## Testing

```bash
# Run all tests
npm test

# Run specific test file
npm test rental-deposit-escrow.test.ts

# Check contract coverage
clarinet test --coverage
```

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass
5. Submit a pull request

## License

This project is licensed under the MIT License.

## Support

For questions or issues:
- Open an issue on GitHub
- Review documentation
- Contact the development team

## Roadmap

- Multi-property management support
- Integration with property management systems
- Mobile application development
- Enhanced dispute resolution mechanisms
- Insurance integration options

## Acknowledgments

Built with Clarinet and the Stacks blockchain ecosystem.
