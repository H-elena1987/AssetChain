# Asset Chain Smart Contract

A Clarity smart contract for creating a tamper-proof registry of public assets using NFTs on the Stacks blockchain. Each public asset is represented as a unique NFT, enabling transparent tracking of ownership, status, and metadata.

## Overview

The Asset Chain contract provides a secure and transparent way for government agencies and public organizations to register, track, and manage public assets such as vehicles, land, equipment, and infrastructure. By leveraging blockchain technology and NFTs, the system ensures immutable records and prevents unauthorized modifications.

## Features

- **NFT-Based Asset Registry**: Each asset is represented as a unique SIP-009 compliant NFT
- **Metadata Management**: Comprehensive metadata tracking including asset type, description, and status
- **Ownership Tracking**: Transparent ownership records with transfer capabilities
- **Metadata Locking**: Ability to permanently lock asset metadata to prevent tampering
- **Input Validation**: Robust validation for all user inputs to ensure data integrity
- **Admin Controls**: Restricted minting and configuration functions for authorized users

## Contract Structure

### Constants and Error Codes

```clarity
CONTRACT-OWNER          ; The deployer of the contract
ERR-NOT-AUTHORIZED     ; u300 - Unauthorized access attempt
ERR-ASSET-NOT-FOUND    ; u301 - Asset does not exist
ERR-METADATA-LOCKED    ; u302 - Metadata is locked for editing
ERR-INVALID-STATUS     ; u303 - Invalid status value
ERR-INVALID-INPUT      ; u304 - Invalid input parameter
```

### Data Structures

**Asset Metadata Map:**
- `asset-type`: Type of asset (up to 50 ASCII characters)
- `description`: Detailed description (up to 512 UTF-8 characters)
- `registration-date`: Block height when asset was registered
- `status`: Current status ("active" or "decommissioned")
- `metadata-locked`: Boolean flag preventing further metadata changes

## Functions

### Admin Functions

#### `set-contract-uri(new-uri)`
Updates the contract's base URI for metadata.
- **Access**: Contract owner only
- **Parameters**: `new-uri` (string-ascii 256)
- **Returns**: `(response bool uint)`

### NFT Core Functions (SIP-009 Compliance)

#### `get-last-token-id()`
Returns the ID of the most recently minted asset.
- **Returns**: `(response uint uint)`

#### `get-token-uri(token-id)`
Returns the metadata URI for a specific asset.
- **Parameters**: `token-id` (uint)
- **Returns**: `(response (optional (string-ascii 256)) uint)`

#### `get-owner(token-id)`
Returns the owner of a specific asset.
- **Parameters**: `token-id` (uint)
- **Returns**: `(response (optional principal) uint)`

#### `transfer(token-id, sender, recipient)`
Transfers ownership of an asset from sender to recipient.
- **Access**: Asset owner only
- **Parameters**: 
  - `token-id` (uint)
  - `sender` (principal)
  - `recipient` (principal)
- **Returns**: `(response bool uint)`

### Asset Management Functions

#### `mint-asset(recipient, asset-type, description, initial-status)`
Creates a new asset NFT and assigns it to a public agency.
- **Access**: Contract owner only
- **Parameters**:
  - `recipient` (principal) - The agency receiving the asset
  - `asset-type` (string-ascii 50) - Type of asset
  - `description` (string-utf8 512) - Asset description
  - `initial-status` (string-ascii 20) - Initial status
- **Returns**: `(response uint uint)` - The new token ID
- **Validation**: All inputs are validated before processing

#### `update-asset-metadata(token-id, new-description, new-status)`
Updates the metadata of an existing asset.
- **Access**: Asset owner only
- **Parameters**:
  - `token-id` (uint)
  - `new-description` (string-utf8 512)
  - `new-status` (string-ascii 20)
- **Returns**: `(response bool uint)`
- **Requirements**: Metadata must not be locked

#### `lock-asset-metadata(token-id)`
Permanently locks the metadata of an asset to prevent further changes.
- **Access**: Asset owner only
- **Parameters**: `token-id` (uint)
- **Returns**: `(response bool uint)`
- **Note**: This action is irreversible

### Read-Only Functions

