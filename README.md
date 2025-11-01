# Refactor-Gravity-Well

**Bends time so cleanup finally ships.**

## Overview

Refactor-Gravity-Well is a Clarity smart contract system designed to track and manage technical debt through two complementary contracts. This project provides tools to calculate the compounding cost of technical debt and extract features from monolithic codebases in a controlled manner.

## Contracts

### tech-debt-interest-calculator

Shows compounding regret in pretty charts. This contract provides a mechanism to:
- Track technical debt items with their associated cost
- Calculate compounding interest on unresolved technical debt
- Visualize the growing cost of postponing refactoring work
- Generate reports on debt accumulation over time

**Key Features:**
- Register new technical debt items with estimated resolution cost
- Apply configurable interest rates to simulate debt growth
- Query accumulated debt and interest calculations
- Track debt resolution history

### surgical-extracto-knife

Cuts features free from monolith amber. This contract enables:
- Identify and tag features within a monolithic system
- Plan extraction strategies with risk assessment
- Track extraction progress and dependencies
- Validate successful feature isolation

**Key Features:**
- Feature registration with dependency mapping
- Extraction planning with rollback capabilities
- Progress tracking and milestone recording
- Post-extraction validation checks

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity smart contract development tool
- Node.js and npm (for testing)
- Git

### Installation

1. Clone the repository:
```bash
git clone <repository-url>
cd Refactor-Gravity-Well
```

2. Install dependencies:
```bash
npm install
```

3. Check contract syntax:
```bash
clarinet check
```

### Development

Create new contracts:
```bash
clarinet contract new <contract-name>
```

Run tests:
```bash
npm test
```

### Project Structure

```
Refactor-Gravity-Well/
├── contracts/           # Smart contract files (.clar)
├── tests/              # Contract test files
├── settings/           # Network configuration
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml       # Project configuration
└── package.json        # Node.js dependencies
```

## Usage

### Technical Debt Calculator

Register and track technical debt to understand the true cost of deferred refactoring:

1. Register a debt item with estimated cost
2. Set an interest rate that reflects urgency
3. Query accumulated cost over time
4. Use visualizations to communicate impact to stakeholders

### Feature Extraction Tool

Systematically extract features from monolithic systems:

1. Register the feature with its dependencies
2. Create an extraction plan with checkpoints
3. Execute extraction with rollback safety
4. Validate successful isolation

## Contributing

Contributions are welcome! Please follow the existing code style and add tests for new features.

## License

This project is open source and available under the MIT License.

## Support

For questions or issues, please open an issue on the GitHub repository.
