
A comprehensive smart contract system for preventing pension fraud through blockchain verification and transparent payout management.

## Overview

PensionNet is a decentralized pension management system built on the Stacks blockchain using Clarity smart contracts. It provides robust fraud prevention mechanisms, transparent verification processes, and secure pension payout management.

## Key Features

### 🔐 Fraud Prevention
- Blockchain-based identity verification
- Cryptographic verification hashes for pensioner authenticity
- Multi-level authorization system for verifiers
- Emergency stop mechanism for immediate fraud mitigation

### 📋 Pensioner Management
- Secure pensioner registration with comprehensive data validation
- Status tracking (pending, verified, suspended, deceased)
- Beneficiary management system
- Activity monitoring and audit trails

### 💰 Payout System
- Automated pension payout processing
- Cooldown periods to prevent multiple claims
- Balance verification and fund management
- Complete payout history tracking

### 🔍 Verification Framework
- Request-based verification system
- Authorized verifier network
- Verification audit trails
- Flexible verification types (biometric, document, in-person)

## Smart Contract Architecture

### Data Structures

#### Pensioner Records
- **Personal Information**: Full name, date of birth, registration date
- **Verification Status**: Pending, verified, suspended, or deceased
- **Financial Data**: Monthly benefit amount, total claimed, payout history
- **Security**: Verification hash, beneficiary information
- **Activity**: Last payout block, active status

#### Verification System
- **Verification Requests**: Pensioner-initiated verification requests
- **Authorized Verifiers**: Network of trusted verification entities
- **Audit Trails**: Complete verification history and decision tracking

#### Payout Management
- **Payout History**: Complete record of all pension payments
- **Balance Tracking**: Contract balance monitoring
- **Cooldown Management**: Prevents fraudulent multiple claims

## Functions

### Public Functions

#### Pensioner Management
- `register-pensioner()` - Register new pensioner in the system
- `update-beneficiary()` - Update pensioner's beneficiary information

#### Verification System
- `submit-verification-request()` - Request identity verification
- `verify-pensioner-status()` - Process verification requests (verifiers only)

#### Payout Operations
- `process-payout()` - Execute pension payout to verified pensioner
- `fund-contract()` - Add funds to the contract balance

#### Administration
- `authorize-verifier()` - Add new authorized verifiers (admin only)
- `toggle-emergency-stop()` - Enable/disable emergency stop (admin only)

### Read-Only Functions

#### Information Retrieval
- `get-pensioner-details()` - Retrieve pensioner information
- `get-payout-history()` - Access historical payout records
- `get-verification-request()` - View verification request details
- `get-contract-stats()` - View system-wide statistics

#### Status Checking
- `check-payout-eligibility()` - Verify if pensioner can receive payout
- `is-authorized-verifier()` - Check verifier authorization status

## Security Features

### Multi-Layer Authentication
1. **Contract Owner**: Full administrative control
2. **Authorized Verifiers**: Identity verification authority
3. **Pensioner Self-Service**: Limited personal data management

### Fraud Prevention Mechanisms
- **Verification Hashes**: Cryptographic identity verification
- **Cooldown Periods**: Prevents rapid successive claims (1 week minimum)
- **Amount Limits**: Minimum 1 STX, maximum 100 STX per payout
- **Emergency Stop**: Immediate system halt capability
- **Status Tracking**: Comprehensive pensioner lifecycle management

### Data Integrity
- **Immutable Records**: Blockchain-stored verification history
- **Audit Trails**: Complete transaction and verification logging
- **Balance Verification**: Prevents overpayment through balance checks

## Configuration

### Constants
- **Minimum Payout**: 1 STX (1,000,000 microSTX)
- **Maximum Payout**: 100 STX (100,000,000 microSTX)
- **Verification Period**: 24 hours (144 blocks)
- **Payout Cooldown**: 1 week (1,008 blocks)
- **Verification Fee**: 0.1 STX (100,000 microSTX)

### Status Codes
- `STATUS-PENDING (0)`: Awaiting verification
- `STATUS-VERIFIED (1)`: Verified and eligible for payouts
- `STATUS-SUSPENDED (2)`: Temporarily suspended
- `STATUS-DECEASED (3)`: Marked as deceased

