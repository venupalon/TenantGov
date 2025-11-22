# TenantGov

A comprehensive Clarity smart contract for tenant governance on the Stacks blockchain. TenantGov enables democratic decision-making in residential buildings through voting mechanisms, dispute resolution systems, and multi-signature landlord-tenant coordination.

## Overview

TenantGov provides a decentralized platform for building management where tenants can participate in governance decisions, resolve disputes transparently, and coordinate with landlords on major building actions. The contract implements weighted voting, time-bound proposals, and multi-sig authorization for critical decisions.

## Features

### Tenant Management
- Self-registration with unit number assignment
- Admin-controlled tenant registration with custom voting power
- Tenant activation and deactivation controls
- Weighted voting power system

### Proposal System
- Create proposals with customizable approval thresholds
- Multiple proposal categories for organization
- Time-bound voting periods (approximately 1 week)
- Weighted voting based on tenant voting power
- Automatic proposal finalization after voting period

### Dispute Resolution
- Create disputes between tenants and landlords
- Categorized dispute types for better tracking
- Admin-controlled resolution process
- Complete dispute history with timestamps
- Resolution documentation and tracking

### Multi-Signature Coordination
- Multi-sig actions for major building decisions
- Configurable signature threshold
- Landlord-only signature authority
- Action execution after threshold is met
- Audit trail for all multi-sig actions

## Technical Specifications

**Blockchain:** Stacks
**Language:** Clarity
**Contract Version:** 1.0.0
**Clarity Version:** 3
**Voting Period:** 1008 blocks (~1 week)
**Default Multi-sig Threshold:** 2 signatures

### Contract Architecture

#### Data Structures

**Tenants Map**
```clarity
{
  registered-at: uint,
  unit-number: (string-ascii 20),
  is-active: bool,
  voting-power: uint
}
```

**Proposals Map**
```clarity
{
  proposer: principal,
  title: (string-utf8 100),
  description: (string-utf8 500),
  category: (string-ascii 20),
  created-at: uint,
  expires-at: uint,
  yes-votes: uint,
  no-votes: uint,
  is-active: bool,
  is-passed: bool,
  required-threshold: uint
}
```

**Disputes Map**
```clarity
{
  initiator: principal,
  respondent: principal,
  description: (string-utf8 500),
  category: (string-ascii 20),
  created-at: uint,
  is-resolved: bool,
  resolution: (optional (string-utf8 500)),
  resolved-by: (optional principal),
  resolved-at: (optional uint)
}
```

**Multi-sig Actions Map**
```clarity
{
  action-type: (string-ascii 30),
  description: (string-utf8 300),
  created-at: uint,
  created-by: principal,
  signatures-count: uint,
  is-executed: bool,
  data: (string-utf8 500)
}
```

### Error Codes

- `u100` - Owner only operation
- `u101` - Not authorized
- `u102` - Already registered
- `u103` - Not registered
- `u104` - Already voted
- `u105` - Proposal not found
- `u106` - Proposal closed
- `u107` - Invalid threshold
- `u108` - Dispute not found
- `u109` - Dispute already resolved
- `u110` - Insufficient signatures
- `u111` - Already signed
- `u112` - Invalid status

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js (v14 or higher)
- Stacks wallet for deployment

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd TenantGov
```

2. Navigate to the contract directory:
```bash
cd TenantGov_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify the contract:
```bash
clarinet check
```

5. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### Tenant Registration

**Self-Registration:**
```clarity
(contract-call? .TenantGov register-self-as-tenant "Unit-101")
```

**Admin Registration with Custom Voting Power:**
```clarity
(contract-call? .TenantGov register-tenant "Unit-202" u2)
```

### Creating a Proposal

```clarity
(contract-call? .TenantGov create-proposal
  u"Roof Repair Approval"
  u"Proposal to approve $50,000 roof repair with ABC Contractors"
  "maintenance"
  u60  ;; Requires 60% approval
)
```

### Voting on a Proposal

```clarity
;; Vote yes on proposal #0
(contract-call? .TenantGov vote-on-proposal u0 true)

;; Vote no on proposal #0
(contract-call? .TenantGov vote-on-proposal u0 false)
```

### Finalizing a Proposal

```clarity
;; After voting period expires
(contract-call? .TenantGov finalize-proposal u0)
```

