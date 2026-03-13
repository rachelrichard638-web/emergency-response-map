## Overview

This smart contract provides a decentralized platform for emergency response coordination where verified responders can:
- Register as verified emergency responders
- Report and update emergency incidents with location data
- Submit and track aid requests for specific incidents
- Update rescue operation statuses
- Coordinate resource allocation across multiple emergency sites
- Maintain transparent audit trails of all response activities

## Features

### Responder Management
- Registration system for emergency responders
- Verification status tracking
- Responder profiles with contact information
- Activity logging for accountability

### Incident Tracking
- Create and update emergency incidents
- Geographic coordinates for precise location tracking
- Severity levels (critical, high, medium, low)
- Incident status updates (active, in-progress, resolved)
- Real-time incident count tracking

### Aid Request System
- Submit aid requests linked to specific incidents
- Track request status (pending, fulfilled, cancelled)
- Specify aid types and quantities needed
- Monitor fulfillment by verified responders

### Rescue Operations
- Update rescue locations with coordinates
- Track rescue operation progress
- Link operations to specific incidents
- Record responder assignments

## Contract Functions

### Public Functions

- `register-responder` - Register as an emergency responder
- `verify-responder` - Verify a responder (admin only)
- `create-incident` - Report a new emergency incident
- `update-incident-status` - Update incident status
- `submit-aid-request` - Request aid for an incident
- `fulfill-aid-request` - Mark aid request as fulfilled
- `update-rescue-location` - Update rescue operation location
- `update-incident-severity` - Modify incident severity level

### Read-Only Functions

- `get-responder` - Retrieve responder information
- `get-incident` - Get incident details
- `get-aid-request` - View aid request information
- `is-verified-responder` - Check responder verification status
- `get-incidents-count` - Get total number of incidents
- `get-active-incidents-count` - Count active incidents

## Data Structures

### Responder
- Principal address
- Name and contact information
- Verification status
- Registration timestamp
- Total incidents responded to

### Incident
- Unique incident ID
- Geographic coordinates (latitude, longitude)
- Incident type and description
- Severity level
- Status (active, in-progress, resolved)
- Reporting responder
- Creation and update timestamps

### Aid Request
- Request ID
- Linked incident ID
- Aid type and quantity
- Status (pending, fulfilled, cancelled)
- Requesting and fulfilling responders
- Timestamps

## Usage

### For Emergency Responders

1. Register as a responder using `register-responder`
2. Wait for admin verification
3. Report incidents using `create-incident`
4. Submit aid requests with `submit-aid-request`
5. Update rescue locations as operations progress
6. Mark aid requests fulfilled when completed

### For Administrators

1. Verify registered responders
2. Monitor incident reports
3. Track response coordination
4. Review audit trails

## Security

- Only verified responders can create incidents and aid requests
- Only the contract owner can verify responders
- Incident updates restricted to verified responders
- Aid request fulfillment tracked with responder identity
- All operations are immutable and auditable

## Technical Details

- Written in Clarity smart contract language
- Deployed on Stacks blockchain
- No external dependencies or cross-contract calls
- Gas-optimized data structures
- Comprehensive error handling

## Error Codes

- `u100` - Unauthorized (not contract owner)
- `u101` - Responder already registered
- `u102` - Responder not found
- `u103` - Not a verified responder
- `u104` - Incident not found
- `u105` - Aid request not found
- `u106` - Invalid status transition
- `u107` - Invalid severity level
- `u108` - Invalid coordinates
- `u109` - Cannot update resolved incident
- `u110` - Request already fulfilled

## License

MIT License
