# Software License Distribution Smart Contract

## Overview

This smart contract provides a comprehensive system for managing software licensing and distribution rights with usage tracking on the Stacks blockchain. It enables software developers to register their products, manage distribution licenses with partners, track usage revenue, and maintain quality assurance certifications through authorized auditors.

## Features

- Software product registration with code repository verification
- Multi-tier product classification system
- QA auditor certification system for product quality assurance
- Distribution license management with customizable terms
- Automated revenue sharing based on usage tracking
- Software audit tracking and compliance monitoring
- Transaction history recording and audit trail
- System pause capability for administrative control

## Contract Architecture

### Data Structures

#### Software Products Map
Stores comprehensive information about registered software products including developer details, product information, certification status, distribution fees, and revenue sharing rates.

#### Distribution Licenses Map
Manages distribution agreements between software developers and distributors with detailed terms, duration, costs, audit records, and compliance tracking.

#### Publisher Certifications Map
Records certification activities by authorized QA auditors including certification dates, status, conditions, and validity periods.

#### Revenue Transactions Map
Maintains a complete audit trail of all financial transactions including license fees and revenue share payments.

#### QA Auditors Map
Stores certified quality assurance auditors who can certify products and conduct audits.

## Constants

### Product Tiers
- PRODUCT-TIER-FREEWARE: Level 1
- PRODUCT-TIER-TRIAL: Level 2
- PRODUCT-TIER-PRO: Level 3
- PRODUCT-TIER-ENTERPRISE: Level 4

### Distribution Status
- DISTRIBUTION-STATUS-ACTIVE: Active license
- DISTRIBUTION-STATUS-SUSPENDED: Temporarily suspended
- DISTRIBUTION-STATUS-TERMINATED: Permanently terminated
- DISTRIBUTION-STATUS-EXPIRED: Naturally expired

### Certification Status
- CERT-STATUS-PENDING: Awaiting certification
- CERT-STATUS-CERTIFIED: Certified by auditor
- CERT-STATUS-REJECTED: Certification rejected

## Public Functions

### Administrative Functions

#### set-distribution-pause
Pauses or resumes the entire distribution system. Only callable by system administrator.

Parameters:
- should-pause (bool): True to pause, false to resume

Returns: (ok true) on success

#### register-qa-auditor
Authorizes a new QA auditor who can certify products and conduct audits.

Parameters:
- auditor (principal): Address of the auditor
- name (string-ascii 100): Auditor's name

Returns: (ok true) on success

### Product Management

#### register-software-product
Registers a new software product in the system.

Parameters:
- product-name (string-ascii 100): Product name
- product-info (string-ascii 500): Product description and information
- code-repository-hash (buff 32): Hash of code repository for verification
- product-tier (uint): Product tier classification
- base-distribution-fee (uint): Base fee for distribution licenses
- revenue-share-rate (uint): Revenue share rate in basis points (max 10000)

Returns: (ok product-id) on success

#### certify-software-product
Allows authorized QA auditors to certify software product quality.

Parameters:
- product-id (uint): ID of the product to certify
- cert-conditions (string-ascii 300): Certification conditions and notes
- validity-period (uint): Duration in blocks for certification validity

Returns: (ok true) on success

### Distribution License Management

#### request-distribution-license
Creates a new distribution license for a software product.

Parameters:
- product-id (uint): ID of the product
- license-validity-blocks (uint): License duration in blocks
- distribution-terms (string-ascii 200): Distribution terms and conditions
- license-payment (uint): License fee payment in microSTX

Returns: (ok license-id) on success

#### report-usage-revenue
Reports software usage and pays revenue share to the developer.

Parameters:
- license-id (uint): ID of the distribution license
- usage-revenue (uint): Revenue generated from usage in microSTX

Returns: (ok revenue-share) on success

#### conduct-software-audit
Records software audit results for a distribution license.

Parameters:
- license-id (uint): ID of the distribution license
- audit-passed (bool): Audit result status

Returns: (ok true) on success

#### update-distribution-status
Updates the status of a distribution license.

Parameters:
- license-id (uint): ID of the distribution license
- new-status (uint): New status code

Returns: (ok true) on success

## Read-Only Functions

### get-product-details
Retrieves complete details of a software product.

Parameters:
- product-id (uint): ID of the product

Returns: Optional product data

### get-license-details
Retrieves complete details of a distribution license.

Parameters:
- license-id (uint): ID of the license

Returns: Optional license data

### is-distribution-active
Checks if a distribution license is currently active and not expired.

Parameters:
- license-id (uint): ID of the license

Returns: Boolean indicating active status

### get-certification-record
Retrieves certification record for a product by a specific certifier.

Parameters:
- product-id (uint): ID of the product
- certifier (principal): Address of the certifier

Returns: Optional certification data

