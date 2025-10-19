# WeddingEscrow

A secure multi-signature escrow smart contract for managing wedding expenses on the Stacks blockchain. This contract requires approval from both partners and a wedding planner before releasing funds to vendors, ensuring transparent and collaborative financial management for wedding planning.

## Overview

WeddingEscrow provides a trustless, decentralized solution for couples to manage their wedding budget. The contract holds funds in escrow and requires three-party approval (both partners and the wedding planner) before any payment can be executed to vendors. This ensures that all stakeholders agree on expenses before funds are released.

## Features

- **Multi-Signature Approval**: Requires signatures from both partners and the wedding planner for payment execution
- **Secure Fund Management**: Holds wedding funds in escrow with access controls
- **Payment Request System**: Create and track payment requests with vendor details and descriptions
- **Transparent Approval Process**: Each party can independently approve payment requests
- **Balance Tracking**: Monitor available funds in the escrow contract
- **Emergency Withdrawal**: Contract owner can perform emergency withdrawals if needed
- **Immutable Audit Trail**: All payments and approvals are recorded on-chain
- **Flexible Deposits**: Anyone can deposit funds once the contract is initialized

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Clarity Version**: 2
- **Epoch**: 2.5
- **Contract Version**: 1.0.0

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-NOT-AUTHORIZED | Caller is not authorized to perform this action |
| u101 | ERR-ALREADY-INITIALIZED | Contract has already been initialized |
| u102 | ERR-NOT-INITIALIZED | Contract has not been initialized yet |
| u103 | ERR-INSUFFICIENT-FUNDS | Insufficient funds in escrow |
| u104 | ERR-ALREADY-APPROVED | Payment already approved by this party |
| u105 | ERR-PAYMENT-NOT-FOUND | Payment ID does not exist |
| u106 | ERR-PAYMENT-ALREADY-EXECUTED | Payment has already been executed |
| u107 | ERR-INVALID-AMOUNT | Invalid amount specified |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- Node.js (v14 or higher)
- Git

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd WeddingEscrow
```

2. Navigate to the contract directory:
```bash
cd WeddingEscrow_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify installation:
```bash
clarinet --version
```

## Usage Examples

### 1. Initialize the Contract

The contract owner must initialize the contract with the couple's addresses and the wedding planner's address:

```clarity
(contract-call? .WeddingEscrow initialize
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM  ;; Partner One
  'ST1SJ3DTE5DN7X54YDH5D64R3BCB6A2AG2ZQ8YPD5  ;; Partner Two
  'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG) ;; Wedding Planner
```

### 2. Deposit Funds

Any party can deposit STX tokens into the escrow:

```clarity
(contract-call? .WeddingEscrow deposit u10000000) ;; Deposit 10 STX (in microSTX)
```

### 3. Create a Payment Request

Authorized parties (couple or planner) can create payment requests:

```clarity
(contract-call? .WeddingEscrow create-payment
  'ST2JHG361ZXG51QTKY2NQCVBPPRRE2KZB1HR05NNC  ;; Vendor address
  u5000000                                       ;; Amount (5 STX)
  "Photographer services for wedding day")       ;; Description
```

This returns a payment ID (nonce) to track the payment.

### 4. Approve a Payment

Each party approves the payment independently:

```clarity
;; Partner One approves
(contract-call? .WeddingEscrow approve-payment u0)

;; Partner Two approves
(contract-call? .WeddingEscrow approve-payment u0)

;; Wedding Planner approves
(contract-call? .WeddingEscrow approve-payment u0)
```

### 5. Execute a Payment

Once all three parties have approved, any authorized party can execute the payment:

```clarity
(contract-call? .WeddingEscrow execute-payment u0)
```

### 6. Check Contract Status

Query contract information using read-only functions:

```clarity
;; Check if initialized
(contract-call? .WeddingEscrow is-initialized)

;; Get contract balance
(contract-call? .WeddingEscrow get-balance)

;; Get payment details
(contract-call? .WeddingEscrow get-payment u0)

;; Check if payment is fully approved
(contract-call? .WeddingEscrow is-payment-approved u0)

;; Get current payment nonce
(contract-call? .WeddingEscrow get-payment-nonce)
```

## Contract Functions Documentation

### Public Functions

#### initialize
```clarity
(define-public (initialize (p1 principal) (p2 principal) (planner principal)))
```
Initializes the contract with partner and planner addresses. Can only be called once by the contract owner.

**Parameters:**
- `p1` - Address of the first partner
- `p2` - Address of the second partner
- `planner` - Address of the wedding planner

**Returns:** `(ok true)` on success

---

#### deposit
```clarity
(define-public (deposit (amount uint)))
```
Deposits STX tokens into the escrow contract.

**Parameters:**
- `amount` - Amount in microSTX (1 STX = 1,000,000 microSTX)

**Returns:** `(ok amount)` on success

---

#### create-payment
```clarity
(define-public (create-payment (vendor principal) (amount uint) (description (string-ascii 256))))
```
Creates a new payment request. Only authorized parties can create payments.

**Parameters:**
- `vendor` - Recipient address for the payment
- `amount` - Payment amount in microSTX
- `description` - Description of the payment (max 256 characters)

**Returns:** `(ok payment-id)` containing the unique payment identifier

---

#### approve-payment
```clarity
(define-public (approve-payment (payment-id uint)))
```
Approves a payment request. Each party can approve only once per payment.

**Parameters:**
- `payment-id` - The unique identifier of the payment to approve

**Returns:** `(ok true)` on success

---

#### execute-payment
```clarity
(define-public (execute-payment (payment-id uint)))
```
Executes a payment after all three parties have approved. Transfers funds to the vendor.

