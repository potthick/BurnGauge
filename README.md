# BurnGauge

A Clarity smart contract for the Stacks blockchain that tokenizes fuel quality and origin data, providing on-chain verification for environmental compliance and performance metrics.

## Overview

BurnGauge enables transparent, immutable recording and verification of fuel batch data, including quality metrics, origin information, and environmental compliance status. The contract serves as a decentralized registry for fuel certification, allowing authorized verifiers to record fuel properties and track compliance over time.

## Features

- **Fuel Batch Registration**: Record comprehensive fuel data including batch number, origin, fuel type, and production date
- **Quality Metrics**: Track octane rating, sulfur content, and carbon intensity for each fuel batch
- **Performance Metrics**: Store energy density, combustion efficiency, and emissions ratings
- **Compliance Verification**: Automated compliance checks based on environmental standards (ultra-low sulfur diesel, low carbon intensity)
- **Compliance History**: Maintain a complete audit trail of compliance checks and inspections
- **Batch Tracking**: Lookup fuel records by unique fuel ID or batch number
- **Access Control**: Role-based authorization system for verifiers and inspectors
- **Batch Management**: Deactivate fuel batches for recalls or expiration

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity 3
- **Contract Name**: BurnGauge
- **Version**: 1.0.0

### Environmental Compliance Standards

The contract enforces the following compliance criteria:
- **Sulfur Content**: Maximum 15 ppm (ultra-low sulfur diesel standard)
- **Carbon Intensity**: Maximum 100 grams CO2e per MJ (low carbon intensity threshold)

### Data Validation

