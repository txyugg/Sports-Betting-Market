# 🎯 Sports Betting Market

A decentralized sports betting platform built on Stacks blockchain using Clarity smart contracts.

## 🚀 Features

- 🏈 **Create Betting Events** - Set up sports betting markets with multiple outcomes
- 💰 **Place Bets** - Bet on your favorite teams with STX tokens
- 🔮 **Oracle Integration** - Trusted oracle resolves event outcomes
- 🎉 **Automated Payouts** - Winners automatically receive their share of the prize pool
- 🏦 **House Fee System** - Configurable fees for event creators
- ♻️ **Refund System** - Get your money back if events are cancelled

## 📋 Contract Functions

### 🏗️ Event Management

#### `create-event`
Creates a new betting event
```clarity
(create-event title description outcomes duration-blocks house-fee)
```
- `title`: Event name (max 100 chars)
- `description`: Event details (max 500 chars) 
- `outcomes`: List of possible outcomes (max 10)
- `duration-blocks`: How long betting stays open
- `house-fee`: Fee in basis points (e.g., 500 = 5%)

#### `cancel-event`
Allows event creator to cancel before it ends
```clarity
(cancel-event event-id)
```

### 🎲 Betting Functions

#### `place-bet`
Place a bet on an event outcome
```clarity
(place-bet event-id outcome amount)
```
- `event-id`: ID of the betting event
- `outcome`: Index of the outcome you're betting on
- `amount`: STX amount to bet (in microSTX)

#### `claim-winnings`
Claim your winnings after event is resolved
```clarity
(claim-winnings event-id)
```

#### `refund-bet`
Get refund if event was cancelled
```clarity
(refund-bet event-id)
```

### 🔮 Oracle Functions

#### `set-oracle`
Set the oracle address (owner only)
```clarity
(set-oracle new-oracle)
```

#### `resolve-event`
Oracle resolves event with winning outcome
```clarity
(resolve-event event-id winning-outcome)
```

### 💸 Admin Functions

#### `withdraw-house-fees`
Contract owner withdraws collected fees
```clarity
(withdraw-house-fees event-id)
```

## 📊 Read-Only Functions

### `get-event`
Get event details
```clarity
(get-event event-id)
```

### `get-user-bet`
Get user's bet for an event
```clarity
(get-user-bet event-id user)
```

### `get-outcome-pool`
Get betting pool info for an outcome
```clarity
(get-outcome-pool event-id outcome)
```

### `calculate-potential-winnings`
Calculate potential payout for a bet
```clarity
(calculate-potential-winnings event-id outcome bet-amount)
```

## 🎮 Usage Example

### 1. Create a Football Game Event
```clarity
(contract-call? .sports-betting create-event 
  "Patriots vs Chiefs" 
  "NFL Championship Game"
  (list "Patriots Win" "Chiefs Win" "Tie")
  u1000
  u250)
```

### 2. Place a Bet
```clarity
(contract-call? .sports-betting place-bet u1 u0 u1000000)
```

### 3. Oracle Resolves Event
```clarity
(contract-call? .sports-betting resolve-event u1 u1)
```

### 4. Claim Your Winnings
```clarity
(contract-call? .sports-betting claim-winnings u1)
```

## 🛠️ Development Setup

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js and npm

### Getting Started

1. **Clone the repository**
   ```bash
   git clone <your-repo-url>
   cd sports-betting-market
   ```

2. **Install dependencies**
   ```bash
   npm install
   ```

3. **Run tests**
   ```bash
   clarinet test
   ```

4. **Check contracts**
   ```bash
   clarinet check
   ```

5. **Deploy locally**
   ```bash
   clarinet console
   ```

## 🧪 Testing

Run the test suite:
```bash
clarinet test
```

## 📈 Event Lifecycle

1. **🏗️ Creation** - Event created with multiple outcomes
2. **🎯 Betting** - Users place bets until end block
3. **🔒 Closed** - Betting window closes automatically  
4. **🔮 Resolution** - Oracle reports the winning outcome
5. **💰 Payouts** - Winners claim their share of the prize pool

## 💡 Key Concepts

### Prize Pool Distribution
- **Winners Share**: Distributed proportionally based on bet amounts
- **House Fee**: Configurable percentage for platform/creator
- **Refunds**: Full refunds if event is cancelled

### Oracle System
- Trusted oracle address set by contract owner
- Only oracle can resolve events after betting ends
- Ensures fair and accurate outcome reporting

### Security Features
- ✅ Only bet once per event per user
- ✅ Can't bet after event ends
- ✅ Can't claim winnings twice
- ✅ Automatic refunds for cancelled events
- ✅ House fee capped at 10%

## 📄 License

MIT License - feel free to use this code for your own projects!

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests
5. Submit a pull request

---

**⚠️ Disclaimer**: This is educational software. Use at your own risk in production environments.
