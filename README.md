# Bug-Repro-Summoner

> Summons Heisenbugs only when your manager looks away.

## Overview

Bug-Repro-Summoner is a Clarity smart contract system designed to track, reproduce, and analyze elusive bugs in distributed systems. The project consists of two specialized contracts that work together to provide comprehensive bug reproduction and environment validation capabilities.

## Architecture

The system is composed of two independent smart contracts:

### 1. race-condition-rattler
**Description:** Shakes threads until truth falls out

This contract provides mechanisms to:
- Log concurrent execution scenarios
- Track race condition occurrences
- Record thread timing and execution order
- Maintain a registry of reproduction attempts
- Analyze patterns in non-deterministic failures

### 2. env-parity-prover
**Description:** Shows why 'works on my machine' is a lifestyle

This contract enables:
- Environment configuration fingerprinting
- Cross-environment state comparison
- Dependency version tracking
- System configuration validation
- Parity verification between development and production environments

## Features

- **Decentralized Bug Tracking:** Immutable record of bug occurrences and reproduction attempts
- **Environment Fingerprinting:** Capture complete system state for accurate reproduction
- **Race Condition Detection:** Specialized tools for identifying timing-dependent failures
- **Configuration Management:** Track and compare environment configurations
- **Reproducibility Scoring:** Quantify how reliably a bug can be reproduced

## Technical Stack

- **Smart Contract Language:** Clarity
- **Blockchain:** Stacks
- **Development Framework:** Clarinet
- **Testing:** Vitest

## Getting Started

### Prerequisites

- [Clarinet](https://docs.hiro.so/clarinet) installed
- Node.js (for running tests)

### Installation

```bash
# Clone the repository
git clone https://github.com/hassanmusa52126-spec/Bug-Repro-Summoner.git

# Navigate to project directory
cd Bug-Repro-Summoner

# Check contracts syntax
clarinet check

# Run tests
npm test
```

## Contract Usage

### race-condition-rattler

Record a race condition occurrence:
```clarity
(contract-call? .race-condition-rattler log-race-event 
  thread-id 
  execution-order 
  timestamp)
```

### env-parity-prover

Register an environment configuration:
```clarity
(contract-call? .env-parity-prover register-environment 
  env-name 
  config-hash 
  dependencies)
```

## Development

### Creating New Contracts

```bash
clarinet contract new <contract-name>
```

### Running Checks

```bash
clarinet check
```

### Testing

```bash
npm test
```

## Project Structure

```
Bug-Repro-Summoner/
├── contracts/
│   ├── race-condition-rattler.clar
│   └── env-parity-prover.clar
├── tests/
│   ├── race-condition-rattler.test.ts
│   └── env-parity-prover.test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
└── README.md
```

## Use Cases

1. **Bug Bounty Programs:** Provide cryptographic proof of bug discovery and reproduction
2. **QA Automation:** Track bug reproduction rates across different environments
3. **DevOps Auditing:** Maintain immutable logs of environment configurations
4. **Incident Response:** Document timing and circumstances of race conditions
5. **Compliance:** Demonstrate reproducibility of security vulnerabilities

## Contributing

Contributions are welcome! Please ensure all contracts pass `clarinet check` before submitting pull requests.

## License

MIT

## Contact

- GitHub: [@hassanmusa52126-spec](https://github.com/hassanmusa52126-spec)

## Acknowledgments

Built with Clarity and Clarinet on the Stacks blockchain.