### Creating a Dispute

```clarity
(contract-call? .TenantGov create-dispute
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7  ;; Respondent
  u"Noise complaint from Unit 302 occurring after 10 PM"
  "noise"
)
```

### Resolving a Dispute (Admin Only)

```clarity
(contract-call? .TenantGov resolve-dispute
  u0
  u"Mediation completed. Tenant agreed to reduce noise after 9 PM"
)
```

### Multi-Signature Actions

**Creating a Multi-sig Action:**
```clarity
(contract-call? .TenantGov create-multisig-action
  "capital-improvement"
  u"Installation of new HVAC system"
  u"Contractor: XYZ HVAC, Cost: $100,000, Timeline: 6 weeks"
)
```

**Signing a Multi-sig Action (Landlord Only):**
```clarity
(contract-call? .TenantGov sign-multisig-action u0)
```

**Executing After Threshold Met:**
```clarity
(contract-call? .TenantGov execute-multisig-action u0)
```

### Reading Contract Data

**Get Tenant Information:**
```clarity
(contract-call? .TenantGov get-tenant 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

**Get Proposal Details:**
```clarity
(contract-call? .TenantGov get-proposal u0)
```

**Check if Voted:**
```clarity
(contract-call? .TenantGov has-voted u0 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

**Get Total Tenants:**
```clarity
(contract-call? .TenantGov get-total-tenants)
```

## Contract Functions Documentation

### Public Functions

#### Tenant Management

**`register-tenant`**
- **Access:** Owner only
- **Parameters:** `unit-number (string-ascii 20)`, `voting-power (uint)`
- **Description:** Register a tenant with custom voting power
- **Returns:** `(ok true)` on success

**`register-self-as-tenant`**
- **Access:** Public
- **Parameters:** `unit-number (string-ascii 20)`
- **Description:** Self-register as a tenant with default voting power (1)
- **Returns:** `(ok true)` on success

**`deactivate-tenant`**
- **Access:** Owner only
- **Parameters:** `tenant (principal)`
- **Description:** Deactivate a tenant (removes voting rights)
- **Returns:** `(ok true)` on success

#### Landlord Management

**`register-landlord`**
- **Access:** Owner only
- **Parameters:** `landlord (principal)`
- **Description:** Register a landlord for multi-sig actions
- **Returns:** `(ok true)` on success

**`deactivate-landlord`**
- **Access:** Owner only
- **Parameters:** `landlord (principal)`
- **Description:** Deactivate a landlord
- **Returns:** `(ok true)` on success

#### Proposal Management

**`create-proposal`**
- **Access:** Active tenants only
- **Parameters:** `title (string-utf8 100)`, `description (string-utf8 500)`, `category (string-ascii 20)`, `required-threshold (uint)`
- **Description:** Create a new proposal for tenant voting
- **Returns:** `(ok proposal-id)` with the new proposal ID
- **Constraints:** Threshold must be between 1-100

**`vote-on-proposal`**
- **Access:** Active tenants only
- **Parameters:** `proposal-id (uint)`, `vote-yes (bool)`
- **Description:** Cast a vote on an active proposal
- **Returns:** `(ok true)` on success
- **Constraints:** Can only vote once per proposal, proposal must be active

**`finalize-proposal`**
- **Access:** Public
- **Parameters:** `proposal-id (uint)`
- **Description:** Finalize proposal after voting period expires
- **Returns:** `(ok bool)` indicating if proposal passed
- **Constraints:** Can only finalize after voting period ends

#### Dispute Resolution

**`create-dispute`**
- **Access:** Tenants and landlords
- **Parameters:** `respondent (principal)`, `description (string-utf8 500)`, `category (string-ascii 20)`
- **Description:** Create a new dispute
- **Returns:** `(ok dispute-id)` with the new dispute ID

**`resolve-dispute`**
- **Access:** Owner only
- **Parameters:** `dispute-id (uint)`, `resolution (string-utf8 500)`
- **Description:** Resolve an existing dispute
- **Returns:** `(ok true)` on success

#### Multi-Signature Coordination

**`set-multisig-threshold`**
- **Access:** Owner only
- **Parameters:** `new-threshold (uint)`
- **Description:** Set required signatures for multi-sig actions
- **Returns:** `(ok true)` on success

**`create-multisig-action`**
- **Access:** Tenants and landlords
- **Parameters:** `action-type (string-ascii 30)`, `description (string-utf8 300)`, `data (string-utf8 500)`
- **Description:** Create a new multi-sig action
- **Returns:** `(ok action-id)` with the new action ID

**`sign-multisig-action`**
- **Access:** Active landlords only
- **Parameters:** `action-id (uint)`
- **Description:** Sign a multi-sig action
- **Returns:** `(ok true)` on success
- **Constraints:** Can only sign once per action

**`execute-multisig-action`**
- **Access:** Public
- **Parameters:** `action-id (uint)`
- **Description:** Execute a multi-sig action after threshold is met
- **Returns:** `(ok true)` on success
- **Constraints:** Must have sufficient signatures

### Read-Only Functions

- **`get-tenant`** - Retrieve tenant information
- **`get-landlord`** - Retrieve landlord information
- **`get-proposal`** - Retrieve proposal details
- **`get-vote`** - Retrieve vote information for a specific voter
- **`get-dispute`** - Retrieve dispute details
- **`get-multisig-action`** - Retrieve multi-sig action details
- **`get-multisig-signature`** - Check if a principal signed an action
- **`get-total-tenants`** - Get total registered tenants
- **`get-multisig-threshold`** - Get current signature threshold
- **`get-proposal-nonce`** - Get next proposal ID
- **`get-dispute-nonce`** - Get next dispute ID
- **`has-voted`** - Check if a principal voted on a proposal
- **`is-tenant-active`** - Check if a tenant is active
- **`is-landlord-active`** - Check if a landlord is active

## Deployment Guide

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

3. Verify deployment:
```bash
clarinet console --testnet
```

### Mainnet Deployment

1. Configure mainnet settings in `settings/Mainnet.toml`

2. Update deployment plan:
```bash
clarinet deployments generate --mainnet
```

3. Review the deployment plan carefully

4. Deploy to mainnet:
```bash
clarinet deployments apply --mainnet
```

5. Verify contract on Stacks Explorer

### Post-Deployment Setup

1. Register initial landlords:
```clarity
(contract-call? .TenantGov register-landlord '<landlord-principal>)
```

2. Set multi-sig threshold:
```clarity
(contract-call? .TenantGov set-multisig-threshold u3)
```

3. Register initial tenants or enable self-registration

## Security Considerations

### Access Controls

- **Owner Privileges:** The contract owner can register tenants/landlords, deactivate users, and resolve disputes. Consider implementing a DAO or multi-sig wallet as the owner.
- **Tenant Rights:** Only active tenants can create proposals and vote
- **Landlord Rights:** Only active landlords can sign multi-sig actions
- **Vote Immutability:** Once cast, votes cannot be changed

### Governance Best Practices

1. **Voting Power:** Be cautious when assigning voting power. Default is 1 per tenant to ensure fairness
2. **Proposal Thresholds:** Set realistic approval thresholds (suggested: 50-75%)
3. **Dispute Resolution:** Owner should be a neutral party or multi-sig for fairness
4. **Multi-sig Threshold:** Set appropriate thresholds based on landlord count (suggested: majority)

### Known Limitations

- Voting period is fixed at 1008 blocks (~1 week)
- Proposals cannot be cancelled once created
- Disputes can only be resolved by contract owner
- No built-in fund management for proposal execution
- Multi-sig actions track signatures but don't enforce actual execution logic

### Upgrade Considerations

This contract does not include upgrade mechanisms. For production use, consider:
- Deploying behind a proxy contract for upgradeability
- Implementing time-locks for critical functions
- Adding emergency pause functionality
- Creating a migration path for tenant/landlord data

### Audit Status

This contract has not been professionally audited. A third-party security audit is strongly recommended before mainnet deployment with real assets.

## License

This project is available for use under standard open-source licensing terms. Review the LICENSE file for specific details.

## Support and Contributions

For issues, questions, or contributions, please refer to the project repository's issue tracker and contribution guidelines.

## Additional Resources

- [Clarity Language Reference](https://docs.stacks.co/clarity/)
- [Stacks Documentation](https://docs.stacks.co/)
- [Clarinet Documentation](https://github.com/hirosystems/clarinet)
- [Stacks Explorer](https://explorer.stacks.co/)