#### `get-asset-metadata(token-id)`
Retrieves the complete metadata for a specific asset.
- **Parameters**: `token-id` (uint)
- **Returns**: `(optional metadata-object)`

#### `get-contract-uri()`
Returns the current contract URI.
- **Returns**: `(string-ascii 256)`

#### `asset-exists(token-id)`
Checks if an asset with the given token ID exists.
- **Parameters**: `token-id` (uint)
- **Returns**: `bool`

#### `get-asset-count()`
Returns the total number of assets minted.
- **Returns**: `uint`

## Validation Rules

The contract includes comprehensive input validation:

- **Asset Type**: Must be 1-50 characters, non-empty
- **Description**: Must be 1-512 characters, non-empty
- **Status**: Must be either "active" or "decommissioned"
- **URI**: Must be 1-256 characters, non-empty
- **Principal**: Must be a valid principal address

## Usage Examples

### Deploying the Contract

```bash
clarinet deploy --testnet
```

### Minting a New Asset

```clarity
(contract-call? .asset-chain mint-asset 
  'SP1HTBVD3JG9C05J7HBJTHGR0GGW7KX17ECMHR.agency
  "Government Vehicle"
  "2024 Ford Police Cruiser - License: ABC-123"
  "active")
```

### Updating Asset Metadata

```clarity
(contract-call? .asset-chain update-asset-metadata 
  u1 
  "2024 Ford Police Cruiser - License: ABC-123 (Maintenance Required)"
  "active")
```

### Transferring Asset Ownership

```clarity
(contract-call? .asset-chain transfer 
  u1 
  'SP1HTBVD3JG9C05J7HBJTHGR0GGW7KX17ECMHR.agency-a
  'SP2HTBVD3JG9C05J7HBJTHGR0GGW7KX17ECMHR.agency-b)
```

### Locking Asset Metadata

```clarity
(contract-call? .asset-chain lock-asset-metadata u1)
```

## Security Features

- **Access Control**: Only the contract owner can mint new assets
- **Ownership Verification**: Only asset owners can transfer or update their assets
- **Input Validation**: All user inputs are validated to prevent invalid data
- **Metadata Locking**: Assets can be permanently locked to prevent tampering
- **Immutable Records**: Blockchain-based storage ensures tamper-proof records

## Testing

### Prerequisites

- Clarinet 0.31.1 or compatible version
- Stacks blockchain development environment

### Running Tests

```bash
# Check contract syntax and warnings
clarinet check

# Run unit tests (if available)
clarinet test

# Start local development environment
clarinet integrate
```

## Development Environment

This contract is compatible with:
- **Clarinet**: 0.31.1+
- **Stacks**: Stacks 2.0+
- **Clarity**: 2.0+

## Error Handling

All functions return appropriate error responses:

| Error Code | Constant | Description |
|------------|----------|-------------|
| u300 | ERR-NOT-AUTHORIZED | Unauthorized access attempt |
| u301 | ERR-ASSET-NOT-FOUND | Asset does not exist |
| u302 | ERR-METADATA-LOCKED | Metadata is locked for editing |
| u303 | ERR-INVALID-STATUS | Invalid status value provided |
| u304 | ERR-INVALID-INPUT | Invalid input parameter |

## Use Cases

- **Government Asset Management**: Track vehicles, equipment, and infrastructure
- **Public Land Registry**: Manage public land ownership and usage
- **Equipment Lifecycle**: Monitor asset status from acquisition to decommissioning
- **Audit Trails**: Provide transparent records for public accountability
- **Inter-Agency Transfers**: Facilitate secure asset transfers between departments

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Ensure all tests pass with `clarinet check`
5. Submit a pull request

## License

This contract is provided as-is for educational and development purposes. Please ensure compliance with local regulations when deploying for production use.

## Support

For issues or questions about the contract implementation, please refer to:
- [Stacks Documentation](https://docs.stacks.co/)
- [Clarity Language Reference](https://docs.stacks.co/clarity/)
- [Clarinet Documentation](https://github.com/hirosystems/clarinet)

---

**Version**: 1.0.0  
**Last Updated**: September 2025  
**Clarity Version**: 2.0+  
**Clarinet Compatibility**: 0.31.1+