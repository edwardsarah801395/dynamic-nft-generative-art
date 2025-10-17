# Dynamic NFT Generative Art Platform

A platform for creating NFTs that evolve over time based on external data or owner interactions. This project leverages the Stacks blockchain and Clarity smart contracts to enable dynamic digital art that responds to real-world events.

## Features

- **Dynamic Evolution**: NFTs that change based on external data or interactions
- **Generative Art**: Artwork transforms with weather, stock markets, sports scores, or seasonal events
- **Artist Control**: Artists define evolution rules through parameters
- **Provenance Tracking**: Complete history of all NFT transformations

## Smart Contracts

### 1. Dynamic Metadata Updater (`dynamic-metadata-updater`)

This contract manages the NFT metadata that changes based on oracle data feeds:
- Implements evolution rules defined by artists
- Generates new visual representations when trigger conditions are met
- Maintains complete history of all transformations for provenance tracking
- Supports different evolution pathways based on parameterized conditions

### 2. Oracle Data Integration (`oracle-data-integration`)

This contract connects to external data sources:
- Interfaces with weather APIs, financial markets, sports results, and social media trends
- Validates data authenticity before triggering NFT updates
- Handles multiple data sources with weighted influence
- Caches data efficiently to minimize costs

## Development

This project is built using [Clarinet](https://github.com/hirosystems/clarinet), a Clarity language runtime packaged as a command line tool.

```bash
# Install dependencies
npm install

# Run tests
npm test

# Check contract syntax
clarinet check
```

## License

This project is licensed under the MIT License - see the LICENSE file for details.