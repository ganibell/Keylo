# Keylo - Portal Access Control System

A Clarity smart contract for the Stacks blockchain that provides a flexible access control system for managing digital gateways with granular entry permissions.

## Overview

Keylo is a smart contract that allows users to create and manage virtual "gateways" with customizable access controls. Think of it as a digital door system where administrators can control who can open and close specific gateways, with a complete audit trail of all actions.

## Features

- **Gateway Creation**: Create unlimited gateways with custom designations
- **Access Control**: Grant or revoke open/close permissions to specific users
- **Administrative Transfer**: Transfer gateway ownership to other users
- **State Management**: Open and close gateways with permission verification
- **Audit Logging**: Automatic logging of all gateway events with timestamps
- **Flexible Permissions**: Separate permissions for opening and closing operations

## Core Concepts

### Gateways

Each gateway has the following properties:
- **Gateway ID**: Unique identifier (auto-incremented)
- **Administrator**: Principal who owns and controls the gateway
- **Designation**: Human-readable name (up to 50 ASCII characters)
- **Status**: Open (false) or Closed (true)
- **Timestamps**: Creation time and last update time

### Entry Rights

Users can be granted specific permissions for each gateway:
- **Can Close**: Permission to close an open gateway
- **Can Open**: Permission to open a closed gateway
- **Bestowed At**: Block height when permission was granted
- **Bestowed By**: Principal who granted the permission

Administrators automatically have both open and close permissions for their gateways.

## Function Reference

### Read-Only Functions

#### `get-gateway`
```clarity
(get-gateway (gateway-id uint))
```
Retrieves complete gateway information.

**Returns**: `(optional gateway-data)`

#### `get-gateway-status`
```clarity
(get-gateway-status (gateway-id uint))
```
Returns whether a gateway is closed or open.

**Returns**: `(response bool uint)` - true if closed, false if open

#### `get-entry-right`
```clarity
(get-entry-right (gateway-id uint) (user principal))
```
Retrieves a user's permissions for a specific gateway.

**Returns**: `(optional entry-rights-data)`

#### `get-gateway-counter`
```clarity
(get-gateway-counter)
```
Returns the total number of gateways created.

**Returns**: `(response uint uint)`

#### `is-gateway-administrator`
```clarity
(is-gateway-administrator (gateway-id uint) (user principal))
```
Checks if a user is the administrator of a gateway.

**Returns**: `(response bool uint)`

#### `can-user-close`
```clarity
(can-user-close (gateway-id uint) (user principal))
```
Checks if a user has permission to close a gateway.

**Returns**: `(response bool uint)`

#### `can-user-open`
```clarity
(can-user-open (gateway-id uint) (user principal))
```
Checks if a user has permission to open a gateway.

**Returns**: `(response bool uint)`

#### `get-gateway-log-entry`
```clarity
(get-gateway-log-entry (gateway-id uint) (sequence uint))
```
Retrieves a specific log entry for a gateway.

**Returns**: `(optional log-entry-data)`

#### `get-gateway-log-count`
```clarity
(get-gateway-log-count (gateway-id uint))
```
Returns the total number of logged events for a gateway.

**Returns**: `(response uint uint)`

### Public Functions

#### `create-gateway`
```clarity
(create-gateway (designation (string-ascii 50)))
```
Creates a new gateway with the caller as administrator.

**Parameters**:
- `designation`: Human-readable name for the gateway

**Returns**: `(response uint uint)` - The new gateway ID on success

**Events Logged**: `"created"`

#### `close-gateway`
```clarity
(close-gateway (gateway-id uint))
```
Closes an open gateway (requires close permission).

**Returns**: `(response bool uint)`

**Errors**:
- `err-not-found (u101)`: Gateway doesn't exist
- `err-unauthorized (u102)`: User lacks permission
- `err-gate-closed (u104)`: Gateway is already closed

**Events Logged**: `"closed"`

#### `open-gateway`
```clarity
(open-gateway (gateway-id uint))
```
Opens a closed gateway (requires open permission).

**Returns**: `(response bool uint)`

**Errors**:
- `err-not-found (u101)`: Gateway doesn't exist
- `err-unauthorized (u102)`: User lacks permission
- `err-gate-open (u105)`: Gateway is already open

**Events Logged**: `"opened"`

#### `bestow-access`
```clarity
(bestow-access (gateway-id uint) (user principal) (can-close bool) (can-open bool))
```
Grants access permissions to a user (administrator only).

