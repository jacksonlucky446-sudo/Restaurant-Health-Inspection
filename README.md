# Restaurant Health Inspection

A blockchain-based digital health inspection system built on Stacks using Clarity smart contracts. This system enables transparent, immutable tracking of restaurant health inspections, violations, corrective actions, and compliance outcomes.

## Overview

The Restaurant Health Inspection system modernizes health department operations by leveraging blockchain technology to create tamper-proof inspection records, track violations, and monitor corrective actions with complete transparency and accountability.

## Features

### Core Capabilities

- **Digital Inspection Records**: Complete inspection documentation with checklist results and photo evidence
- **Violation Tracking**: Standardized violation codes with severity classifications
- **Corrective Actions**: Track required fixes with deadlines and reinspection outcomes
- **Compliance Monitoring**: Monitor establishment compliance over time
- **Inspector Accountability**: All inspections linked to inspector IDs
- **Photo Evidence**: Support for attaching photo documentation via checksums
- **Audit Trail**: Immutable record of all inspections and actions
- **Score Calculation**: Automated health inspection scoring

## Smart Contracts

### 1. inspection-record

Manages restaurant health inspection records with complete documentation.

**Key Functions:**
- Create inspection records with comprehensive details
- Link establishments to inspections
- Record checklist results and findings
- Attach photo evidence via checksums
- Calculate and store inspection scores
- Query inspection history by establishment

**Data Stored:**
- Inspection ID and timestamp
- Establishment name and license
- Inspector ID for accountability
- Checklist results (pass/fail items)
- Overall inspection score
- Photo checksums for evidence
- Inspection notes and observations
- Critical violations flag
- Compliance status

### 2. corrective-action

Tracks violations and required corrective actions with follow-up.

**Key Functions:**
- Log violations with standardized codes
- Set corrective action deadlines
- Record reinspection outcomes
- Track violation resolution
- Monitor compliance timelines
- Link violations to original inspections

**Data Stored:**
- Action ID and inspection reference
- Violation code (standardized)
- Violation description
- Severity level (minor, major, critical)
- Corrective action required
- Deadline for compliance
- Reinspection date and outcome
- Resolution notes
- Status (pending, in-progress, resolved, failed)

## Use Cases

1. **Health Department Operations**: Streamline inspection workflows with digital records
2. **Restaurant Compliance**: Track and resolve violations systematically
3. **Public Transparency**: Enable public access to inspection history
4. **Regulatory Compliance**: Maintain records for regulatory requirements
5. **Legal Documentation**: Provide tamper-proof evidence for enforcement actions
6. **Trend Analysis**: Identify recurring issues and improvement areas

## Technical Architecture

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity
- **Data Integrity**: Cryptographic checksums for photo verification
- **Access Control**: Role-based permissions (inspectors, administrators)
- **Immutability**: All records are permanent and auditable
- **Transparency**: Public access to inspection data

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js (for testing)
- Stacks wallet (for deployment)

### Installation

```bash
# Clone the repository
git clone https://github.com/jacksonlucky446-sudo/Restaurant-Health-Inspection.git

# Navigate to project directory
cd Restaurant-Health-Inspection

# Install dependencies
npm install
```

### Development

```bash
# Check contract syntax
clarinet check

# Run tests
clarinet test

# Start local console
clarinet console
```

## Project Structure

```
Restaurant-Health-Inspection/
├── contracts/
│   ├── inspection-record.clar
│   └── corrective-action.clar
├── tests/
│   ├── inspection-record.test.ts
│   └── corrective-action.test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
└── README.md
```

## Violation Codes

The system supports standardized violation codes:
- **100-199**: Food safety violations
- **200-299**: Facility and equipment violations
- **300-399**: Personnel hygiene violations
- **400-499**: Pest control violations
- **500-599**: Administrative violations

## Inspection Scores

Scoring system:
- **90-100**: A (Excellent)
- **80-89**: B (Good)
- **70-79**: C (Fair)
- **Below 70**: Failed (Requires immediate action)

## Security Considerations

- Inspector IDs stored as hashes for privacy
- Only authorized inspectors can create records
- Photo evidence verified via checksums
- All records are immutable once created
- Critical violations flagged for immediate attention
- Deadline enforcement for corrective actions

## Data Privacy

- Establishment identifying information is public
- Inspector IDs can be anonymized
- Photos stored off-chain with on-chain checksums
- Inspection notes should not contain personal data
- Compliance with health information regulations

## Public Access

The system enables:
- Restaurant patrons to check inspection history
- Establishments to track their compliance
- Researchers to analyze food safety trends
- Media to report on health violations
- Health departments to share data transparently

## Compliance & Regulations

This system supports:
- FDA Food Code requirements
- Local health department regulations
- HACCP (Hazard Analysis Critical Control Points) principles
- Record retention requirements
- Freedom of Information Act (FOIA) requests

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Run tests and syntax checks
5. Submit a pull request

## License

MIT License - See LICENSE file for details

## Support

For issues, questions, or contributions, please open an issue on GitHub.

## Roadmap

- [ ] Mobile app for inspectors
- [ ] Real-time violation alerts
- [ ] Photo upload integration
- [ ] Automated score calculation
- [ ] Public-facing inspection portal
- [ ] Multi-language support
- [ ] Integration with permitting systems

## Acknowledgments

Built to enhance food safety transparency and public health protection through blockchain technology.

---

**Safety First** 🍽️ | Built with Clarity on Stacks
