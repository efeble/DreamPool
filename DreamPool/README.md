# DreamPool 🌟

A decentralized crowdfunding platform built on Stacks blockchain that enables community members to pool resources and fund shared dreams.

## Overview

DreamPool is a smart contract that facilitates community-driven funding campaigns. Dreamers can propose their visions with funding goals and deadlines, while supporters can back dreams they believe in. If a dream reaches its funding milestone before expiry, the dreamer can collect the pooled funds. If not, backers can reclaim their contributions.

## Key Features

- **Decentralized Crowdfunding**: Create and fund community dreams without intermediaries
- **All-or-Nothing Model**: Dreams must reach their funding milestone or backers get refunds
- **Time-Bound Campaigns**: Each dream has a defined deadline for funding
- **Transparent Tracking**: All contributions and dream progress are recorded on-chain
- **Commission System**: Platform takes a small commission (default 2.5%) on successful dreams
- **Backer Protection**: Automatic refunds if funding goals aren't met

## Smart Contract Functions

### Public Functions

#### `share-dream`
Create a new dream funding campaign.

```clarity
(share-dream 
  (dream-title (string-ascii 100)) 
  (vision (string-ascii 500)) 
  (milestone uint) 
  (time-limit uint)
)
```

**Parameters:**
- `dream-title`: A short title for your dream (max 100 characters)
- `vision`: Detailed description of your dream (max 500 characters)
- `milestone`: Funding goal in microSTX (1 STX = 1,000,000 microSTX)
- `time-limit`: Number of blocks until campaign expires

**Returns:** Dream ID (uint)

**Example:**
```clarity
;; Create a dream with 100 STX goal and 1440 block deadline (~10 days)
(contract-call? .dreampool share-dream 
  "Community Garden" 
  "Build a sustainable garden for our neighborhood with raised beds, composting, and educational workshops"
  u100000000 
  u1440
)
```

---

#### `back-dream`
Support a dream with STX tokens.

```clarity
(back-dream (dream-id uint) (amount uint))
```

**Parameters:**
- `dream-id`: The ID of the dream to support
- `amount`: Amount of microSTX to contribute

**Requirements:**
- Dream must be accepting contributions
- Campaign must not be expired
- Amount must be greater than 0

**Example:**
```clarity
;; Back dream #0 with 10 STX
(contract-call? .dreampool back-dream u0 u10000000)
```

---

#### `collect-pool`
Collect pooled funds after a successful campaign (dreamer only).

```clarity
(collect-pool (dream-id uint))
```

**Parameters:**
- `dream-id`: The ID of your dream

**Requirements:**
- Must be called by the dream creator
- Campaign must be expired
- Funding milestone must be reached
- Funds must not have been collected already

**Returns:** Amount collected (after commission)

---

#### `reclaim-backing`
Reclaim your contribution from a failed campaign.

```clarity
(reclaim-backing (dream-id uint))
```

**Parameters:**
- `dream-id`: The ID of the dream you backed

**Requirements:**
- Campaign must be expired
- Funding milestone must NOT be reached
- You must have backed the dream

**Returns:** Amount reclaimed

---

#### `abandon-dream`
Stop accepting contributions for your dream (dreamer only).

```clarity
(abandon-dream (dream-id uint))
```

**Parameters:**
- `dream-id`: The ID of your dream

**Requirements:**
- Must be called by the dream creator
- Dream must still be accepting contributions

---

#### `modify-pool-commission`
Update the platform commission rate (pool master only).

```clarity
(modify-pool-commission (new-commission uint))
```

**Parameters:**
- `new-commission`: New commission in basis points (250 = 2.5%)

**Requirements:**
- Must be called by pool master
- Maximum commission is 10% (1000 basis points)

---

### Read-Only Functions

#### `get-dream`
Retrieve dream details.

```clarity
(get-dream (dream-id uint))
```

**Returns:**
```clarity
{
  dreamer: principal,
  dream-title: (string-ascii 100),
  vision: (string-ascii 500),
  milestone: uint,
  pooled: uint,
  expiry: uint,
  accepting: bool,
  collected: bool
}
```

---

