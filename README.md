# PowerCell

A Clarity smart contract for tokenizing battery lifecycle data on the Stacks blockchain. PowerCell tracks manufacturing origin, usage metrics, and recycling data to enable environmental derivatives trading and carbon credit calculations.

## Overview

PowerCell provides a comprehensive on-chain solution for battery lifecycle management, creating transparent and immutable records from manufacturing through recycling. The contract enables environmental accountability by tracking carbon footprints, calculating recycling benefits, and issuing carbon credits based on verified recycling data.

## Features

- **Battery Registration**: Authorized manufacturers can register batteries with detailed manufacturing data
- **Lifecycle Tracking**: Complete status tracking from manufacturing through recycling
- **Performance Metrics**: Track battery health, charge cycles, and energy delivery over time
- **Ownership Management**: Transfer batteries through deployment and recycling phases
- **Recycling Verification**: Authorized recyclers process end-of-life batteries and report material recovery
- **Carbon Credit System**: Automatic calculation and distribution of environmental credits based on recycling performance
- **Authorization Controls**: Role-based access for manufacturers and recyclers
- **Environmental Derivatives**: On-chain data enables trading of battery-backed environmental credits

## Technical Specifications

### Blockchain Platform
- **Network**: Stacks
- **Language**: Clarity
- **Clarity Version**: 3
- **Epoch**: Latest

### Battery Lifecycle States

1. **Manufactured** (status: 1) - Initial state after registration
2. **Deployed** (status: 2) - Battery deployed to end user
3. **In-Use** (status: 3) - Active usage with health > 20%
4. **Retired** (status: 4) - Battery health <= 20%
5. **Recycling** (status: 5) - Submitted to authorized recycler
6. **Recycled** (status: 6) - Recycling completed

### Data Structures

**Battery Core Data**
- Manufacturer identity and authorization
- Manufacturing date and location
- Chemistry type and capacity (kWh)
- Current ownership and status
- Carbon footprint (CO2 equivalent in grams)

**Performance Metrics**
- Total charge cycles
- Current health percentage (0-100)
- Total energy delivered (kWh)
- Deployment date
- Last update timestamp

