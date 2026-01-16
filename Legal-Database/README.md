# Legal Practice Management Platform Smart Contract

A blockchain-based smart contract system for managing legal service delivery, billing, and payments on the Stacks blockchain using Clarity.

## Overview

This platform enables transparent tracking of attorney-client relationships, time-based billing, automated invoice generation, retainer management, and secure payment processing with platform fee distribution.

## Features

### Core Functionality

- **Client Management**: Register and manage client accounts with wallet addresses
- **Attorney Management**: Register attorneys with hourly rates and specializations
- **Case Management**: Create and track legal cases linking clients with attorneys
- **Time Tracking**: Log billable and non-billable work hours with automatic rate calculation
- **Invoice Generation**: Create invoices with due dates and payment tracking
- **Payment Processing**: Process payments with automatic platform fee deduction
- **Retainer Agreements**: Manage retainer deposits and balances between clients and attorneys

### Key Capabilities

- Automated billing calculations based on hourly rates and minutes worked
- Platform fee system (configurable from 0% to 20%)
- Retainer fund management with deposit and deduction functionality
- Case status tracking (active, pending, closed)
- Invoice status management (pending, paid, overdue, cancelled)
- Attorney earnings tracking and withdrawal system
- Batch processing for marking time entries as invoiced

## Constants and Limits

### Business Rules

- Minimum hourly rate: 50 STX
- Maximum hourly rate: 10,000 STX
- Minimum billable time: 1 minute
- Maximum daily time entry: 1,440 minutes (24 hours)
- Default platform fee: 5%
- Maximum platform fee: 20%

### Billing Calculation

- Time is logged in minutes
- Rates are stored as hourly amounts
- Automatic conversion from minutes to billable amount using precision multiplier

## Data Structures

### Clients

Stores client information including:
- Name (up to 100 characters)
- Wallet address
- Active status
- Registration block height
- Account balance

### Attorneys

Stores attorney information including:
- Name (up to 100 characters)
- Wallet address
- Hourly billing rate
- Specialization (up to 50 characters)
- Active status
- Registration block height
- Total earnings

### Cases

Links clients with attorneys and tracks:
- Client and attorney IDs
- Case title (up to 200 characters)
- Description (up to 500 characters)
- Status (active, pending, closed)
- Creation and update timestamps
- Total billed amount

### Time Entries

Records billable work including:
- Associated case, attorney, and client IDs
- Work description (up to 500 characters)
- Duration in minutes
- Hourly rate at time of logging
- Calculated billing amount
- Timestamp
- Billable flag
- Invoice status

### Invoices

Tracks billing and payments:
- Client, attorney, and case IDs
- Total amount due
- Amount paid
- Status (pending, paid, overdue, cancelled)
- Due date and creation date
- Payment timestamp (optional)

### Payments

Records payment transactions with:
- Invoice and party IDs
- Gross amount
- Platform fee
- Net amount to attorney
- Processing timestamp

### Retainers

Manages retainer agreements:
- Client and attorney composite key
- Initial deposit amount
- Current balance
- Active status
- Creation timestamp

## Public Functions

### Registration Functions

**register-client**
```clarity
(register-client (client-name (string-ascii 100)) (client-wallet principal))
```
Registers a new client in the system. Only callable by contract owner.

**register-attorney**
```clarity
(register-attorney (attorney-name (string-ascii 100)) (attorney-wallet principal) 
                  (billing-rate uint) (attorney-specialization (string-ascii 50)))
```
Registers a new attorney with billing rate and specialization. Only callable by contract owner.

### Case Management Functions

**create-case**
```clarity
(create-case (client-id uint) (attorney-id uint) 
            (case-title (string-ascii 200)) (case-desc (string-ascii 500)))
```
Creates a new legal case linking a client with an attorney. Only callable by contract owner.

**update-case-status**
```clarity
(update-case-status (case-id uint) (new-status (string-ascii 20)))
```
Updates the status of a case. Valid statuses: active, pending, closed.

**add-case-billing**
```clarity
(add-case-billing (case-id uint) (additional uint))
```
Increments the total billed amount for a case.

### Time Tracking Functions

**log-time**
```clarity
(log-time (case-id uint) (attorney-id uint) (work-desc (string-ascii 500)) 
         (work-minutes uint) (is-billable bool))
```
Logs work time for a case. Callable by contract owner or the assigned attorney.

**update-time-description**
```clarity
(update-time-description (time-id uint) (new-desc (string-ascii 500)))
```
Updates the description of a time entry (only if not yet invoiced).

**mark-time-invoiced**
```clarity
(mark-time-invoiced (time-ids (list 50 uint)) (invoice-id uint))
```
Marks multiple time entries as invoiced in batch.

