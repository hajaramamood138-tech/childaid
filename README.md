
## Overview

ChildAid is a decentralized smart contract system built on the Stacks blockchain that enables transparent verification and distribution of funding for orphan support programs. The platform connects donors, verified guardians, and orphaned children through an immutable registry that ensures accountability and proper fund allocation.

## Core Features

### Child Registration
- Register orphaned children with verified documentation
- Store essential information including name, age, and verification status
- Track guardian assignments and relationships
- Maintain medical and educational records on-chain

### Guardian Management
- Verify and register guardians authorized to receive funds
- Link guardians to specific children under their care
- Track guardian performance and compliance
- Manage guardian approval status and credentials

### Funding Distribution
- Direct donation routing to verified guardians
- Automated fund allocation based on child needs
- Transparent tracking of all fund movements
- Monthly stipend distribution system
- Emergency fund access for urgent needs

### Verification System
- Multi-level verification for children and guardians
- Document hash storage for immutable proof
- Verification expiry and renewal tracking
- Audit trail for all verification activities

### Donor Transparency
- Public record of all donations
- Real-time tracking of fund utilization
- Impact reports linked to specific children
- Donation history and recipient information

## Smart Contract Architecture

The ChildAid contract implements:
- Child registry with comprehensive profile management
- Guardian authorization and verification system
- Donation tracking and fund distribution logic
- Verification workflow with expiry management
- Emergency fund access controls
- Administrative functions for system management

## Security Features

- Role-based access control for sensitive operations
- Multi-signature requirements for large fund transfers
- Time-locked fund releases to prevent abuse
- Verification expiry enforcement
- Emergency pause mechanism for contract operations

## Use Cases

1. **Orphanages**: Register children and receive direct funding for their care
2. **Individual Guardians**: Verified caregivers receiving support for orphan upbringing
3. **Donors**: Transparent giving with full visibility into fund usage
4. **Government Agencies**: Oversight and verification of child welfare programs
5. **NGOs**: Coordination of orphan support initiatives across regions

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Stacks wallet for contract deployment
- Node.js for testing environment

### Installation

```bash
cd childaid
clarinet check
clarinet test
```

### Contract Deployment

```bash
clarinet integrate
```

## Contract Functions

### Public Functions
- `register-child`: Add a new orphan to the registry
- `register-guardian`: Add a verified guardian
- `link-guardian-to-child`: Establish guardian-child relationship
- `donate-to-child`: Direct donation to a specific child
- `distribute-monthly-stipend`: Automated monthly fund distribution
- `request-emergency-funds`: Guardian access to emergency funding
- `verify-child`: Mark child as verified with documentation
- `verify-guardian`: Approve guardian for fund receipt
- `update-child-status`: Modify child information and status
- `revoke-guardian`: Remove guardian authorization

### Read-Only Functions
- `get-child-info`: Retrieve child profile and verification status
- `get-guardian-info`: Access guardian details and linked children
- `get-donation-history`: View all donations for a child
- `get-total-funds-received`: Calculate total funding per child
- `is-guardian-verified`: Check guardian verification status
- `get-children-by-guardian`: List all children under guardian care

## Data Structures

### Child Profile
- Principal ID
- Full name
- Date of birth
- Verification status
- Assigned guardian
- Total funds received
- Medical records hash
- Educational records hash

### Guardian Profile
- Principal ID
- Contact information
- Verification status
- Linked children list
- Total funds distributed
- Performance rating

### Donation Record
- Donor principal
- Recipient child
- Amount
- Timestamp
- Purpose/category

## Compliance and Privacy

The contract stores only essential information and document hashes, ensuring privacy while maintaining transparency. Personal identifying information is stored off-chain with only verification hashes on-chain.

## Future Enhancements

- Integration with educational institutions for progress tracking
- Medical expense reimbursement workflows
- Age-based milestone tracking and graduated support
- Multi-token support for international donations
- Automated reporting for regulatory compliance

## Support and Documentation

For detailed API documentation, testing guides, and deployment instructions, see the `/docs` directory.

## License

This project is developed for humanitarian purposes with open-source principles.
