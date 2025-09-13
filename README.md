# GeoRewards - Global Loyalty Program Platform

A decentralized loyalty program platform built on the Stacks blockchain that enables businesses worldwide to participate in a unified rewards ecosystem. Customers can earn points at any participating business and redeem them across the entire network.

## Overview

GeoRewards creates a seamless, interoperable loyalty system where:
- **Businesses** can register and offer rewards to customers
- **Customers** earn points from purchases and redeem rewards globally
- **Points** are transferable between customers
- **Tiers** provide enhanced benefits based on customer activity
- **Geographic tracking** enables location-based features

## Features

### For Businesses
- 🏪 **Business Registration**: Register with location, category, and custom earn/redeem rates
- 🎁 **Reward Management**: Create time-limited rewards with tier requirements
- 📊 **Analytics**: Track points issued, redeemed, and customer engagement
- ✅ **Verification System**: Platform verification for trusted businesses
- 🔧 **Rate Management**: Update earning and redemption rates dynamically

### For Customers
- 👤 **Account Creation**: Simple username-based account system
- 💎 **Point Earning**: Earn points from purchases at participating businesses
- 🎯 **Reward Redemption**: Redeem rewards with unique redemption codes
- 🔄 **Point Transfers**: Transfer points between customer accounts
- 🏆 **Tier System**: Advance through tiers for enhanced benefits
- 📍 **Global Usage**: Use points anywhere in the network

### Platform Features
- 🌐 **Global Network**: Unified point system across all businesses
- 🔒 **Blockchain Security**: Transparent and secure on Stacks blockchain
- 📊 **Daily Limits**: Configurable earning limits by tier
- 🤝 **Partnerships**: Business partnership system with bonus rates
- 👑 **Admin Controls**: Platform-wide settings and business verification

## Smart Contract Architecture

### Data Structures

#### Businesses
```clarity
{
  owner: principal,
  name: string-ascii,
  description: string-ascii,
  category: string-ascii,
  location: string-ascii,
  latitude: int,
  longitude: int,
  country-code: string-ascii,
  earn-rate: uint,
  redeem-rate: uint,
  tier-level: uint,
  total-points-issued: uint,
  total-points-redeemed: uint,
  customer-count: uint,
  active: bool,
  verified: bool,
  registration-time: uint
}
```

#### Customer Accounts
```clarity
{
  username: string-ascii,
  total-points-earned: uint,
  total-points-spent: uint,
  current-balance: uint,
  tier-level: uint,
  businesses-visited: uint,
  countries-visited: uint,
  last-activity: uint,
  account-created: uint,
  active: bool
}
```

#### Rewards
```clarity
{
  business-id: uint,
  title: string-ascii,
  description: string-ascii,
  points-required: uint,
  reward-type: string-ascii,
  max-redemptions: uint,
  current-redemptions: uint,
  expiry-time: uint,
  min-tier-required: uint,
  active: bool,
  created-time: uint
}
```

## Usage Examples

### Business Registration
```clarity
(contract-call? .loyalty-hub register-business 
  "Coffee Corner" 
  "Premium coffee shop in downtown" 
  "Food & Beverage" 
  "123 Main St, City" 
  40750000 ;; latitude in micro-degrees
  -73980000 ;; longitude in micro-degrees
  "USA" 
  u5 ;; 5% earn rate
  u10) ;; 10% redeem rate
```

### Customer Account Creation
```clarity
(contract-call? .loyalty-hub create-customer-account "john_doe")
```

### Earning Points
```clarity
(contract-call? .loyalty-hub earn-points u1 u2500) ;; Earn from business #1, $25.00 purchase
```

### Creating a Reward
```clarity
(contract-call? .loyalty-hub create-reward 
  u1 ;; business-id
  "Free Coffee" 
  "Complimentary 12oz coffee of your choice" 
  u100 ;; 100 points required
  "beverage" 
  u50 ;; max 50 redemptions
  u86400 ;; expires in 24 hours
  u1) ;; tier 1+ required
```

### Redeeming a Reward
```clarity
(contract-call? .loyalty-hub redeem-reward u1) ;; redeem reward #1
```

### Transferring Points
```clarity
(contract-call? .loyalty-hub transfer-points 'SP2EXAMPLE... u500) ;; transfer 500 points
```

## Tier System

| Tier | Name | Min Points | Earn Bonus | Daily Limit | Benefits |
|------|------|------------|------------|-------------|----------|
| 1 | Bronze | 0 | 0% | 10,000 | Basic rewards access |
| 2 | Silver | 1,001 | 5% | 15,000 | Priority support |
| 3 | Gold | 5,001 | 10% | 20,000 | Exclusive rewards |
| 4 | Platinum | 15,001 | 15% | 30,000 | Partner bonuses |
| 5 | Diamond | 50,001+ | 25% | 50,000 | VIP experiences |

## API Reference

### Read-Only Functions