### Invoice and Payment Functions

**create-invoice**
```clarity
(create-invoice (client-id uint) (attorney-id uint) (case-id uint) 
               (total-amount uint) (due-in-blocks uint))
```
Creates an invoice for a client with specified due date.

**pay-invoice**
```clarity
(pay-invoice (invoice-id uint) (payment-amount uint))
```
Processes payment for an invoice, automatically deducting platform fee and transferring net amount to attorney.

**cancel-invoice**
```clarity
(cancel-invoice (invoice-id uint))
```
Cancels a pending invoice.

**mark-overdue**
```clarity
(mark-overdue (invoice-id uint))
```
Marks a pending invoice as overdue if past due date.

### Retainer Functions

**create-retainer**
```clarity
(create-retainer (client-id uint) (attorney-id uint) (deposit-amount uint))
```
Creates a retainer agreement with initial deposit. Callable by the client.

**add-retainer-funds**
```clarity
(add-retainer-funds (client-id uint) (attorney-id uint) (additional uint))
```
Adds funds to an existing retainer. Callable by the client.

**deduct-retainer**
```clarity
(deduct-retainer (client-id uint) (attorney-id uint) (deduction uint))
```
Deducts amount from retainer balance and transfers to attorney. Only callable by contract owner.

**terminate-retainer**
```clarity
(terminate-retainer (client-id uint) (attorney-id uint))
```
Terminates a retainer agreement and refunds remaining balance to client.

### Administrative Functions

**update-rate**
```clarity
(update-rate (attorney-id uint) (new-rate uint))
```
Updates an attorney's hourly rate. Callable by contract owner or the attorney.

**update-platform-fee**
```clarity
(update-platform-fee (new-fee uint))
```
Updates the platform fee percentage (0-20%). Only callable by contract owner.

**deactivate-client**
```clarity
(deactivate-client (client-id uint))
```
Deactivates a client account.

**deactivate-attorney**
```clarity
(deactivate-attorney (attorney-id uint))
```
Deactivates an attorney account.

**withdraw-earnings**
```clarity
(withdraw-earnings (attorney-id uint) (amount uint))
```
Allows attorneys to withdraw their accumulated earnings. Callable by the attorney.

**emergency-withdraw**
```clarity
(emergency-withdraw (recipient principal))
```
Emergency function to withdraw all contract funds. Only callable by contract owner.

## Read-Only Functions

**get-client** / **get-attorney** / **get-case** / **get-time-entry** / **get-invoice** / **get-payment**
```clarity
(get-[entity] (id uint))
```
Retrieves entity information by ID.

**get-retainer**
```clarity
(get-retainer (client-id uint) (attorney-id uint))
```
Retrieves retainer agreement details.

**calculate-bill-amount**
```clarity
(calculate-bill-amount (minutes uint) (rate uint))
```
Calculates billable amount from minutes and hourly rate.

**is-client-active** / **is-attorney-active**
```clarity
(is-[entity]-active (id uint))
```
Checks if an account is active.

**is-overdue**
```clarity
(is-overdue (invoice-id uint))
```
Checks if an invoice is past its due date.

**get-platform-stats**
```clarity
(get-platform-stats)
```
Returns comprehensive platform statistics including total counts of all entities.

**get-retainer-balance**
```clarity
(get-retainer-balance (client-id uint) (attorney-id uint))
```
Returns available retainer balance.

**get-attorney-earnings**
```clarity
(get-attorney-earnings (attorney-id uint))
```
Returns total earnings for an attorney.

**get-time-billing-info**
```clarity
(get-time-billing-info (time-id uint))
```
Returns billing details for a time entry.

## Error Codes

### Authorization Errors (100-199)
- 100: Unauthorized access
- 101: Not platform owner

### Entity Validation Errors (200-299)
- 200-202: Client errors (not found, already exists, inactive)
- 203-205: Attorney errors (not found, already exists, inactive)
- 206-208: Case errors (not found, already exists, closed)

### Financial Transaction Errors (300-399)
- 300-309: Various financial validation errors including invalid amounts, rates, insufficient funds

### Time Tracking Errors (400-499)
- 400-403: Time entry validation errors

### Input Validation Errors (500-599)
- 500-508: General input validation errors

## Security Considerations

- Contract owner has administrative privileges for most operations
- Attorneys can only log time for their own cases
- Clients can only make payments from their registered wallets
- Retainer funds are held by the contract until deduction or termination
- Platform fees are automatically deducted and sent to contract owner
- Time entries cannot be modified after being invoiced

## Usage Example

1. Register a client and attorney
2. Create a case linking them
3. Attorney logs billable time
4. Create invoice based on logged time
5. Client pays invoice (platform fee automatically deducted)
6. Attorney withdraws earnings