# Solar Collective

A decentralized platform for community-funded renewable energy installations built on the Stacks blockchain using Clarity smart contracts.

## Overview

Solar Collective enables communities to collectively fund solar and renewable energy projects. Project creators can propose installations, community members can contribute STX tokens to fund them, and backers receive rewards based on the energy output once projects become operational.

## Features

- **Decentralized Funding**: Community members pool STX tokens to fund solar installations
- **Transparent Tracking**: All contributions and project details are recorded on-chain
- **Reward Distribution**: Backers receive proportional rewards based on their contribution and project energy output
- **Project Lifecycle Management**: Projects progress from active funding to operational status
- **Fair Allocation**: Rewards are calculated based on contribution percentage

## Smart Contract Functions

### Public Functions

#### `create-project`
Create a new renewable energy project for community funding.

**Parameters:**
- `title` (string-utf8 256): Project name
- `description` (string-utf8 1024): Detailed project description
- `location` (string-utf8 256): Installation location
- `target-amount` (uint): Funding goal in micro-STX
- `completion-target` (uint): Block height deadline for project completion

**Returns:** Project ID

**Example:**
```clarity
(contract-call? .solar-collective create-project 
  u"Community Solar Farm" 
  u"50kW solar installation for neighborhood power" 
  u"Lagos, Nigeria"
  u100000000
  u150000)
```

#### `back-project`
Contribute STX tokens to fund a project.

**Parameters:**
- `project-id` (uint): ID of the project to back
- `amount` (uint): Amount of STX to contribute (in micro-STX)

**Returns:** Boolean success indicator

**Example:**
```clarity
(contract-call? .solar-collective back-project u1 u1000000)
```

#### `complete-project`
Mark a project as operational (owner only).

**Parameters:**
- `project-id` (uint): ID of the project
- `energy-output` (uint): Expected annual energy output in kWh

**Returns:** Boolean success indicator

**Requirements:**
- Must be called by project owner
- Project must have reached funding target
- Project must be in "active" status

#### `distribute-rewards`
Enable reward distribution for project backers (owner only).

**Parameters:**
- `project-id` (uint): ID of the project

**Returns:** Boolean success indicator

**Requirements:**
- Must be called by project owner
- Project must be operational
- Distribution must not have started yet

### Read-Only Functions

#### `get-project`
Retrieve complete project details.

**Parameters:**
- `project-id` (uint): ID of the project

**Returns:** Project data map or none

#### `get-backer-amount`
Check a specific backer's contribution to a project.

**Parameters:**
- `project-id` (uint): ID of the project
- `backer` (principal): Address of the backer

**Returns:** Backer data (amount contributed and block height) or none

#### `get-platform-stats`
View overall platform statistics.

**Returns:** Map with total projects and total funds raised

#### `is-project-funded`
Check if a project has reached its funding target.

**Parameters:**
- `project-id` (uint): ID of the project

**Returns:** Boolean indicating funding status

#### `calculate-reward-share`
Calculate a backer's proportional reward from energy output.

**Parameters:**
- `project-id` (uint): ID of the project
- `backer` (principal): Address of the backer

**Returns:** Calculated reward tokens based on contribution percentage

## Project Lifecycle

1. **Creation**: Project owner creates a project with funding target and deadline
2. **Funding**: Community members back the project with STX contributions
3. **Completion**: Once funded, the owner completes installation and marks it operational
4. **Rewards**: Owner enables distribution, backers can claim proportional rewards

## Project Status

- `active`: Project is open for funding
- `operational`: Project is complete and generating energy

## Error Codes

- `u1` - ERR-UNAUTHORIZED: Caller lacks permission
- `u2` - ERR-INVALID-AMOUNT: Invalid amount specified
- `u3` - ERR-PROJECT-NOT-FOUND: Project doesn't exist
- `u4` - ERR-PROJECT-CLOSED: Project no longer accepting contributions
- `u5` - ERR-INSUFFICIENT-FUNDS: Project hasn't reached funding target
- `u6` - ERR-ALREADY-BACKED: (Reserved for future use)
- `u7` - ERR-INVALID-STATUS: Operation not allowed in current project status

## Data Structures

### Projects Map
Stores core project information including owner, funding details, status, and energy output.

### Project Backers Map
Tracks individual contributions from each backer to each project.

### Project Rewards Map
Manages reward distribution settings per project.

## Deployment

1. Deploy the contract to Stacks blockchain
2. Contract deployer becomes the CONTRACT-OWNER
3. Users can immediately start creating and backing projects

## Usage Example

```clarity
;; 1. Create a project
(contract-call? .solar-collective create-project 
  u"Rooftop Solar Array"
  u"Install 20kW solar panels on community center roof"
  u"Downtown District"
  u50000000
  u100000)

;; 2. Back the project (as a community member)
(contract-call? .solar-collective back-project u1 u5000000)

;; 3. Complete the project (as owner after funding reached)
(contract-call? .solar-collective complete-project u1 u25000)

;; 4. Enable rewards (as owner)
(contract-call? .solar-collective distribute-rewards u1)

;; 5. Check your reward share
(contract-call? .solar-collective calculate-reward-share u1 tx-sender)
```

## Security Considerations

- Only project owners can complete projects and enable rewards
- STX contributions are transferred to the contract and held securely
- All amounts must be greater than zero
- Projects cannot be backed once they reach their target or change status
- Reward distribution can only be initiated once

## Future Enhancements

- Refund mechanism if projects don't reach funding target
- Time-based automatic project expiration
- Multiple reward distribution rounds
- Energy output verification oracle integration
- NFT certificates for backers
- Governance for platform parameters

## License

This smart contract is provided as-is for community use in renewable energy initiatives.

## Contributing

Community contributions are welcome to enhance the platform's capabilities and security.

## Support

For questions or issues, please open an issue in the project repository.