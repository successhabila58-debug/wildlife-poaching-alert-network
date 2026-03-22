## Overview

The Wildlife Poaching Alert Network addresses the critical challenge of wildlife conservation by providing community rangers with a trustless platform to document poaching incidents in real-time. By leveraging blockchain technology, the system ensures data integrity, prevents tampering, and creates accountability across conservation efforts.

### Core Features

- **GPS-Verified Reporting**: Rangers submit alerts with precise latitude/longitude coordinates
- **Reputation System**: Automated scoring mechanism rewards accurate reporting and penalizes false alarms
- **Multi-Ranger Verification**: Independent verification by other rangers increases alert credibility
- **Regional Tracking**: Geographic aggregation of incidents for pattern analysis
- **Species Monitoring**: Track targeted species and identify high-risk populations
- **Response Documentation**: Record intervention outcomes and response times
- **Status Management**: Track alerts through their lifecycle from pending to resolved

## Smart Contract Architecture

### Data Structures

#### Ranger Registry
Each ranger is tracked with:
- Unique identifier and registration timestamp
- Name and operational region
- Reputation score (starts at 100)
- Report statistics (total, verified, false alarms)
- Active status flag

#### Alert Records
Comprehensive incident tracking includes:
- GPS coordinates (latitude/longitude in microunits)
- Species affected and poacher count
- Vehicle and weapon descriptions
- Severity classification (low, medium, high, critical)
- Status progression tracking
- Evidence hash for proof verification
- Verification and resolution timestamps

#### Regional Statistics
Aggregated data per region:
- Total and active alert counts
- Resolution statistics
- Latest incident timestamp

#### Species Monitoring
Per-species tracking:
- Total incident count
- Latest occurrence timestamp
- High-risk designation (≥10 incidents)

## Key Functions

### Registration
```clarity
(register-ranger (name (string-ascii 50)) (region (string-ascii 100)))
```
Allows community members to register as rangers and receive an initial reputation score of 100.

### Alert Submission
```clarity
(submit-alert 
  (latitude int) 
  (longitude int)
  (region (string-ascii 100))
  (species (string-ascii 50))
  (poacher-count uint)
  (vehicle-description (string-ascii 200))
  (weapon-type (string-ascii 100))
  (severity uint)
  (evidence-hash (string-ascii 64))
  (additional-notes (string-ascii 500)))
```
Rangers report incidents with detailed information. Coordinates are validated (lat: ±90°, lon: ±180°). Successful submission awards 10 reputation points.

### Verification
```clarity
(verify-alert 
  (alert-id uint) 
  (verification-notes (string-ascii 300)) 
  (confidence-level uint))
```
Rangers with ≥50 reputation can verify others' reports. Cannot verify own alerts. Awards 5 reputation points.

### Status Updates
```clarity
(update-alert-status (alert-id uint) (new-status uint))
```
Active rangers can update alert status through the lifecycle:
1. Pending → Verified → Investigating → Resolved
2. Pending → False Alarm (triggers 20-point reputation penalty)

### Response Recording
```clarity
(record-response 
  (alert-id uint) 
  (responders (list 10 principal)) 
  (outcome (string-ascii 200)))
```
Document intervention details and calculate response time from initial report.

## Reputation System

The system maintains ranger credibility through automated scoring:

**Rewards:**
- Submit alert: +10 points
- Verify alert: +5 points

**Penalties:**
- False alarm: -20 points

**Thresholds:**
- Minimum 50 reputation required to verify alerts
- Score cannot drop below 0

**Success Rate Calculation:**
```
Success Rate = (Verified Reports / Total Reports) × 100
```

## Data Validation

### Coordinate System
GPS coordinates use microunit precision (6 decimal places):
- Latitude: -90,000,000 to 90,000,000 (±90°)
- Longitude: -180,000,000 to 180,000,000 (±180°)

### Severity Levels
1. Low - Minor disturbance or single suspect
2. Medium - Active tracking or multiple suspects
3. High - Active poaching in progress
4. Critical - Mass killing event or armed group

### Status Flow
```
Pending → Verified → Investigating → Resolved
         ↓
    False Alarm
```

## Read-Only Functions

Query system state without transaction costs:
- `get-alert` - Retrieve full alert details
- `get-ranger-info` - Access ranger profile
- `get-regional-stats` - Regional incident aggregation
- `get-species-stats` - Species-specific tracking
- `get-ranger-reputation` - Current reputation score
- `calculate-ranger-success-rate` - Percentage of verified reports
- `is-alert-active` - Check if alert requires action
- `get-total-alerts` - Global alert count
- `get-total-rangers` - Total registered rangers
- `get-total-resolved-alerts` - Completed incident count

## Security Considerations

1. **Authorization**: All submission/update functions require active ranger registration
2. **Self-Verification Prevention**: Rangers cannot verify their own alerts
3. **Reputation Gating**: Verification requires minimum 50 reputation points
4. **Coordinate Validation**: GPS bounds enforced on all submissions
5. **Evidence Requirements**: All alerts must include evidence hash
6. **Status Integrity**: Only valid status transitions permitted
7. **Owner Controls**: Emergency contact updates and ranger reactivation restricted to contract owner

## Use Cases

### Real-Time Incident Reporting
Rangers in the field submit immediate alerts with location proof, creating timestamped records of poaching activity.

### Pattern Analysis
Regional statistics and species tracking enable conservationists to identify hotspots and target high-risk areas.

### Verification Network
Multiple rangers can independently verify incidents, increasing data reliability for law enforcement.

### Accountability
Immutable blockchain records prevent report tampering and provide evidence for legal proceedings.

### Resource Allocation
Response time tracking and active alert queries help coordinate rapid intervention efforts.

## Installation & Setup

### Prerequisites
- Clarinet CLI
- Node.js and npm (for testing)

### Clone and Install
```bash
cd ~/Documents/OCTOBERRESUB
git clone <repository-url>
cd wildlife-poaching-alert-network
npm install
```

### Validate Contract
```bash
clarinet check
```

### Run Tests
```bash
npm test
```

### Console Deployment
```bash
clarinet console
```

## Testing

The project includes comprehensive test coverage:
```bash
npm install
npm test
```

## Project Structure
```
wildlife-poaching-alert-network/
├── contracts/
│   └── wildlife-alert-registry.clar
├── tests/
│   └── wildlife-alert-registry.test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── docs/
│   ├── pr-description.md
│   ├── pr-title.txt
│   └── commit-message.txt
├── Clarinet.toml
├── package.json
└── README.md
```

## Future Enhancements

- Multi-signature verification requirements for critical alerts
- Token rewards for high-reputation rangers
- Integration with wildlife camera trap networks
- Machine learning analysis of incident patterns
- Mobile app integration for field rangers
- Satellite imagery evidence linking

## Contributing

This is a conservation-focused open-source project. Contributions should prioritize:
- Data integrity and security
- User experience for field rangers
- Performance in low-connectivity environments
- Integration with existing conservation tools

## License

MIT License - Built for wildlife conservation

## Contact

For system administration or emergency response coordination, contact the network through the designated emergency contact principal.

---

**Built with Clarity on Stacks blockchain** - Protecting wildlife through decentralized technology