#### `get-backing`
Check how much a supporter has backed a dream.

```clarity
(get-backing (dream-id uint) (supporter principal))
```

---

#### `get-dream-sequence`
Get the next dream ID (total number of dreams created).

```clarity
(get-dream-sequence)
```

---

#### `get-pool-commission`
Get the current platform commission rate.

```clarity
(get-pool-commission)
```

---

#### `is-dream-achieved`
Check if a dream has reached its funding goal.

```clarity
(is-dream-achieved (dream-id uint))
```

---

#### `is-dream-expired`
Check if a dream's funding period has ended.

```clarity
(is-dream-expired (dream-id uint))
```

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | `err-master-only` | Only pool master can perform this action |
| u101 | `err-dream-missing` | Dream ID does not exist |
| u102 | `err-dream-duplicate` | Dream already exists (unused) |
| u103 | `err-funding-closed` | Dream is no longer accepting contributions |
| u104 | `err-funding-active` | Dream is still accepting contributions |
| u105 | `err-milestone-not-reached` | Funding goal not achieved |
| u106 | `err-invalid-input` | Invalid parameter provided |
| u107 | `err-permission-denied` | You don't have permission for this action |
| u108 | `err-already-collected` | Funds already collected |
| u109 | `err-no-backing` | No backing found for this supporter |

## Workflow Examples

### Creating and Funding a Dream

1. **Dreamer creates a campaign:**
   ```clarity
   (share-dream "Music Festival" "Host a local music festival" u500000000 u2880)
   ;; Returns: (ok u0) - Dream ID 0 created
   ```

2. **Supporters back the dream:**
   ```clarity
   (back-dream u0 u50000000)  ;; Backer 1: 50 STX
   (back-dream u0 u100000000) ;; Backer 2: 100 STX
   (back-dream u0 u350000000) ;; Backer 3: 350 STX
   ;; Total: 500 STX - milestone reached!
   ```

3. **After expiry, dreamer collects funds:**
   ```clarity
   (collect-pool u0)
   ;; Returns: (ok u487500000) - 487.5 STX (after 2.5% commission)
   ```

### Failed Campaign Refund

1. **Dream expires without reaching goal:**
   - Dream needed 100 STX, only received 60 STX

2. **Backers reclaim their contributions:**
   ```clarity
   (reclaim-backing u0)
   ;; Each backer gets their full contribution back
   ```

## Commission Structure

- **Default Commission:** 2.5% (250 basis points)
- **Maximum Commission:** 10% (1000 basis points)
- **Applied To:** Successful dreams only
- **Recipient:** Pool master address

**Example:** If a dream raises 100 STX:
- Platform receives: 2.5 STX
- Dreamer receives: 97.5 STX

## Best Practices

### For Dreamers
- Set realistic funding goals based on your project needs
- Provide clear, compelling vision descriptions
- Choose appropriate time limits (consider ~144 blocks = 1 day)
- Promote your dream to potential backers
- Plan for the 2.5% platform commission

### For Backers
- Review dream details carefully before backing
- Only contribute amounts you're comfortable with
- Monitor dream progress and expiry dates
- Remember: you can get refunds if goals aren't met

### Time Considerations
- Stacks blocks are produced approximately every 10 minutes
- 144 blocks ≈ 1 day
- 1,440 blocks ≈ 10 days
- 4,320 blocks ≈ 30 days

## Security Features

- **Access Control:** Only dreamers can collect their pools or abandon dreams
- **Time Locks:** Prevents premature collection or reclamation
- **Milestone Verification:** Ensures funding goals are met before collection
- **Double-Collection Prevention:** Funds can only be collected once
- **Atomic Transfers:** All STX transfers use built-in Clarity functions

## Deployment

1. Deploy the contract to Stacks blockchain
2. The deploying address becomes the `pool-master`
3. Pool master can modify commission rates as needed

## Technical Specifications

- **Language:** Clarity (Stacks smart contract language)
- **Token:** STX (Stacks native token)
- **Storage:** On-chain data maps for dreams, backers, and supporters
- **Precision:** All amounts in microSTX (1 STX = 1,000,000 microSTX)