## Error Handling

The contract implements comprehensive error handling with specific error codes:

- `ERR-NOT-AUTHORIZED (100)`: Insufficient permissions
- `ERR-PENSIONER-EXISTS (101)`: Duplicate pensioner registration
- `ERR-PENSIONER-NOT-FOUND (102)`: Invalid pensioner ID
- `ERR-INVALID-STATUS (103)`: Invalid pensioner status for operation
- `ERR-INSUFFICIENT-FUNDS (104)`: Contract balance too low
- `ERR-PAYOUT-ALREADY-CLAIMED (105)`: Payout already processed
- `ERR-VERIFICATION-REQUIRED (106)`: Verification needed before payout
- `ERR-INVALID-AMOUNT (107)`: Amount outside valid range
- `ERR-COOLDOWN-PERIOD (108)`: Cooldown period not elapsed
- `ERR-INVALID-BENEFICIARY (109)`: Invalid beneficiary information
- `ERR-PAYOUT-SUSPENDED (110)`: Payouts suspended for pensioner

## Usage Examples

### Register a New Pensioner
```clarity
(contract-call? .pension-verification register-pensioner
  'SP1K2Q82ZYHS61SVH91JQMS0A0FQJR29YK8ZK7D2
  "John Doe"
  u19600101
  u5000000
  0x1234567890abcdef...
  (some 'SP2K2Q82ZYHS61SVH91JQMS0A0FQJR29YK8ZK7D2)
)
```

### Process a Pension Payout
```clarity
(contract-call? .pension-verification process-payout
  'SP1K2Q82ZYHS61SVH91JQMS0A0FQJR29YK8ZK7D2
)
```

### Submit Verification Request
```clarity
(contract-call? .pension-verification submit-verification-request
  tx-sender
  "biometric-scan"
)
```

## Development Setup

### Prerequisites
- [Clarinet CLI](https://github.com/hirosystems/clarinet)
- Node.js (for testing)
- Stacks wallet for testing

### Installation
```bash
# Clone the project
git clone <repository-url>
cd PensionNet

# Install dependencies
npm install

# Run contract checks
clarinet check

# Run tests
npm test
```

### Testing
```bash
# Syntax check
clarinet check

# Run unit tests
npm test

# Interactive console
clarinet console
```

## Deployment

### Local Development
```bash
clarinet integrate
```

### Testnet Deployment
1. Configure testnet settings in `settings/Testnet.toml`
2. Deploy using Clarinet or Stacks CLI
3. Verify contract deployment and initialize

### Mainnet Deployment
1. Audit contract thoroughly
2. Configure mainnet settings
3. Deploy with sufficient funding
4. Initialize authorized verifiers

## Contributing

1. Fork the repository
2. Create a feature branch
3. Write comprehensive tests
4. Ensure all checks pass: `clarinet check`
5. Submit a pull request

## Security Considerations

### Production Deployment Checklist
- [ ] Complete security audit
- [ ] Multi-signature wallet setup for admin functions
- [ ] Verified verifier network establishment
- [ ] Emergency response procedures
- [ ] Backup and recovery mechanisms
- [ ] Monitoring and alerting systems

### Risk Mitigation
- **Smart Contract Bugs**: Comprehensive testing and formal verification
- **Key Management**: Multi-signature wallets for critical functions
- **Verifier Compromise**: Distributed verifier network with rotation
- **Economic Attacks**: Balance limits and cooldown periods

## License

[MIT License](LICENSE)

## Support

For technical support and questions:
- Create an issue on GitHub
- Review documentation and examples
- Join the community discussions

## Roadmap

### Phase 1: Core System ✅
- Basic pension registration and verification
- Payout processing
- Fraud prevention mechanisms

### Phase 2: Enhanced Features (Planned)
- Multi-currency support
- Advanced analytics dashboard
- Integration with government databases
- Mobile application interface

### Phase 3: Ecosystem Expansion (Future)
- Cross-chain compatibility
- Decentralized governance
- Automated compliance reporting
- AI-powered fraud detection

---

**PensionNet**: Securing pension systems through blockchain innovation 🛡️