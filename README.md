
## Overview

The Food Donation Tracker enables organizations to tokenize food donations, track their lifecycle from source to recipient, and measure the impact of waste reduction efforts. Each donation receives a unique identifier and becomes part of an auditable chain of custody.

## Core Features

### Donation Management
- Register food donations with detailed metadata (type, quantity, expiration, nutritional value)
- Assign unique token IDs to track individual donations
- Record donor information and original source details
- Monitor donation status throughout the distribution pipeline

### Distribution Tracking
- Authorize and register distribution centers
- Transfer custody of donations between parties
- Update donation status as it moves through the system
- Record final delivery to recipients

### Impact Measurement
- Calculate total weight of food saved from waste
- Track number of meals provided through the system
- Monitor distribution efficiency across centers
- Generate statistical reports on waste reduction

### Reward Mechanism
- Allocate reward points to active donors based on contribution volume
- Track cumulative donation history per donor
- Incentivize continued participation through recognition
- Maintain transparent scoring system

## Smart Contract Architecture

The system uses a single Clarity smart contract that manages:
- Donation registration and metadata storage
- Distribution center authorization
- Custody transfer workflows
- Statistical aggregation and reporting
- Reward point allocation

## Data Structures

### Donations
Each donation contains:
- Unique identifier
- Donor principal address
- Food category and weight
- Nutritional information
- Expiration timestamp
- Current status (pending, distributed, delivered)
- Distribution center assignment
- Recipient information (when delivered)

### Distribution Centers
Authorized centers have:
- Principal address
- Active/inactive status
- Total donations processed
- Successful delivery count

### Donor Records
Active donors tracked with:
- Total donations made
- Cumulative weight contributed
- Reward points earned
- Registration timestamp

## Usage

### For Donors
1. Register donation with food details
2. Receive unique token ID
3. Earn reward points based on contribution
4. Track donation until final delivery

### For Distribution Centers
1. Get authorized by contract owner
2. Accept custody of pending donations
3. Update status during processing
4. Confirm final delivery to recipients

### For Administrators
1. Authorize distribution centers
2. Monitor system-wide statistics
3. Verify donation authenticity
4. Generate impact reports

## Technical Requirements

- Clarity smart contract language
- Clarinet development environment
- Stacks blockchain for deployment

## Getting Started

```bash
# Check contract syntax
clarinet check

# Run tests
clarinet test

# Open console for interaction
clarinet console
```

## Security Considerations

- Only authorized distribution centers can update donation status
- Donors cannot modify donations after registration
- Contract owner maintains control over center authorization
- All state changes are immutable and auditable

## Impact Goals

- Reduce food waste by creating accountability
- Ensure fair distribution through transparent tracking
- Incentivize donations through reward system
- Provide verifiable impact metrics for stakeholders