**Recycling Data**
- Recycling facility identity
- Materials recovered (up to 10 material types with recovery percentages)
- Environmental credits earned
- Recycling location and date

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- [Node.js](https://nodejs.org/) (v14 or higher)
- [Stacks CLI](https://docs.stacks.co/docs/write-smart-contracts/cli-wallet-quickstart)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd PowerCell
```

2. Navigate to the contract directory:
```bash
cd PowerCell_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify contract syntax:
```bash
clarinet check
```

5. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### Authorize a Manufacturer

Only the contract owner can authorize manufacturers:

```clarity
(contract-call? .PowerCell authorize-manufacturer
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7
  "Tesla Battery Manufacturing")
```

### Register a New Battery

Authorized manufacturers can register batteries:

```clarity
(contract-call? .PowerCell register-battery
  "Gigafactory Berlin, Germany"  ;; manufacture-location
  "LFP"                          ;; chemistry-type
  u75000                         ;; capacity-kwh (75 kWh)
  u5000000)                      ;; carbon-footprint (5000kg CO2)
```

### Deploy Battery to Customer

Transfer battery ownership to end user:

```clarity
(contract-call? .PowerCell deploy-battery
  u1                                        ;; battery-id
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7) ;; new-owner
```

### Update Battery Metrics

Battery owner updates performance data:

```clarity
(contract-call? .PowerCell update-metrics
  u1      ;; battery-id
  u450    ;; total-cycles
  u87     ;; current-health (87%)
  u33750) ;; energy-delivered (33,750 kWh)
```

### Submit for Recycling

Battery owner submits to authorized recycler:

```clarity
(contract-call? .PowerCell submit-for-recycling
  u1                                        ;; battery-id
  'SP3FBR2AGK5H9QBDH3EEN6DF8EK8JY7RX8QJ5SVTE) ;; recycler
```

### Complete Recycling Process

Authorized recycler completes recycling and reports recovery:

```clarity
(contract-call? .PowerCell complete-recycling
  u1                           ;; battery-id
  "RecycleWorks Texas, USA"   ;; recycling-location
  (list
    { material: "Lithium", percentage: u95 }
    { material: "Cobalt", percentage: u92 }
    { material: "Nickel", percentage: u88 }
    { material: "Aluminum", percentage: u97 }))
```

### Query Battery Information

```clarity
;; Get complete battery data
(contract-call? .PowerCell get-battery u1)

;; Get performance metrics
(contract-call? .PowerCell get-battery-metrics u1)

;; Get recycling data
(contract-call? .PowerCell get-recycling-data u1)

;; Get lifecycle summary
(contract-call? .PowerCell get-lifecycle-summary u1)

;; Check carbon credits
(contract-call? .PowerCell get-carbon-credits
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

## Contract Functions Documentation

### Public Functions

#### Administrative Functions

**authorize-manufacturer**
- **Parameters**: `manufacturer` (principal), `name` (string-ascii 100)
- **Access**: Contract owner only
- **Description**: Authorizes a manufacturer to register batteries
- **Returns**: `(ok true)` on success

**authorize-recycler**
- **Parameters**: `recycler` (principal), `name` (string-ascii 100)
- **Access**: Contract owner only
- **Description**: Authorizes a recycling facility
- **Returns**: `(ok true)` on success

**set-recycling-reward-rate**
- **Parameters**: `new-rate` (uint)
- **Access**: Contract owner only
- **Description**: Updates the base recycling reward rate
- **Returns**: `(ok true)` on success

#### Manufacturer Functions

**register-battery**
- **Parameters**:
  - `manufacture-location` (string-ascii 100)
  - `chemistry-type` (string-ascii 50)
  - `capacity-kwh` (uint)
  - `carbon-footprint` (uint)
- **Access**: Authorized manufacturers only
- **Description**: Registers a new battery with manufacturing data
- **Returns**: `(ok battery-id)` with the new battery ID

**deploy-battery**
- **Parameters**: `battery-id` (uint), `new-owner` (principal)
- **Access**: Current battery owner
- **Description**: Deploys battery to customer, transferring ownership
- **Returns**: `(ok true)` on success
- **Constraints**: Battery must be in manufactured status

#### Owner Functions

**update-metrics**
- **Parameters**:
  - `battery-id` (uint)
  - `cycles` (uint)
  - `health` (uint, 0-100)
  - `energy-delivered` (uint)
- **Access**: Battery owner
- **Description**: Updates battery performance metrics and adjusts status based on health
- **Returns**: `(ok true)` on success
- **Constraints**: Health must be 0-100

**submit-for-recycling**
- **Parameters**: `battery-id` (uint), `recycler` (principal)
- **Access**: Battery owner
- **Description**: Submits battery to authorized recycler and transfers ownership
- **Returns**: `(ok true)` on success

#### Recycler Functions

**complete-recycling**
- **Parameters**:
  - `battery-id` (uint)
  - `recycling-location` (string-ascii 100)
  - `materials-recovered` (list of material/percentage pairs)
- **Access**: Authorized recycler (battery owner)
- **Description**: Completes recycling, records recovery data, and awards carbon credits to manufacturer
- **Returns**: `(ok environmental-credit)` with credits awarded
- **Constraints**: Battery must be in recycling status

**award-carbon-credits**
- **Parameters**: `recipient` (principal), `credits` (uint)
- **Access**: Public
- **Description**: Awards carbon credits to a recipient
- **Returns**: `(ok true)` on success

### Read-Only Functions

**get-battery**
- **Parameters**: `battery-id` (uint)
- **Returns**: Battery core data or none

**get-battery-metrics**
- **Parameters**: `battery-id` (uint)
- **Returns**: Battery performance metrics or none

**get-recycling-data**
- **Parameters**: `battery-id` (uint)
- **Returns**: Recycling information or none

**get-carbon-credits**
- **Parameters**: `owner` (principal)
- **Returns**: Total carbon credits for owner

**get-battery-count**
- **Returns**: Total number of registered batteries

**get-recycling-reward-rate**
- **Returns**: Current recycling reward rate

**is-authorized-manufacturer**
- **Parameters**: `manufacturer` (principal)
- **Returns**: Boolean authorization status

**is-authorized-recycler**
- **Parameters**: `recycler` (principal)
- **Returns**: Boolean authorization status

**get-lifecycle-summary**
- **Parameters**: `battery-id` (uint)
- **Returns**: Combined battery data, metrics, and recycling info

## Deployment Guide

### Local Development (Devnet)

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy contract:
```clarity
(contract-call? .PowerCell authorize-manufacturer tx-sender "Test Manufacturer")
```

### Testnet Deployment

1. Configure testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deploy --testnet
```

3. Verify deployment on [Stacks Explorer](https://explorer.stacks.co/?chain=testnet)

### Mainnet Deployment

1. Review and test thoroughly on testnet

2. Configure mainnet settings in `settings/Mainnet.toml`

3. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

4. Verify contract on [Stacks Explorer](https://explorer.stacks.co/)

## Security Notes

### Access Control

- **Contract Owner**: Has exclusive rights to authorize manufacturers and recyclers, and adjust reward rates
- **Manufacturers**: Can only register batteries after authorization
- **Recyclers**: Can only complete recycling after authorization and receiving battery ownership
- **Battery Owners**: Can update metrics and submit for recycling

### Important Considerations

1. **Authorization Required**: All manufacturers and recyclers must be explicitly authorized by the contract owner before participating

2. **Ownership Verification**: All state-changing operations verify caller is the current battery owner or has appropriate authorization

3. **Status Constraints**: Battery lifecycle transitions are enforced (e.g., cannot recycle a manufactured battery directly)

4. **Data Validation**: Input validation ensures health percentages are valid (0-100) and capacity values are positive

5. **Immutable Records**: Once data is written on-chain, it cannot be deleted, only updated through authorized state transitions

6. **Carbon Credit Calculation**: Environmental credits are automatically calculated based on battery capacity and material recovery rates

### Best Practices

- Always verify manufacturer/recycler authorization before attempting operations
- Monitor battery health regularly and update metrics to maintain accurate lifecycle tracking
- Ensure proper handoff procedures when transferring battery ownership
- Validate recycling data accuracy before submission as it affects carbon credit calculations
- Keep private keys secure as they control battery ownership and valuable carbon credits

### Known Limitations

- Maximum 10 material types can be recorded per recycling event
- String fields have fixed maximum lengths (manufacture-location: 100 chars, chemistry-type: 50 chars, material names: 20 chars)
- Battery status transitions are one-way and cannot be reversed
- Carbon credits are awarded to the original manufacturer, not subsequent owners

## Environmental Impact

PowerCell enables transparent tracking of battery lifecycle environmental impact:

- **Carbon Footprint Tracking**: Records manufacturing emissions for accountability
- **Recycling Verification**: Provides verifiable proof of material recovery
- **Carbon Credit Generation**: Rewards manufacturers for recyclable battery design
- **Environmental Derivatives**: Creates data foundation for green finance instruments
- **Supply Chain Transparency**: Tracks batteries from factory to recycling facility

## License

This project is licensed under the terms specified in the repository.

## Contributing

Contributions are welcome. Please ensure all changes include appropriate tests and documentation updates.

## Support

For issues, questions, or contributions, please open an issue in the repository.