- `get-business(business-id)` - Get business details
- `get-customer-account(customer)` - Get customer account info
- `get-reward(reward-id)` - Get reward details
- `get-points-balance(customer)` - Get customer's point balance
- `can-redeem-reward(customer, reward-id)` - Check if customer can redeem
- `is-business-owner(business-id, user)` - Verify business ownership

### Public Functions

#### Customer Functions
- `create-customer-account(username)` - Create new customer account
- `transfer-points(recipient, amount)` - Transfer points to another customer

#### Business Functions
- `register-business(...)` - Register new business
- `create-reward(...)` - Create new reward offer
- `earn-points(business-id, purchase-amount)` - Award points for purchase
- `mark-redemption-used(redemption-id)` - Mark redemption as used
- `update-business-rates(business-id, earn-rate, redeem-rate)` - Update rates

#### Reward Functions
- `redeem-reward(reward-id)` - Redeem a business reward

#### Admin Functions
- `verify-business(business-id)` - Verify business (admin only)
- `set-tier-benefit(...)` - Configure tier benefits (admin only)
- `update-platform-fee(new-fee-rate)` - Update platform fee (admin only)
- `deactivate-business(business-id)` - Deactivate business

## Error Codes

| Code | Error | Description |
|------|-------|-------------|
| 500 | `err-owner-only` | Only contract owner can perform action |
| 501 | `err-not-found` | Requested entity not found |
| 502 | `err-already-exists` | Entity already exists |
| 503 | `err-not-authorized` | User not authorized for action |
| 504 | `err-invalid-business` | Invalid business ID |
| 505 | `err-invalid-amount` | Invalid amount specified |
| 506 | `err-insufficient-balance` | Insufficient point balance |
| 507 | `err-insufficient-points` | Not enough points for operation |
| 508 | `err-invalid-string-length` | String length outside valid range |
| 509 | `err-business-inactive` | Business is not active |
| 510 | `err-invalid-coordinates` | Invalid latitude/longitude |
| 511 | `err-invalid-rate` | Rate outside valid range |
| 512 | `err-invalid-tier` | Invalid tier level |
| 513 | `err-reward-unavailable` | Reward cannot be redeemed |
| 514 | `err-invalid-category` | Invalid business category |
| 515 | `err-transaction-failed` | Transaction processing failed |
| 516 | `err-invalid-timestamp` | Invalid timestamp |
| 517 | `err-reward-expired` | Reward has expired |
| 518 | `err-daily-limit-exceeded` | Daily earning limit exceeded |

## Development Setup

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) v0.31.1+
- [Stacks CLI](https://docs.stacks.co/build-apps/references/stacks-cli)

### Installation

1. **Clone the repository**
   ```bash
   git clone <repository-url>
   cd georewards
   ```

2. **Install Clarinet**
   ```bash
   curl -L https://github.com/hirosystems/clarinet/releases/download/v0.31.1/clarinet-linux-x64.tar.gz | tar xz
   sudo mv clarinet /usr/local/bin/
   ```

3. **Verify installation**
   ```bash
   clarinet --version
   ```

### Testing

1. **Check contract syntax**
   ```bash
   clarinet check
   ```

2. **Run tests**
   ```bash
   clarinet test
   ```

3. **Start local development environment**
   ```bash
   clarinet integrate
   ```

### Deployment

1. **Deploy to testnet**
   ```bash
   clarinet deploy --testnet
   ```

2. **Deploy to mainnet**
   ```bash
   clarinet deploy --mainnet
   ```

## Security Considerations

- ✅ Input validation on all public functions
- ✅ Authorization checks for sensitive operations
- ✅ Daily earning limits to prevent abuse
- ✅ Reward expiration and usage tracking
- ✅ Business verification system
- ✅ Safe arithmetic operations
- ✅ Proper error handling throughout

## Roadmap

### Phase 1: Core Platform ✅
- [x] Basic business and customer registration
- [x] Point earning and redemption system
- [x] Tier-based benefits
- [x] Admin controls

### Phase 2: Enhanced Features 🚧
- [ ] Mobile app integration
- [ ] QR code scanning for redemptions
- [ ] Advanced analytics dashboard
- [ ] Multi-currency support

### Phase 3: Advanced Features 📋
- [ ] AI-powered reward recommendations
- [ ] Cross-chain compatibility
- [ ] Partnership marketplace
- [ ] Gamification elements

## Contributing

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

## License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## Support

- 📧 Email: support@georewards.com
- 💬 Discord: [Join our community](https://discord.gg/georewards)
- 🐛 Issues: [GitHub Issues](https://github.com/georewards/issues)
- 📖 Documentation: [Full API docs](https://docs.georewards.com)

## Acknowledgments

- Built on [Stacks Blockchain](https://stacks.co)
- Powered by [Clarity Smart Contracts](https://clarity-lang.org)
- Inspired by global loyalty program best practices

---

**GeoRewards** - Connecting businesses and customers through blockchain-powered loyalty rewards. 🌍✨