**Parameters**:
- `gateway-id`: Target gateway
- `user`: Principal to grant permissions to
- `can-close`: Whether user can close the gateway
- `can-open`: Whether user can open the gateway

**Returns**: `(response bool uint)`

**Errors**:
- `err-owner-only (u100)`: Caller is not the administrator

**Events Logged**: `"access-bestowed"`

#### `revoke-right`
```clarity
(revoke-right (gateway-id uint) (user principal))
```
Removes all permissions from a user (administrator only).

**Returns**: `(response bool uint)`

**Errors**:
- `err-owner-only (u100)`: Caller is not the administrator
- `err-not-found (u101)`: User has no permissions to revoke

**Events Logged**: `"access-revoked"`

#### `transfer-administration`
```clarity
(transfer-administration (gateway-id uint) (new-administrator principal))
```
Transfers gateway ownership to another principal (administrator only).

**Returns**: `(response bool uint)`

**Errors**:
- `err-owner-only (u100)`: Caller is not the administrator

**Events Logged**: `"admin-transfer"`

#### `update-gateway-designation`
```clarity
(update-gateway-designation (gateway-id uint) (new-designation (string-ascii 50)))
```
Updates the gateway's designation/name (administrator only).

**Returns**: `(response bool uint)`

**Errors**:
- `err-owner-only (u100)`: Caller is not the administrator

**Events Logged**: `"designation-updated"`

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | `err-owner-only` | Action requires administrator privileges |
| u101 | `err-not-found` | Gateway or permission not found |
| u102 | `err-unauthorized` | User lacks required permissions |
| u103 | `err-already-exists` | Resource already exists (unused) |
| u104 | `err-gate-closed` | Gateway is already closed |
| u105 | `err-gate-open` | Gateway is already open |
| u106 | `err-invalid-time` | Invalid timestamp (unused) |

## Usage Examples

### Creating a Gateway

```clarity
(contract-call? .gateway create-gateway "Main Entrance")
;; Returns: (ok u1)
```

### Granting Access

```clarity
;; Grant both open and close permissions
(contract-call? .gateway bestow-access u1 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM true true)

;; Grant only close permission
(contract-call? .gateway bestow-access u1 'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG true false)
```

### Operating Gateways

```clarity
;; Close a gateway
(contract-call? .gateway close-gateway u1)
;; Returns: (ok true)

;; Open a gateway
(contract-call? .gateway open-gateway u1)
;; Returns: (ok true)
```

### Checking Permissions

```clarity
;; Check if user can close gateway
(contract-call? .gateway can-user-close u1 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
;; Returns: (ok true) or (ok false)
```

### Viewing Gateway Status

```clarity
;; Get complete gateway data
(contract-call? .gateway get-gateway u1)

;; Get just the open/closed status
(contract-call? .gateway get-gateway-status u1)
;; Returns: (ok false) if open, (ok true) if closed
```

### Auditing Events

```clarity
;; Get log count
(contract-call? .gateway get-gateway-log-count u1)
;; Returns: (ok u5) - 5 events logged

;; Get specific log entry
(contract-call? .gateway get-gateway-log-entry u1 u0)
;; Returns first log entry with event type, executor, and timestamp
```

## Use Cases

1. **Content Access Control**: Manage access to premium content or features
2. **Time-Based Access**: Control access to resources during specific periods
3. **Multi-Signature Operations**: Require multiple parties to open/close critical gateways
4. **Workflow Management**: Control progression through multi-step processes
5. **Resource Allocation**: Manage access to limited digital resources
6. **Event Management**: Control entry to virtual events or spaces

## Security Considerations

- Administrators have unrestricted access to their gateways
- Permission grants are permanent until explicitly revoked
- All state changes are logged and auditable
- Gateway states are immutable except through authorized functions
- No self-revocation: administrators must revoke permissions

## Best Practices

1. **Use Descriptive Designations**: Make gateways easily identifiable
2. **Minimal Permissions**: Grant only necessary permissions to users
3. **Regular Audits**: Review gateway logs periodically
4. **Transfer Planning**: Have a succession plan for gateway administration
5. **Permission Hygiene**: Revoke access when users no longer need it

## Development

### Testing

Test coverage should include:
- Gateway creation and counter incrementation
- Permission grant and revoke operations
- Open/close operations with various permission states
- Administrative transfer functionality
- Error conditions for all functions
- Log recording accuracy

### Deployment

Deploy to Stacks blockchain using Clarinet or similar tools:

```bash
clarinet contract deploy gateway
```