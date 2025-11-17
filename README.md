
StageX is a decentralized theatre ticketing platform built on the Stacks blockchain using Clarity smart contracts. The system implements dynamic pricing mechanisms for live shows, enabling transparent and fair ticket distribution with real-time price adjustments based on demand.

## Overview

StageX revolutionizes the live entertainment industry by bringing transparency, security, and dynamic pricing to theatre ticketing. The smart contract manages the entire lifecycle of show creation, ticket sales, pricing adjustments, and revenue distribution.

## Core Features

### Show Management
- Create and configure theatrical shows with customizable parameters
- Set initial ticket inventory and base pricing
- Define show dates, venues, and capacity limits
- Track show status from creation through completion

### Dynamic Pricing Engine
- Automatic price adjustments based on ticket sales velocity
- Demand-responsive pricing that rewards early buyers
- Price surge protection with configurable maximum limits
- Transparent pricing history accessible to all participants

### Ticket Operations
- Purchase tickets with immutable blockchain records
- Transfer ticket ownership between addresses
- Refund mechanisms with time-based restrictions
- Unique ticket identification and verification

### Revenue Management
- Automated revenue tracking per show
- Secure withdrawal mechanisms for show organizers
- Commission structure for platform sustainability
- Complete audit trail for all financial transactions

## Technical Architecture

### Data Structures

**Shows**: Each show contains metadata including organizer, title, base price, current price, ticket limits, sold counts, and status flags.

**Tickets**: Individual ticket records with unique identifiers, show references, owner addresses, purchase prices, and validity status.

**Sales Metrics**: Real-time tracking of sales velocity for dynamic pricing calculations.

### Security Features

- Role-based access control (organizers, ticket holders, administrators)
- Owner-only show management operations
- Protected withdrawal functions preventing unauthorized access
- Input validation on all public functions

## Usage

### For Show Organizers

1. **Create a Show**: Initialize a new theatrical production with base parameters
2. **Monitor Sales**: Track ticket sales and pricing adjustments in real-time
3. **Withdraw Revenue**: Collect earnings after successful show execution

### For Ticket Buyers

1. **Browse Shows**: View available shows with current pricing
2. **Purchase Tickets**: Buy tickets at current market price
3. **Transfer Tickets**: Send tickets to other addresses if plans change
4. **Request Refunds**: Cancel tickets within allowed timeframes

### For Platform Operators

1. **Manage Shows**: Administrative controls for show lifecycle
2. **Adjust Parameters**: Configure pricing algorithms and commission rates
3. **Monitor System**: Track platform-wide metrics and performance

## Dynamic Pricing Algorithm

StageX implements a sophisticated demand-based pricing model:

- **Low Demand** (0-25% sold): Prices decrease to stimulate sales
- **Moderate Demand** (25-50% sold): Stable pricing maintains market equilibrium
- **High Demand** (50-75% sold): Gradual price increases reward early adoption
- **Peak Demand** (75-100% sold): Maximum pricing reflects scarcity

Price adjustments occur automatically with each sale, creating a fair and transparent marketplace.

## Configuration

The smart contract includes configurable parameters:

- Base commission rate (default: 5%)
- Maximum price multiplier (default: 3x base price)
- Minimum price floor (default: 50% of base price)
- Refund window duration (default: 48 hours before show)

## Development

Built with Clarinet for Stacks blockchain development:

```bash
# Check contract syntax
clarinet check

# Run tests
clarinet test

# Deploy to testnet
clarinet deploy --testnet
```

## Smart Contract Functions

### Read-Only Functions
- `get-show`: Retrieve show details by ID
- `get-ticket`: Retrieve ticket details by ID
- `get-current-price`: Calculate current price for a show
- `get-show-revenue`: View accumulated revenue
- `is-ticket-valid`: Verify ticket authenticity

### Public Functions
- `create-show`: Initialize new theatrical production
- `purchase-ticket`: Buy tickets at current price
- `transfer-ticket`: Move ticket ownership
- `request-refund`: Cancel ticket purchase
- `withdraw-revenue`: Collect show earnings
- `update-show-status`: Modify show state

## Security Considerations

- All transactions are immutable and publicly auditable
- Smart contract has been designed with security best practices
- No external dependencies or cross-contract calls
- Comprehensive error handling prevents state corruption

## Future Enhancements

- Multi-tier seating with section-specific pricing
- Season ticket packages and subscription models
- Loyalty rewards for frequent attendees
- Secondary market with royalty enforcement

## License

This project is built for educational and commercial purposes on the Stacks blockchain.

## Contact

For questions, feature requests, or partnerships, please reach out through the Stacks community channels.
