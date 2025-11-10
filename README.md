# Trucking Hours of Service Compliance

A blockchain-based transportation safety platform that tracks commercial driver hours, enforces mandatory rest requirements, prevents Hours of Service (HOS) violations, and ensures Department of Transportation (DOT) regulatory compliance for safer roads.

## Overview

This platform leverages smart contracts to provide transparent, tamper-proof tracking of commercial driver duty status, driving hours, rest periods, and compliance with Federal Motor Carrier Safety Administration (FMCSA) Hours of Service regulations.

## Core Features

### 1. **Driver Registration & Profile Management**
- Register commercial drivers with CDL information
- Store driver license class, endorsements, and credentials
- Track driver status (active, suspended, off-duty)
- Maintain driver employment history and carrier assignments

### 2. **Hours of Service Tracking**
- Record duty status changes (off-duty, sleeper berth, driving, on-duty not driving)
- Track driving hours in real-time with blockchain timestamps
- Monitor 11-hour driving window compliance
- Track 14-hour on-duty window
- Enforce 70-hour/8-day and 60-hour/7-day limits
- Calculate available hours automatically

### 3. **Rest Period Enforcement**
- Mandatory 30-minute break after 8 hours driving
- 10-hour minimum off-duty/sleeper berth period
- 34-hour restart period tracking
- Break compliance verification

### 4. **Violation Prevention & Detection**
- Real-time violation warnings before limits reached
- Automatic violation flagging when rules broken
- Severity classification (minor, major, critical)
- Violation history tracking
- Carrier violation summaries

### 5. **DOT Compliance Reporting**
- Generate compliant electronic logging device (ELD) records
- Automated daily logs of record (DLOR)
- Monthly summary reports
- Violation reports for inspections
- Audit trail for regulatory reviews

### 6. **Carrier Fleet Management**
- Register motor carriers with DOT numbers
- Assign drivers to carriers
- Fleet-wide compliance monitoring
- Carrier safety ratings based on violations
- Driver availability tracking for dispatch

## Smart Contract: hours-compliance-monitor

The core smart contract implements comprehensive HOS tracking with the following capabilities:

### Data Structures

- **Drivers**: Complete driver profiles with CDL info and status
- **Duty Status Changes**: Time-stamped records of all status changes
- **Driving Periods**: Detailed driving session records
- **Rest Periods**: Break and off-duty period tracking
- **Violations**: Complete violation history with severity levels
- **Carriers**: Motor carrier registry and fleet management
- **Compliance Summary**: Rolling 8-day and monthly statistics

### Access Control

- Contract owner for carrier and driver registration
- Driver self-reporting of duty status
- Carrier access to fleet driver data
- Regulatory read access for compliance verification

### Safety Features

- Real-time hours calculation
- Automatic violation detection
- Immutable audit trail
- Timestamp verification
- Status change validation

## Technical Architecture

### Technology Stack
- **Blockchain**: Stacks blockchain
- **Smart Contract Language**: Clarity
- **Development Framework**: Clarinet

### Regulatory Compliance
- **FMCSA Hours of Service Rules**: 49 CFR Part 395
- **ELD Mandate**: 49 CFR Part 395 Subpart B
- **Record Retention**: 6-month rolling history
- **Data Integrity**: Tamper-proof blockchain storage

## Use Cases

1. **Long-Haul Trucking**: Cross-country shipment HOS compliance
2. **Local Delivery**: Short-haul exemption tracking
3. **Fleet Management**: Carrier-wide safety monitoring
4. **DOT Inspections**: Instant compliance verification at weigh stations
5. **Safety Audits**: Historical review of driver HOS patterns
6. **Dispatch Optimization**: Real-time driver availability for load assignment

## Getting Started

### Prerequisites
- Clarinet installed
- Stacks wallet for deployment
- Understanding of FMCSA HOS regulations

### Installation

```bash
# Clone the repository
git clone <repository-url>
cd Trucking-hours-of-service-compliance

# Check contract syntax
clarinet check

# Run tests
clarinet test

# Deploy to testnet
clarinet deploy --testnet
```

### Contract Deployment

The `hours-compliance-monitor` contract should be deployed by a trusted transportation authority or carrier organization responsible for fleet compliance.

## Usage Examples

### Register a Driver
```clarity
(contract-call? .hours-compliance-monitor register-driver
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7
  "John Smith"
  u1  ;; CDL Class A
  true ;; Active status
)
```

### Record Duty Status Change
```clarity
(contract-call? .hours-compliance-monitor record-duty-status
  u1  ;; Status: driving
  "Loaded, en route to destination"
)
```

### Check Driver Hours Available
```clarity
(contract-call? .hours-compliance-monitor get-available-hours
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7
)
```

## HOS Rules Summary

### Property-Carrying Drivers
- **11-Hour Driving Limit**: Maximum 11 hours driving after 10 consecutive hours off duty
- **14-Hour Limit**: May not drive beyond 14th hour after coming on duty
- **30-Minute Break**: Required after 8 cumulative hours driving
- **60/70-Hour Limit**: May not drive after 60/70 hours on duty in 7/8 consecutive days
- **34-Hour Restart**: At least 34 consecutive hours off duty restarts 7/8-day period

### Passenger-Carrying Drivers
- **10-Hour Driving Limit**: Maximum 10 hours driving after 8 consecutive hours off duty
- **15-Hour Limit**: May not drive beyond 15th hour after coming on duty
- **60/70-Hour Limit**: Same as property-carrying
- **8-Hour Break**: Required before driving

## Compliance & Standards

- **FMCSA Compliance**: Full adherence to 49 CFR Part 395
- **ELD Technical Specifications**: Compatible with ELD mandate requirements
- **Data Portability**: Export formats for regulatory systems
- **Privacy Protection**: Driver data secured with blockchain cryptography
- **Interstate Commerce**: Applicable to interstate commercial motor vehicle operations

## Roadmap

- [ ] Mobile app for driver duty status reporting
- [ ] Integration with GPS/telematics for automatic location logging
- [ ] Advanced analytics for fatigue risk management
- [ ] Multi-modal support (rail, maritime hours of service)
- [ ] Predictive violation warnings based on route planning
- [ ] Integration with DOT's Federal Motor Carrier Safety Information System (MCMIS)

## Contributing

Contributions are welcome! Please read our contributing guidelines and submit pull requests for any enhancements.

## License

This project is licensed under the MIT License - see LICENSE file for details.

## Support

For technical support or questions:
- Open an issue in the GitHub repository
- Contact the development team
- Review FMCSA HOS regulations at [fmcsa.dot.gov](https://www.fmcsa.dot.gov)

## Acknowledgments

Built to improve transportation safety through transparent, automated Hours of Service compliance and fatigue prevention.
