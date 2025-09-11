# Blockchain Based Artisan Craft Authenticity System

## Overview
A blockchain-based system for verifying the authenticity of artisan crafts using smart contracts on the Stacks blockchain. This platform allows artisans to register their crafts, certifying bodies to issue authenticity certificates, and buyers to verify craft origins.

## Features
- **Artisan Registration**: Craftspeople can create profiles and register their workshops
- **Craft Certification**: Issue tamper-proof authenticity certificates for handicrafts
- **Verification System**: Public verification of craft authenticity using blockchain records
- **Certificate Management**: Transfer, revoke, and update authenticity certificates
- **Artisan Reputation**: Track verified sales and build reputation scores

## Smart Contracts
- `craft-registry`: Manages craft registration, metadata, and ownership
- `authenticity-certificates`: Handles certificate issuance, verification, and management

## Technology Stack
- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity
- **Development Tool**: Clarinet

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Stacks wallet (Hiro Wallet recommended)

### Installation
```bash
git clone https://github.com/babyr2497/blockchain-based-artisan-craft-authenticity-system.git
cd blockchain-based-artisan-craft-authenticity-system
clarinet console
```

### Testing
```bash
clarinet test
clarinet check
```

## Contract Architecture

### Craft Registry Contract
- Artisan profile management
- Craft registration with metadata
- Ownership tracking and transfers
- Workshop verification

### Authenticity Certificates Contract
- Certificate issuance by authorized bodies
- Verification and validation system
- Certificate lifecycle management
- Anti-counterfeiting measures

## Usage
1. Artisans register their profiles and workshops
2. Register individual crafts with detailed metadata
3. Authorized certification bodies issue authenticity certificates
4. Buyers can verify craft authenticity before purchase
5. Track ownership history and provenance

## Contributing
1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests for new functionality
5. Submit a pull request

## License
This project is licensed under the MIT License.

## Support
For support and questions, please open an issue on GitHub.