### is-audit-current
Checks if a license's audit is up to date.

Parameters:
- license-id (uint): ID of the license

Returns: Boolean indicating currency status

### calculate-revenue-share
Calculates the revenue share amount for a given usage revenue.

Parameters:
- license-id (uint): ID of the license
- usage-revenue (uint): Usage revenue amount in microSTX

Returns: (ok revenue-share) on success

### get-transaction-details
Retrieves details of a specific transaction.

Parameters:
- license-id (uint): ID of the license
- transaction-id (uint): ID of the transaction

Returns: Optional transaction data

### is-auditor-certified
Checks if a principal is a certified QA auditor.

Parameters:
- auditor (principal): Address to check

Returns: Boolean indicating certification status

### get-distribution-status
Returns current system status and statistics.

Returns: System status object containing pause state, counters, and admin address

## Error Codes

- ERR-ACCESS-DENIED (100): Caller not authorized for this action
- ERR-PRODUCT-NOT-FOUND (101): Product does not exist
- ERR-DISTRIBUTION-LICENSE-NOT-FOUND (102): Distribution license does not exist
- ERR-LICENSE-TERM-EXPIRED (103): License has expired
- ERR-INVALID-PARAMETER (104): Invalid input parameters
- ERR-PAYMENT-INSUFFICIENT (105): Insufficient payment amount
- ERR-PRODUCT-ALREADY-LISTED (106): Product already registered
- ERR-LICENSE-ALREADY-ISSUED (107): License already exists
- ERR-PUBLISHER-NOT-CERTIFIED (108): Product certification required
- ERR-INVALID-TIER-CLASSIFICATION (109): Invalid tier level specified
- ERR-TRANSFER-FAILED (110): STX transfer failed
- ERR-INVALID-REVENUE-SHARE (111): Revenue share rate exceeds maximum
- ERR-AUDIT-FAILED (112): Audit process failed
- ERR-INVALID-PUBLISHER (113): Invalid publisher address

## Validation Rules

### Input Constraints
- Product name: 1-100 characters
- Product info: 1-500 characters
- Certification conditions: 1-300 characters
- Distribution terms: 1-200 characters
- Auditor name: 1-100 characters
- Revenue share rate: 0-10000 basis points (0-100%)
- License validity: 1-525600 blocks
- Certification period: 1-1051200 blocks

### Business Rules
- Only certified products can have distribution licenses
- Payment must meet or exceed base distribution fee
- Only distributors can report usage revenue
- Only developers or auditors can conduct audits
- Revenue share rate is set per product and locked in licenses
- Minimum audit interval: 144 blocks

## Usage Example

### Registering a Software Product

```clarity
(contract-call? .software-license-distribution register-software-product
  "Cloud Analytics Pro"
  "Enterprise analytics platform with real-time data processing"
  0xabcd...
  u3
  u10000000
  u1500)
```

### Creating a Distribution License

```clarity
(contract-call? .software-license-distribution request-distribution-license
  u1
  u262800
  "Exclusive distribution rights in EMEA region"
  u10000000)
```

### Reporting Usage Revenue

```clarity
(contract-call? .software-license-distribution report-usage-revenue
  u1
  u50000000)
```

## Security Considerations

- All financial transactions are atomic and use built-in STX transfer
- Certification prevents unauthorized product distribution
- Multiple authorization levels (admin, auditor, developer, distributor)
- Input validation on all user-provided data
- Protection against zero address transactions
- System pause capability for emergency situations
- Regular audit requirements for distribution compliance

## Deployment

Deploy this contract to the Stacks blockchain using Clarinet or the Stacks CLI. Ensure the deploying address is set as the SYSTEM-ADMIN for administrative functions.

## Use Cases

- Commercial software distribution management
- SaaS platform licensing
- Enterprise software deployment tracking
- Trial and freemium product distribution
- Revenue sharing automation
- Quality assurance certification
- Software compliance auditing
- Multi-tier product offerings

## Integration Guidelines

### For Software Developers
1. Register your software product with repository verification
2. Wait for QA auditor certification
3. Set base distribution fees and revenue share rates
4. Monitor distribution licenses and revenue reports
5. Conduct periodic audits of distributors

### For Software Distributors
1. Request distribution license for certified products
2. Pay required license fees
3. Report usage revenue regularly
4. Maintain compliance with audit requirements
5. Renew licenses before expiration

### For QA Auditors
1. Get certified as a QA auditor by system admin
2. Review and certify software products
3. Conduct periodic audits of distribution licenses
4. Report compliance issues
5. Update certification status as needed

## Revenue Share Calculation

Revenue share is calculated using basis points:
- Revenue Share Amount = (Usage Revenue × Revenue Share Rate) / 10000
- Example: $1000 revenue with 15% (1500 basis points) = $150 share