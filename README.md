# Nutrition Supply Chain Authenticator

A blockchain-based system for verifying the purity, origin, and safety of nutritional products and supplements using Clarity smart contracts on the Stacks blockchain.

## Overview

The Nutrition Supply Chain Authenticator provides transparency and trust in the nutritional products industry by leveraging blockchain technology to track and verify every step of the supply chain, from ingredient sourcing to final product delivery.

## Problem Statement

Consumers and retailers face significant challenges in verifying the authenticity, safety, and quality of nutritional products and supplements. Issues include:

- **Counterfeit Products**: Fake supplements that may contain harmful substances
- **Supply Chain Opacity**: Lack of visibility into ingredient origins and handling
- **Quality Concerns**: Difficulty verifying batch testing and quality certifications
- **Trust Deficit**: No reliable way to confirm supplier claims and certifications

## Solution

This project implements two core smart contracts that work together to create an immutable, transparent record of nutritional products from source to consumer:

### 1. Ingredient Registry Contract
Tracks and verifies ingredient data throughout the supply chain:
- Records ingredient origins and source farms/facilities
- Stores batch quality test results and lab certifications
- Maintains supplier certifications and compliance records
- Provides immutable audit trail for regulatory compliance

### 2. Product Verification Contract
Enables end-to-end product authentication:
- Allows consumers to scan and verify product authenticity
- Enables retailers to confirm product legitimacy before stocking
- Links finished products to their ingredient components
- Provides real-time safety alerts and recall information

## Key Features

- **Immutable Records**: All data stored on-chain cannot be tampered with
- **Transparent Supply Chain**: Complete visibility from ingredient to final product
- **Quality Assurance**: Verifiable batch testing and certifications
- **Consumer Confidence**: Easy-to-use verification system for end users
- **Regulatory Compliance**: Built-in audit trails for regulatory requirements
- **Decentralized Trust**: No single point of failure or control

## Technology Stack

- **Blockchain**: Stacks blockchain
- **Smart Contract Language**: Clarity
- **Development Framework**: Clarinet
- **Testing**: Vitest with Clarinet SDK

## Use Cases

### For Suppliers
- Register ingredient batches with origin and quality data
- Upload test results and certifications
- Build reputation through verified quality records

### For Manufacturers
- Verify ingredient authenticity before use
- Link products to verified ingredient sources
- Demonstrate compliance with quality standards

### For Retailers
- Confirm product authenticity before purchase
- Access complete supply chain information
- Reduce liability from counterfeit products

### For Consumers
- Scan product codes to verify authenticity
- View complete ingredient origins and test results
- Check for recalls or safety alerts

## Contract Architecture

The system uses two independent smart contracts:

1. **ingredient-registry.clar**: Manages ingredient data, supplier information, and quality certifications
2. **product-verification.clar**: Handles product registration, verification, and consumer lookups

Both contracts are designed to be simple, efficient, and secure, without cross-contract dependencies.

## Getting Started

### Prerequisites

- [Clarinet](https://docs.hiro.so/clarinet) installed
- Node.js and npm for testing
- Basic understanding of Clarity smart contracts

### Installation

```bash
# Clone the repository
git clone https://github.com/Ajoko1/nutrition-supply-chain-authenticator.git

# Navigate to project directory
cd nutrition-supply-chain-authenticator

# Install dependencies
npm install
```

### Running Tests

```bash
# Check contract syntax
clarinet check

# Run unit tests
npm test
```

### Deployment

```bash
# Deploy to devnet
clarinet integrate

# Deploy to testnet (configure settings/Testnet.toml first)
clarinet deploy --testnet
```

## Project Structure

```
nutrition-supply-chain-authenticator/
├── contracts/
│   ├── ingredient-registry.clar
│   └── product-verification.clar
├── tests/
│   ├── ingredient-registry.test.ts
│   └── product-verification.test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
└── README.md
```

## Security Considerations

- All critical functions include proper authorization checks
- Input validation prevents malicious data entry
- Read-only functions ensure safe data queries
- No cross-contract calls minimize attack surface

## Future Enhancements

- Integration with IoT sensors for real-time tracking
- Multi-signature approvals for critical updates
- NFT-based product certificates
- Mobile app integration for consumer scanning
- API gateway for enterprise integration

## Contributing

Contributions are welcome! Please feel free to submit issues or pull requests.

## License

This project is open source and available under the MIT License.

## Contact

For questions or collaboration opportunities, please open an issue on GitHub.

## Acknowledgments

Built with [Clarinet](https://github.com/hirosystems/clarinet) by Hiro Systems
