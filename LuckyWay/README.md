# LuckyVWay Smart Contract

A fortune-based savings vault on the Stacks blockchain where depositors earn fortune tickets for periodic jackpot draws. Stake your STX, accumulate tickets, and compete for jackpot rewards!

## Overview

LuckyWay is a gamified savings contract that incentivizes STX deposits by offering participants chances to win jackpot prizes. Every STX staked earns fortune tickets, and the contract administrator periodically selects champions who can claim accumulated jackpot rewards.

## Key Features

- **Stake STX**: Deposit STX tokens to earn fortune tickets
- **Fortune Tickets**: Receive 1 ticket per 1 STX staked
- **Jackpot System**: 10% of all stakes contribute to a growing jackpot reserve
- **Periodic Draws**: Contract owner selects champions from eligible participants
- **Winner Rewards**: Champions claim their jackpot prizes
- **Flexible Withdrawals**: Unstake your STX anytime (reduces your tickets proportionally)
- **Transparent Tracking**: All stakes, tickets, and rewards are publicly viewable

## Constants

| Constant | Value | Description |
|----------|-------|-------------|
| `min-stake` | 1,000,000 micro-STX | Minimum stake amount (1 STX) |
| `vault-master` | Contract deployer | Administrator address |

### Error Codes

- `u200` - Unauthorized action
- `u201` - Insufficient funds
- `u202` - Below minimum threshold
- `u203` - Vault is locked
- `u204` - No champion found
- `u205` - Reward already claimed
- `u206` - Invalid entry
- `u207` - Access denied

## Contract State

### Data Variables

- `vault-treasury`: Total STX staked across all participants
- `jackpots-paid`: Cumulative jackpots distributed
- `vault-status`: Whether vault accepts new stakes (true = open)
- `draw-cycle`: Current draw cycle number
- `jackpot-reserve`: Current jackpot pool available for distribution

### Data Maps

- `participant-stakes`: Tracks each participant's total staked amount
- `fortune-tickets`: Tracks fortune tickets per participant
- `cycle-champions`: Records the champion for each draw cycle
- `jackpot-rewards`: Stores the jackpot amount for each cycle
- `reward-claims`: Tracks whether a participant claimed their reward for a cycle

## Public Functions

### For Participants

#### `stake`
```clarity
(define-public (stake (value uint)))
```
Deposit STX to the vault and receive fortune tickets.

- **Parameters**: `value` - Amount of STX to stake (minimum 1 STX)
- **Returns**: `(ok true)` on success
- **Requirements**: Vault must be open, amount must meet minimum threshold
- **Effects**:
  - Transfers STX to vault contract
  - Issues fortune tickets (1 per STX)
  - Adds 10% to jackpot reserve
  - Updates vault treasury

#### `unstake`
```clarity
(define-public (unstake (value uint)))
```
Withdraw previously staked STX.

- **Parameters**: `value` - Amount of STX to withdraw (minimum 1 STX)
- **Returns**: `(ok true)` on success
- **Requirements**: Must have sufficient stake
- **Effects**:
  - Returns STX to participant
  - Reduces fortune tickets proportionally
  - Decreases vault treasury

#### `claim-jackpot`
```clarity
(define-public (claim-jackpot (cycle uint)))
```
Claim jackpot reward as a cycle champion.

- **Parameters**: `cycle` - The draw cycle number
- **Returns**: `(ok true)` on success
- **Requirements**: 
  - Caller must be the champion for that cycle
  - Reward must not have been claimed previously
  - Jackpot must be greater than 0
- **Effects**:
  - Marks reward as claimed
  - Transfers jackpot to champion
  - Updates total jackpots paid

### For Vault Master

#### `select-champion`
```clarity
(define-public (select-champion (champion principal)))
```
Select a champion for the current draw cycle.

- **Parameters**: `champion` - Address of the selected champion
- **Returns**: `(ok cycle)` - Returns the cycle number
- **Requirements**: 
  - Only vault master can call
  - Champion must have at least 1 fortune ticket
  - Jackpot reserve must be greater than 0
- **Effects**:
  - Records champion for current cycle
  - Records jackpot amount for cycle
  - Increments draw cycle
  - Resets jackpot reserve to 0

#### `toggle-vault-status`
```clarity
(define-public (toggle-vault-status))
```
Open or close the vault for new stakes.

- **Returns**: `(ok true)` on success
- **Requirements**: Only vault master can call

#### `boost-jackpot`
```clarity
(define-public (boost-jackpot (value uint)))
```
Add additional funds to the jackpot reserve.

- **Parameters**: `value` - Amount of STX to add
- **Returns**: `(ok true)` on success
- **Requirements**: Only vault master can call

## Read-Only Functions

| Function | Returns | Description |
|----------|---------|-------------|
| `get-participant-stake` | uint | Get a participant's total staked amount |
| `get-fortune-tickets` | uint | Get a participant's fortune ticket count |
| `get-vault-treasury` | uint | Get total STX staked in vault |
| `get-jackpot-reserve` | uint | Get current jackpot pool |
| `get-draw-cycle` | uint | Get current draw cycle number |
| `get-cycle-champion` | (optional principal) | Get champion for a specific cycle |
| `get-jackpot-reward` | uint | Get jackpot amount for a specific cycle |
| `is-vault-open` | bool | Check if vault is accepting stakes |
| `has-claimed-reward` | bool | Check if reward was claimed for a cycle |
| `get-vault-balance` | uint | Get contract's STX balance |

## Usage Examples

### Staking STX

```clarity
;; Stake 10 STX and receive 10 fortune tickets
(contract-call? .lucky-vault stake u10000000)
```

### Checking Your Status

```clarity
;; Check your stake
(contract-call? .lucky-vault get-participant-stake tx-sender)

;; Check your tickets
(contract-call? .lucky-vault get-fortune-tickets tx-sender)

;; Check current jackpot
(contract-call? .lucky-vault get-jackpot-reserve)
```

### Claiming a Jackpot (if you're a champion)

```clarity
;; Claim jackpot for cycle 5
(contract-call? .lucky-vault claim-jackpot u5)
```

### Unstaking

```clarity
;; Unstake 5 STX
(contract-call? .lucky-vault unstake u5000000)
```

## Jackpot Mechanism

1. **Accumulation**: 10% of every stake contributes to the jackpot reserve
2. **Selection**: Vault master selects a champion from eligible participants (those with tickets)
3. **Distribution**: Selected champion can claim the accumulated jackpot
4. **Reset**: After selection, jackpot reserve resets and begins accumulating for next cycle

## Security Considerations

- **Centralization Risk**: Vault master has significant control (champion selection, vault status)
- **Selection Fairness**: Champion selection is manual and not provably random
- **No Timelock**: Vault master can close vault at any time
- **Unstaking Impact**: Unstaking reduces tickets but doesn't recover jackpot contributions

## Important Notes

1. **Minimum Stake**: Must stake at least 1 STX (1,000,000 micro-STX)
2. **Ticket Calculation**: Tickets = Stake Amount / 1 STX (integer division)
3. **Jackpot Contribution**: 10% of each stake goes to jackpot (non-recoverable)
4. **One Claim Per Cycle**: Champions can only claim their reward once
5. **Vault Status**: Check if vault is open before attempting to stake