**Parameters:**
- `payment-id` - The unique identifier of the payment to execute

**Returns:** `(ok true)` on success

---

#### emergency-withdraw
```clarity
(define-public (emergency-withdraw (recipient principal)))
```
Emergency function to withdraw all funds. Only callable by contract owner.

**Parameters:**
- `recipient` - Address to receive the withdrawn funds

**Returns:** `(ok balance)` containing the withdrawn amount

---

### Read-Only Functions

#### is-initialized
```clarity
(define-read-only (is-initialized))
```
Returns whether the contract has been initialized.

**Returns:** `bool`

---

#### get-partner-one
```clarity
(define-read-only (get-partner-one))
```
Returns the address of the first partner.

**Returns:** `(optional principal)`

---

#### get-partner-two
```clarity
(define-read-only (get-partner-two))
```
Returns the address of the second partner.

**Returns:** `(optional principal)`

---

#### get-wedding-planner
```clarity
(define-read-only (get-wedding-planner))
```
Returns the address of the wedding planner.

**Returns:** `(optional principal)`

---

#### get-balance
```clarity
(define-read-only (get-balance))
```
Returns the current STX balance held in escrow.

**Returns:** `uint` (amount in microSTX)

---

#### get-payment
```clarity
(define-read-only (get-payment (payment-id uint)))
```
Returns the details of a specific payment request.

**Parameters:**
- `payment-id` - The unique identifier of the payment

**Returns:** `(optional {vendor: principal, amount: uint, description: string-ascii, partner-one-approved: bool, partner-two-approved: bool, planner-approved: bool, executed: bool, created-at: uint})`

---

#### get-payment-nonce
```clarity
(define-read-only (get-payment-nonce))
```
Returns the next payment ID that will be used.

**Returns:** `uint`

---

#### is-authorized
```clarity
(define-read-only (is-authorized (caller principal)))
```
Checks if an address is authorized (one of the partners or the planner).

**Parameters:**
- `caller` - The address to check

**Returns:** `bool`

---

#### is-payment-approved
```clarity
(define-read-only (is-payment-approved (payment-id uint)))
```
Checks if a payment has been approved by all three parties.

**Parameters:**
- `payment-id` - The unique identifier of the payment

**Returns:** `bool`

## Deployment Guide

### Local Development (Devnet)

1. Start the Clarinet console:
```bash
clarinet console
```

2. Deploy and initialize the contract:
```clarity
(contract-call? .WeddingEscrow initialize
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
  'ST1SJ3DTE5DN7X54YDH5D64R3BCB6A2AG2ZQ8YPD5
  'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG)
```

3. Test contract functions using the console or create test files in the `tests/` directory.

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy to testnet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

3. Initialize the contract after deployment using the Stacks Explorer or CLI tools.

### Mainnet Deployment

1. Configure your mainnet settings in `settings/Mainnet.toml`

2. Thoroughly test on testnet before mainnet deployment

3. Deploy to mainnet:
```bash
clarinet deployments generate --mainnet
clarinet deployments apply --mainnet
```

4. Verify the contract on the Stacks Explorer

## Workflow Example

A typical workflow for using WeddingEscrow:

1. **Setup Phase**
   - Contract owner deploys the contract
   - Contract owner calls `initialize` with couple and planner addresses
   - Couple and family members deposit funds into escrow

2. **Payment Request Phase**
   - Wedding planner or couple creates a payment request for a vendor
   - Payment ID is generated and tracked

3. **Approval Phase**
   - Partner One reviews and approves the payment
   - Partner Two reviews and approves the payment
   - Wedding Planner reviews and approves the payment

4. **Execution Phase**
   - Any authorized party calls `execute-payment`
   - Funds are automatically transferred to the vendor
   - Payment is marked as executed

5. **Ongoing Management**
   - Repeat steps 2-4 for each vendor payment
   - Monitor balance and track all payments on-chain

## Security Notes

### Best Practices

- **Verify Addresses**: Always double-check partner and planner addresses during initialization
- **Test First**: Thoroughly test on devnet and testnet before mainnet deployment
- **Vendor Verification**: Verify vendor addresses before creating payment requests
- **Amount Validation**: The contract validates that payment amounts don't exceed the available balance
- **Approval Tracking**: Each party can only approve a payment once to prevent double-approval attacks
- **Execution Safety**: Payments can only be executed after all three approvals are received

### Security Considerations

- **Initialization**: The contract can only be initialized once. Ensure correct addresses are used.
- **Authorization**: Only the three designated parties can create payments, approve, and execute transactions.
- **No Reversal**: Once a payment is executed, it cannot be reversed. Ensure all details are correct before final approval.
- **Emergency Withdrawal**: The emergency withdraw function is restricted to the contract owner and should only be used in exceptional circumstances.
- **Fund Safety**: Funds are held by the contract itself (not by any individual) using Clarity's `as-contract` pattern.
- **Immutability**: Once deployed, the contract code cannot be changed. The partner and planner addresses are set during initialization and cannot be modified.

### Known Limitations

- The contract does not support changing partners or planner after initialization
- No built-in dispute resolution mechanism
- Payment descriptions are limited to 256 ASCII characters
- Once initialized, the contract cannot be re-initialized with different parties

### Audit Status

This contract has not undergone a formal security audit. Users should conduct their own security review or engage professional auditors before using this contract with significant funds.

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass
5. Submit a pull request with a clear description

## License

This project is provided as-is for educational and reference purposes. Please review and modify according to your specific needs and legal requirements.

## Support

For issues, questions, or contributions, please open an issue in the repository.

## Acknowledgments

Built with Clarity on the Stacks blockchain, leveraging Bitcoin's security for smart contract execution.