- Octane Rating: 0-200 range
- Sulfur Content: Maximum 10,000 ppm
- Energy Density: 0-50 MJ/L
- Combustion Efficiency: 0-100%

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity smart contract development tool
- [Node.js](https://nodejs.org/) (v16 or higher) - For running tests
- [npm](https://www.npmjs.com/) - Package manager

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd BurnGauge
```

2. Navigate to the contract directory:
```bash
cd BurnGauge_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify the contract:
```bash
clarinet check
```

## Usage Examples

### Register a Fuel Batch

```clarity
(contract-call? .BurnGauge register-fuel-batch
    "BATCH-2024-001"              ;; batch-number
    "Texas Refinery A"            ;; origin
    "Ultra-Low Sulfur Diesel"     ;; fuel-type
    u50                           ;; octane-rating
    u10                           ;; sulfur-content (ppm)
    u85                           ;; carbon-intensity (g CO2e/MJ)
    u1700000000                   ;; production-date (Unix timestamp)
    (some "ipfs://Qm...")         ;; metadata-uri
)
```

### Add Performance Metrics

```clarity
(contract-call? .BurnGauge add-performance-metrics
    u1                            ;; fuel-id
    u35                           ;; energy-density (MJ/L)
    u95                           ;; combustion-efficiency (%)
    "ULTRA-LOW"                   ;; emissions-rating
    u1700000000                   ;; test-date
)
```

### Add Compliance Check

```clarity
(contract-call? .BurnGauge add-compliance-check
    u1                            ;; fuel-id
    u1700000000                   ;; check-date
    true                          ;; passed
    "All standards met"           ;; notes
)
```

### Query Fuel Record

```clarity
;; By fuel ID
(contract-call? .BurnGauge get-fuel-record u1)

;; By batch number
(contract-call? .BurnGauge get-fuel-by-batch "BATCH-2024-001")
```

### Check Compliance Status

```clarity
(contract-call? .BurnGauge is-fuel-compliant u1)
```

## Contract Functions

### Public Functions

#### register-fuel-batch
Registers a new fuel batch with quality and origin data.

**Parameters:**
- `batch-number` (string-ascii 64): Unique batch identifier
- `origin` (string-ascii 128): Production location or refinery
- `fuel-type` (string-ascii 32): Type of fuel (e.g., diesel, gasoline)
- `octane-rating` (uint): Octane rating value
- `sulfur-content` (uint): Sulfur content in parts per million
- `carbon-intensity` (uint): Carbon intensity in grams CO2e per MJ
- `production-date` (uint): Production date as Unix timestamp
- `metadata-uri` (optional string-ascii 256): URI to additional metadata

**Returns:** `(response uint uint)` - Fuel ID on success

**Access:** Authorized verifiers only

#### add-performance-metrics
Adds performance metrics to an existing fuel batch.

**Parameters:**
- `fuel-id` (uint): Fuel batch identifier
- `energy-density` (uint): Energy density in MJ/L
- `combustion-efficiency` (uint): Efficiency percentage (0-100)
- `emissions-rating` (string-ascii 16): Emissions classification
- `test-date` (uint): Testing date as Unix timestamp

**Returns:** `(response bool uint)` - true on success

**Access:** Authorized verifiers only

#### add-compliance-check
Records a compliance inspection for a fuel batch.

**Parameters:**
- `fuel-id` (uint): Fuel batch identifier
- `check-date` (uint): Inspection date as Unix timestamp
- `passed` (bool): Whether the inspection passed
- `notes` (string-ascii 256): Inspector notes

**Returns:** `(response uint uint)` - Check number on success

**Access:** Authorized verifiers only

#### deactivate-fuel-batch
Deactivates a fuel batch (e.g., for recalls or expiration).

**Parameters:**
- `fuel-id` (uint): Fuel batch identifier

**Returns:** `(response bool uint)` - true on success

**Access:** Original certifier or contract owner only

#### add-verifier
Adds a principal to the authorized verifiers list.

**Parameters:**
- `verifier` (principal): Principal to authorize

**Returns:** `(response bool uint)` - true on success

**Access:** Contract owner only

#### remove-verifier
Removes a principal from the authorized verifiers list.

**Parameters:**
- `verifier` (principal): Principal to remove

**Returns:** `(response bool uint)` - true on success

**Access:** Contract owner only

### Read-Only Functions

#### get-fuel-record
Retrieves complete fuel record by ID.

**Parameters:** `fuel-id` (uint)

**Returns:** Optional fuel record data

#### get-fuel-by-batch
Retrieves fuel record by batch number.

**Parameters:** `batch-number` (string-ascii 64)

**Returns:** Optional fuel record data

#### get-performance-metrics
Retrieves performance metrics for a fuel batch.

**Parameters:** `fuel-id` (uint)

**Returns:** Optional performance metrics data

#### get-compliance-check
Retrieves a specific compliance check record.

**Parameters:**
- `fuel-id` (uint)
- `check-number` (uint)

**Returns:** Optional compliance check data

#### get-compliance-check-count
Returns the total number of compliance checks for a fuel batch.

**Parameters:** `fuel-id` (uint)

**Returns:** Count structure with check count

#### get-next-fuel-id
Returns the next fuel ID to be assigned.

**Returns:** uint

#### is-authorized-verifier
Checks if a principal is an authorized verifier.

**Parameters:** `verifier` (principal)

**Returns:** bool

#### get-authorized-verifiers
Returns the list of all authorized verifiers.

**Returns:** List of principals (max 50)

#### get-contract-owner
Returns the contract owner principal.

**Returns:** principal

#### is-fuel-compliant
Checks if a fuel batch meets compliance standards.

**Parameters:** `fuel-id` (uint)

**Returns:** `(response bool uint)`

#### is-fuel-active
Checks if a fuel batch is currently active.

**Parameters:** `fuel-id` (uint)

**Returns:** `(response bool uint)`

## Testing

Run the test suite using Vitest:

```bash
cd BurnGauge_contract
npm test
```

Run tests with coverage and cost analysis:

```bash
npm run test:report
```

Run tests in watch mode:

```bash
npm run test:watch
```

## Deployment

### Deploy to Devnet

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy the contract in the console environment for testing.

### Deploy to Testnet

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deployments apply --testnet
```

### Deploy to Mainnet

1. Configure your mainnet settings in `settings/Mainnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deployments apply --mainnet
```

Note: Ensure you have sufficient STX in your deployment wallet and thoroughly test on devnet/testnet before mainnet deployment.

## Error Codes

- `u100` - `err-owner-only`: Operation restricted to contract owner
- `u101` - `err-not-found`: Fuel record not found
- `u102` - `err-already-exists`: Batch number already registered
- `u103` - `err-invalid-data`: Invalid parameter values
- `u104` - `err-unauthorized`: Caller not authorized for this operation
- `u105` - `err-inactive-record`: Fuel batch has been deactivated

## Security Considerations

1. **Access Control**: Only authorized verifiers can register fuel batches and add metrics. Implement a robust verifier vetting process.

2. **Data Immutability**: Once recorded, fuel data cannot be modified, only supplemented with additional checks or deactivated. Ensure accuracy before registration.

3. **Verifier Limit**: The contract supports up to 50 authorized verifiers. Plan your authorization strategy accordingly.

4. **Input Validation**: All inputs are validated against reasonable ranges, but ensure off-chain validation as well.

5. **Deactivation Rights**: Only the original certifier or contract owner can deactivate a batch. Establish clear governance policies.

6. **Timestamp Trust**: The contract relies on block timestamps and user-provided dates. Consider implementing additional time validation mechanisms.

7. **Metadata URIs**: If using external metadata storage (IPFS, Arweave), ensure data availability and integrity.

## Use Cases

- **Regulatory Compliance**: Demonstrate fuel meets environmental standards for regulatory reporting
- **Supply Chain Transparency**: Track fuel origin and quality throughout the distribution chain
- **Carbon Credit Programs**: Verify low-carbon fuel for emissions reduction credits
- **Quality Assurance**: Maintain immutable records of fuel testing and certification
- **Consumer Trust**: Provide end-users with verifiable fuel quality information
- **Fleet Management**: Enable commercial fleets to verify fuel specifications
- **Emissions Trading**: Support fuel-based emissions trading schemes

## License

ISC

## Contributing

Contributions are welcome. Please ensure all tests pass and maintain code quality standards before submitting pull requests.

## Support

For issues, questions, or contributions, please open an issue in the repository.
