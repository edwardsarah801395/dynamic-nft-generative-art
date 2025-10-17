# Dynamic NFT Platform with Oracle Integration

## Overview

This PR implements a platform for creating NFTs that evolve over time based on external data sources. The implementation includes two core contracts:

1. **Dynamic Metadata Updater**: Manages NFT metadata evolution based on oracle data
2. **Oracle Data Integration**: Connects to external data sources like weather, finance, and sports

## Key Features

- NFTs that transform based on real-world events
- Artist-defined evolution rules
- Comprehensive metadata history for provenance
- Secure oracle data validation
- Flexible access control for data sources

## Implementation Details

### Dynamic Metadata Updater Contract

- Implemented non-fungible token functionality
- Created metadata structures for tracking NFT state changes
- Built evolution state transitions with rule-based validation
- Added history tracking for complete provenance

### Oracle Data Integration Contract

- Implemented data source registration and validation
- Built caching system to minimize costs
- Created request/response pattern for async updates
- Added trust scoring for data sources

## Testing

All contracts pass the Clarinet check validation and automated tests.

```
clarinet check ✓
npm test ✓
```

## Next Steps

- Add integration tests with sample oracle data
- Implement frontend interfaces for artists
- Create sample NFT collections to demonstrate evolution