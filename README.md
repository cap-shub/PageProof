# PageProof

A Stacks blockchain smart contract that issues unique NFTs for rare books, creating a cryptographic, on-chain record of authenticity and publishing history.

## Table of Contents

- [Overview](#overview)
- [Features](#features)
- [Technical Specifications](#technical-specifications)
- [Installation](#installation)
- [Usage Examples](#usage-examples)
- [Contract Functions](#contract-functions)
- [Deployment Guide](#deployment-guide)
- [Security Notes](#security-notes)
- [License](#license)

## Overview

PageProof provides a decentralized solution for authenticating and tracking the provenance of rare books. Each book receives a unique NFT certificate that contains detailed metadata including title, author, ISBN, publication year, edition, publisher, and condition grade. The contract maintains a complete ownership history, enabling collectors, dealers, and institutions to verify authenticity and trace provenance on-chain.

## Features

- **NFT-Based Certificates**: Each rare book receives a unique non-fungible token (SIP-009 compatible) serving as a digital certificate of authenticity
- **Comprehensive Metadata Storage**: On-chain storage of book details including title, author, ISBN, publication year, edition, publisher, and condition grade
- **Provenance Tracking**: Complete ownership history maintained on-chain with timestamps and transfer notes (up to 50 entries per book)
- **ISBN Indexing**: Quick lookup of book certificates by ISBN number
- **Authorized Registrar System**: Only approved registrars can mint new certificates, ensuring quality control
- **Condition Grade Updates**: Book owners can update the condition grade as the physical book's state changes
- **Metadata URI Support**: Links to off-chain metadata for extended information (images, detailed descriptions, etc.)
- **Contract Pause Functionality**: Emergency pause capability for contract administrator
- **Transfer with Notes**: Record custom provenance notes during ownership transfers

## Technical Specifications

| Specification | Value |
|--------------|-------|
| Blockchain | Stacks |
| Language | Clarity |
| Token Standard | SIP-009 NFT |
| Contract Version | 1.0.0 |
| Max Provenance Entries | 50 per book |
| Title Max Length | 256 UTF-8 characters |
| Author Max Length | 128 UTF-8 characters |
| ISBN Max Length | 20 ASCII characters |
| Edition Max Length | 64 UTF-8 characters |
| Publisher Max Length | 128 UTF-8 characters |
| Condition Grade Max Length | 10 ASCII characters |
| Metadata URI Max Length | 256 UTF-8 characters |

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-NOT-AUTHORIZED | Caller lacks permission for this action |
| u101 | ERR-NOT-FOUND | Requested resource does not exist |
| u102 | ERR-ALREADY-EXISTS | ISBN already registered |
| u103 | ERR-NOT-OWNER | Caller is not the token owner |
| u104 | ERR-INVALID-INPUT | Invalid input parameters |
| u105 | ERR-TRANSFER-FAILED | Transfer operation failed |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) (v1.0.0 or higher)
- [Node.js](https://nodejs.org/) (v16 or higher)
- [npm](https://www.npmjs.com/) or [yarn](https://yarnpkg.com/)

### Setup

1. Clone the repository:
```bash
git clone https://github.com/your-username/PageProof.git
cd PageProof
```

2. Install dependencies:
```bash
cd PageProof_contract
npm install
```

3. Run tests:
```bash
clarinet test
```

4. Check contract syntax:
```bash
clarinet check
```

5. Launch local development console:
```bash
clarinet console
```

## Usage Examples

### Minting a Book Certificate

```clarity
;; Mint a new book certificate (must be contract owner or authorized registrar)
(contract-call? .PageProof mint-book-certificate
    u"The Great Gatsby"                           ;; title
    u"F. Scott Fitzgerald"                        ;; author
    "978-0743273565"                              ;; isbn
    u1925                                         ;; publication-year
    u"First Edition"                              ;; edition
    u"Charles Scribner's Sons"                    ;; publisher
    "VG+"                                         ;; condition-grade
    u"ipfs://QmXyz..."                            ;; metadata-uri
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7   ;; recipient
)
```

### Transferring Ownership

```clarity
;; Standard transfer
(contract-call? .PageProof transfer
    u1                                            ;; token-id
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7   ;; sender (current owner)
    'SP3FBR2AGK5H9QBDH3EEN6DF8EK8JY7RX8QJ5SVTE   ;; recipient
)

;; Transfer with provenance note
(contract-call? .PageProof transfer-with-note
    u1                                            ;; token-id
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7   ;; sender
    'SP3FBR2AGK5H9QBDH3EEN6DF8EK8JY7RX8QJ5SVTE   ;; recipient
    u"Acquired at Christie's auction, lot #247"   ;; note
)
```

### Verifying Book Authenticity

```clarity
;; Verify a book certificate and get full details
(contract-call? .PageProof verify-book-certificate u1)

;; Returns:
;; {
;;     is-valid: true,
;;     owner: (some 'SP...),
;;     metadata: { title: ..., author: ..., ... },
;;     provenance: (list { owner: ..., timestamp: ..., notes: ... } ...)
;; }
```

### Looking Up by ISBN

```clarity
;; Get token ID from ISBN
(contract-call? .PageProof get-token-by-isbn "978-0743273565")
;; Returns: (some u1)
```

### Updating Book Condition

```clarity
;; Update condition grade (owner only)
(contract-call? .PageProof update-condition-grade u1 "VG")
```

## Contract Functions

### Public Functions

#### mint-book-certificate
Mints a new NFT certificate for a rare book.

| Parameter | Type | Description |
|-----------|------|-------------|
| title | string-utf8 256 | Book title |
| author | string-utf8 128 | Author name |
| isbn | string-ascii 20 | ISBN number (must be unique) |
| publication-year | uint | Year of publication |
| edition | string-utf8 64 | Edition information |
| publisher | string-utf8 128 | Publisher name |
| condition-grade | string-ascii 10 | Book condition (e.g., "Mint", "VG+", "Good") |
| metadata-uri | string-utf8 256 | URI to extended metadata |
| recipient | principal | Address to receive the NFT |

**Authorization**: Contract owner or authorized registrar only

#### transfer
Transfers a book certificate to a new owner with automatic provenance tracking.

| Parameter | Type | Description |
|-----------|------|-------------|
| token-id | uint | Token ID to transfer |
| sender | principal | Current owner address |
| recipient | principal | New owner address |

#### transfer-with-note
Transfers a book certificate with a custom provenance note.

| Parameter | Type | Description |
|-----------|------|-------------|
| token-id | uint | Token ID to transfer |
| sender | principal | Current owner address |
| recipient | principal | New owner address |
| note | string-utf8 256 | Custom provenance note |

#### update-condition-grade
Updates the condition grade of a book.

| Parameter | Type | Description |
|-----------|------|-------------|
| token-id | uint | Token ID to update |
| new-grade | string-ascii 10 | New condition grade |

**Authorization**: Token owner only

#### update-metadata-uri
Updates the metadata URI for a book.

| Parameter | Type | Description |
|-----------|------|-------------|
| token-id | uint | Token ID to update |
| new-uri | string-utf8 256 | New metadata URI |

**Authorization**: Token owner only

#### add-registrar
Adds an address as an authorized registrar.

| Parameter | Type | Description |
|-----------|------|-------------|
| registrar | principal | Address to authorize |

**Authorization**: Contract owner only

#### remove-registrar
Removes an address from authorized registrars.

| Parameter | Type | Description |
|-----------|------|-------------|
| registrar | principal | Address to remove |

**Authorization**: Contract owner only

#### set-paused
Pauses or unpauses the contract.

| Parameter | Type | Description |
|-----------|------|-------------|
| paused | bool | True to pause, false to unpause |

**Authorization**: Contract owner only

### Read-Only Functions

| Function | Parameters | Returns | Description |
|----------|------------|---------|-------------|
| get-owner | token-id: uint | (response (optional principal) uint) | Gets the owner of a token |
| get-book-metadata | token-id: uint | (optional {...}) | Gets complete book metadata |
| get-token-by-isbn | isbn: string-ascii 20 | (optional uint) | Looks up token ID by ISBN |
| get-provenance-history | token-id: uint | (optional (list 50 {...})) | Gets complete ownership history |
| get-last-token-id | none | (response uint uint) | Gets the last minted token ID |
| is-registrar | registrar: principal | bool | Checks if address is authorized registrar |
| is-paused | none | bool | Checks if contract is paused |
| get-token-uri | token-id: uint | (response (optional string-utf8 256) uint) | Gets metadata URI (SIP-009 compliant) |
| verify-book-certificate | token-id: uint | (response {...} uint) | Verifies certificate and returns full details |

## Deployment Guide

### Testnet Deployment

1. Configure your Clarinet.toml with testnet settings:
```toml
[network]
name = "testnet"
```

2. Deploy using Clarinet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

3. Or deploy via Stacks CLI:
```bash
stx deploy_contract PageProof_contract/contracts/PageProof.clar PageProof --testnet
```

### Mainnet Deployment

1. Ensure thorough testing on testnet
2. Update the NFT trait implementation for production:
```clarity
;; Replace the local trait definition with:
(impl-trait 'SP2PABAF9FTAJYNFZH93XENAJ8FVY99RRM50D2JG9.nft-trait.nft-trait)
```

3. Deploy to mainnet:
```bash
clarinet deployments generate --mainnet
clarinet deployments apply --mainnet
```

### Post-Deployment

1. Verify contract deployment on [Stacks Explorer](https://explorer.stacks.co)
2. Add authorized registrars:
```clarity
(contract-call? .PageProof add-registrar 'SP...)
```
3. Test minting functionality with a sample book

## Security Notes

### Access Control
- **Contract Owner**: The deploying address becomes the immutable contract owner with full administrative privileges
- **Authorized Registrars**: Only the contract owner can add/remove registrars who can mint new certificates
- **Token Owners**: Can transfer their tokens and update condition grades and metadata URIs

### Security Features
- **Pause Mechanism**: Contract can be paused in emergencies to prevent minting and transfers
- **ISBN Uniqueness**: Each ISBN can only be registered once, preventing duplicate certificates
- **Authorization Checks**: All sensitive operations include proper authorization validation
- **Input Validation**: Publication year must be greater than zero

### Recommendations
- Store the contract owner private key securely (consider multisig for production)
- Vet authorized registrars carefully before adding them
- Implement off-chain verification processes to validate book authenticity before minting
- Back up metadata URIs and ensure IPFS pinning for permanence
- Monitor contract events for suspicious activity
- Consider implementing a time-lock for administrative actions in future versions

### Limitations
- Provenance history is limited to 50 entries per book
- Contract owner cannot be changed after deployment
- Burned tokens cannot be recovered

## License

This project is licensed under the MIT License. See the LICENSE file for details.
