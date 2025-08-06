# Blockchain-Based Public Mining and Natural Resource Management System

A comprehensive smart contract system built on the Stacks blockchain for managing mining operations, natural resource extraction, environmental compliance, and community impact assessment.

## System Overview

This system consists of five interconnected smart contracts that provide transparent, immutable tracking and management of mining operations:

### 1. Mining Permit and Safety Inspection Contract (`mining-permits.clar`)
- Issues and manages mining permits
- Conducts and records safety inspections
- Tracks permit status and compliance
- Manages permit renewals and revocations

### 2. Natural Resource Extraction Monitoring Contract (`resource-monitoring.clar`)
- Tracks extraction volumes by resource type
- Monitors compliance with extraction limits
- Records environmental impact metrics
- Manages extraction quotas and reporting

### 3. Mine Reclamation and Restoration Contract (`mine-reclamation.clar`)
- Manages rehabilitation of abandoned mining sites
- Tracks environmental cleanup progress
- Handles restoration bonds and payments
- Monitors post-mining land use compliance

### 4. Mineral Rights and Royalty Management Contract (`mineral-rights.clar`)
- Tracks mineral rights ownership
- Calculates and manages royalty payments
- Handles rights transfers and assignments
- Maintains ownership history and disputes

### 5. Mining Community Impact Assessment Contract (`community-impact.clar`)
- Monitors effects on local communities
- Tracks compensation and benefit sharing
- Manages community consultation records
- Handles impact mitigation measures

## Key Features

- **Transparency**: All mining operations and compliance data stored on-chain
- **Immutability**: Permanent record of permits, inspections, and environmental data
- **Automation**: Smart contract logic for permit renewals and compliance checking
- **Community Oversight**: Public access to mining operation data and impact assessments
- **Environmental Protection**: Built-in monitoring and enforcement mechanisms
- **Royalty Management**: Automated calculation and distribution of mining royalties

## Data Types and Structures

### Permit Structure
- Permit ID (unique identifier)
- Mining company principal
- Location coordinates
- Resource type and extraction limits
- Issue date and expiration
- Safety inspection records
- Compliance status

### Resource Extraction Record
- Extraction ID
- Permit reference
- Resource type and quantity
- Extraction date
- Environmental impact score
- Compliance status

### Reclamation Project
- Project ID
- Site location
- Restoration type and timeline
- Bond amount and status
- Progress milestones
- Completion verification

### Mineral Rights
- Rights ID
- Owner principal
- Location boundaries
- Resource types covered
- Royalty percentage
- Transfer history

### Community Impact Assessment
- Assessment ID
- Affected communities
- Impact categories and scores
- Mitigation measures
- Compensation amounts
- Consultation records

## Error Codes

Each contract uses standardized error codes:
- `u100-u199`: Permission and authorization errors
- `u200-u299`: Data validation errors
- `u300-u399`: Business logic errors
- `u400-u499`: Resource and limit errors
- `u500-u599`: System and state errors

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm for testing
- Stacks wallet for deployment

### Installation
\`\`\`bash
git clone <repository-url>
cd mining-resource-management
npm install
clarinet check
\`\`\`

### Testing
\`\`\`bash
npm test
\`\`\`

### Deployment
\`\`\`bash
clarinet deploy --testnet
\`\`\`

## Usage Examples

### Issue Mining Permit
\`\`\`clarity
(contract-call? .mining-permits issue-permit
'SP1EXAMPLE...
{x: u1000, y: u2000}
"coal"
u50000
u365)
\`\`\`

### Record Resource Extraction
\`\`\`clarity
(contract-call? .resource-monitoring record-extraction
u1
"coal"
u1000
u75)
\`\`\`

### Start Reclamation Project
\`\`\`clarity
(contract-call? .mine-reclamation start-reclamation
{x: u1000, y: u2000}
"reforestation"
u100000)
\`\`\`

## Governance and Compliance

The system includes built-in governance mechanisms:
- Multi-signature requirements for critical operations
- Time-locked administrative functions
- Community voting on policy changes
- Automated compliance monitoring
- Transparent audit trails

## Environmental Protection

Environmental safeguards include:
- Extraction limit enforcement
- Real-time impact monitoring
- Mandatory reclamation bonds
- Community impact assessments
- Restoration progress tracking

## Security Considerations

- All contracts use proper access controls
- Input validation on all public functions
- Protection against common attack vectors
- Immutable audit trails
- Multi-signature administrative controls

## Contributing

Please read our contributing guidelines and submit pull requests for any improvements.

## License

This project is licensed under the MIT License - see the LICENSE file for details.
