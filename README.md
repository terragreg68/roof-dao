
RoofDAO is a decentralized autonomous organization (DAO) designed for local housing management, focusing on rent control and maintenance coordination. This smart contract system enables transparent, community-driven decision-making for housing-related governance.

## ✨ Features

### Rent Control Management
- **Rent Cap Proposals**: Community members can propose rent increase caps
- **Voting Mechanism**: Token holders vote on rent control measures
- **Automatic Enforcement**: Smart contract enforces approved rent limits
- **Historical Tracking**: Complete history of rent decisions and changes

### Maintenance Management
- **Work Requests**: Residents can submit maintenance requests
- **Contractor Assignment**: DAO assigns approved contractors to work orders
- **Progress Tracking**: Real-time status updates on maintenance work
- **Payment Automation**: Automatic payment release upon work completion
- **Quality Control**: Community voting on work completion and quality

### DAO Governance
- **Membership System**: Token-based membership for housing community
- **Proposal System**: Any member can create governance proposals
- **Democratic Voting**: Weighted voting based on token ownership
- **Treasury Management**: Community-controlled funds for maintenance and operations

## 🛠️ Core Components

### Smart Contract Functions

#### Membership & Governance
- `join-dao`: Become a DAO member by purchasing tokens
- `create-proposal`: Submit governance proposals
- `cast-vote`: Vote on active proposals
- `execute-proposal`: Execute approved proposals

#### Rent Control
- `propose-rent-cap`: Propose maximum rent increase percentages
- `set-property-rent`: Register property rent amounts
- `check-rent-compliance`: Verify rent increases comply with caps

#### Maintenance System
- `submit-maintenance-request`: Create work orders
- `assign-contractor`: Assign approved contractors to requests
- `update-work-status`: Track maintenance progress
- `complete-maintenance`: Mark work as completed and release payments

## 🏗️ Architecture

```
RoofDAO Contract Structure
├── Data Maps
│   ├── members (membership records)
│   ├── proposals (governance proposals)
│   ├── votes (voting records)
│   ├── properties (property information)
│   ├── maintenance-requests (work orders)
│   └── contractors (approved service providers)
├── Constants
│   ├── Proposal types and statuses
│   ├── Maintenance request states
│   └── Error codes
└── Functions
    ├── Membership management
    ├── Governance operations
    ├── Rent control enforcement
    └── Maintenance coordination
```

## 📊 Data Models

### Member Record
- Address, token balance, join date, voting power

### Proposal Record  
- ID, creator, title, description, proposal type, voting deadline, status

### Property Record
- ID, address, current rent, rent cap, last increase date

### Maintenance Request
- ID, property, description, status, assigned contractor, cost estimate

## 🚀 Getting Started

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Basic understanding of Clarity smart contracts

### Installation
```bash
git clone <repository-url>
cd roof-dao
clarinet check
```

### Testing
```bash
clarinet test
```

### Deployment
```bash
clarinet deploy
```

## 🎯 Usage Examples

### Joining the DAO
```clarity
(contract-call? .roof-dao join-dao u1000) ;; Join with 1000 tokens
```

### Creating a Rent Cap Proposal
```clarity
(contract-call? .roof-dao propose-rent-cap u5) ;; Propose 5% maximum rent increase
```

### Submitting Maintenance Request
```clarity
(contract-call? .roof-dao submit-maintenance-request 
    u1 
    "Leaky faucet in unit 2B" 
    u500) ;; Property 1, description, estimated cost
```

## 🔒 Security Features

- Input validation on all public functions
- Authorization checks for sensitive operations
- Safe arithmetic operations to prevent overflow
- Access control for administrative functions

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch
3. Write tests for your changes
4. Run `clarinet check` to ensure code quality
5. Submit a pull request

## 📄 License

This project is licensed under the MIT License.

## 🆘 Support

For questions or issues, please create an issue in the repository or contact the development team.

---

Built with ❤️ by the RoofDAO community for transparent and fair housing management.