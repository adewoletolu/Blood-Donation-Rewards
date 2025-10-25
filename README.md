# Blood Donation Rewards Smart Contract

A decentralized blood donation tracking and rewards system built on the Stacks blockchain using Clarity smart contracts.

## Overview

This smart contract incentivizes blood donation by rewarding donors with STX tokens while maintaining a transparent blood bank inventory system. It ensures proper tracking, verification, and fair distribution of rewards.

## Features

### Core Functionality
- **Donor Registration**: Register with your blood type (A+, A-, B+, B-, AB+, AB-, O+, O-)
- **Donation Tracking**: Record donations with location and timestamp
- **Automated Rewards**: Earn STX tokens for each donation
- **Blood Inventory**: Real-time tracking of blood bank supplies
- **Reward Claims**: Accumulated rewards can be claimed anytime

### Reward Structure
- **Base Reward**: 1 STX per donation
- **Rare Blood Bonus**: Additional 0.5 STX for AB- and O- blood types
- **Safety Interval**: Minimum 60 days between donations (approximately 5,184,000 blocks)

### Security Features
- Owner-only administrative controls
- Authorized donation center verification
- Donor verification system
- Contract pause mechanism for emergencies
- Minimum donation interval enforcement

## Constants

### Error Codes
- `u100` - Owner-only operation
- `u101` - Donor/record not found
- `u102` - Already exists
- `u103` - Invalid amount
- `u104` - Insufficient balance
- `u105` - Unauthorized action
- `u106` - Invalid blood type
- `u107` - Donation too soon

### Blood Types
- `u1` - A+, `u2` - A-, `u3` - B+, `u4` - B-
- `u5` - AB+, `u6` - AB-, `u7` - O+, `u8` - O-

## Public Functions

### For Donors

#### `register-donor (blood-type uint)`
Register as a new donor in the system.
- **Parameters**: `blood-type` (u1-u8)
- **Returns**: `(response bool uint)`
- **Requires**: Valid blood type, not already registered

#### `claim-rewards`
Claim accumulated STX rewards from donations.
- **Returns**: `(response uint uint)` - Amount claimed
- **Requires**: Positive reward balance

#### `update-donor-blood-type (new-blood-type uint)`
Update your registered blood type.
- **Parameters**: `new-blood-type` (u1-u8)
- **Returns**: `(response bool uint)`

### For Authorized Centers

#### `record-donation (donor principal, location string-ascii)`
Record a blood donation event.
- **Parameters**: 
  - `donor` - Principal address of donor
  - `location` - Donation center location (max 100 chars)
- **Returns**: `(response uint uint)` - Donation ID
- **Requires**: Authorized center, verified donor, valid interval

#### `use-blood-unit (blood-type uint)`
Mark a blood unit as used from inventory.
- **Parameters**: `blood-type` (u1-u8)
- **Returns**: `(response bool uint)`
- **Requires**: Authorized center, available inventory

### For Contract Owner

#### `verify-donor (donor principal)`
Verify a donor's identity and eligibility.
- **Parameters**: `donor` - Principal to verify
- **Returns**: `(response bool uint)`

#### `authorize-center (center principal)`
Add an authorized donation center.
- **Parameters**: `center` - Principal to authorize
- **Returns**: `(response bool uint)`

#### `revoke-center (center principal)`
Remove authorization from a center.
- **Parameters**: `center` - Principal to revoke
- **Returns**: `(response bool uint)`

#### `toggle-pause`
Pause or unpause contract operations.
- **Returns**: `(response bool uint)`

#### `fund-contract (amount uint)`
Add STX to contract for reward distribution.
- **Parameters**: `amount` - STX amount in microSTX
- **Returns**: `(response bool uint)`

## Read-Only Functions

#### `get-donor-info (donor principal)`
Retrieve donor's complete profile.

#### `get-donation-details (donation-id uint)`
Get details of a specific donation.

#### `get-blood-inventory (blood-type uint)`
Check available units of a blood type.

#### `get-total-donations`
Get total number of donations recorded.

#### `get-total-rewards`
Get total rewards distributed by the contract.

#### `calculate-reward (blood-type uint)`
Calculate reward amount for a blood type.

#### `can-donate (donor principal)`
Check if a donor is eligible to donate (60-day interval passed).

#### `is-authorized-center (center principal)`
Check if an address is an authorized center.

#### `is-contract-paused`
Check if contract operations are paused.

## Usage Workflow

### For Donors
1. Call `register-donor` with your blood type
2. Wait for contract owner to call `verify-donor` on your address
3. Visit an authorized donation center
4. Center calls `record-donation` after your donation
5. Call `claim-rewards` to receive your STX tokens
6. Wait 60 days before next donation

### For Donation Centers
1. Request authorization from contract owner
2. After authorization, record donations using `record-donation`
3. Track blood usage with `use-blood-unit`

### For Contract Owner
1. Deploy contract and fund it using `fund-contract`
2. Authorize trusted donation centers with `authorize-center`
3. Verify registered donors with `verify-donor`
4. Monitor operations and use `toggle-pause` if needed

## Data Structures

### Donor Profile
```clarity
{
    blood-type: uint,
    total-donations: uint,
    last-donation-block: uint,
    total-rewards-earned: uint,
    verified: bool
}
```

### Donation Record
```clarity
{
    donor: principal,
    blood-type: uint,
    donation-date: uint,
    reward-amount: uint,
    location: string-ascii
}
```

## Security Considerations

- Only verified donors can have donations recorded
- Only authorized centers can record donations
- 60-day minimum interval prevents abuse
- Contract can be paused in emergencies
- Owner controls critical operations
- Transparent reward calculations

## Testing Recommendations

1. Test donor registration with all blood types
2. Verify authorization and verification flows
3. Test donation interval enforcement
4. Confirm reward calculations for rare blood types
5. Test inventory management
6. Verify access control on protected functions
7. Test contract pause functionality
