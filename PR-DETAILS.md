## Artisan Craft Authenticity System

### Description
This PR introduces comprehensive smart contracts for a blockchain-based artisan craft authenticity system built on Stacks blockchain, enabling transparent verification and certification of handcrafted items.

### New Features

#### Craft Registry Contract (`craft-registry.clar`)
- **Artisan Registration**: Complete artisan profile management with workshop details and specialties
- **Craft Registration**: Detailed craft cataloging with metadata, materials, and provenance tracking
- **Ownership Management**: Transfer tracking with complete ownership history
- **Marketplace Integration**: Sale status and pricing management
- **Verification System**: Artisan verification and reputation scoring
- **Workshop Tracking**: Location and speciality verification

#### Authenticity Certificates Contract (`authenticity-certificates.clar`)
- **Certification Body Management**: Register and authorize certificate issuers
- **Certificate Issuance**: Issue tamper-proof authenticity certificates with scoring
- **Verification System**: Public certificate validation and verification logging
- **Certificate Lifecycle**: Full management from active to revoked status
- **Performance Tracking**: Certifier reputation and performance analytics
- **Anti-Counterfeiting**: Hash-based certificate validation with expiry management

### Technical Implementation
- **760+ lines of Clarity code** across both contracts
- **Comprehensive data models** with artisan profiles, craft metadata, and certificate structures
- **Advanced error handling** with 20+ specific error codes
- **Security features** including ownership validation and authorization checks
- **Gas-optimized operations** with efficient data structures

### Contract Features
- No cross-contract dependencies for simplified deployment
- Extensive read-only functions for frontend integration
- Complete audit trail for craft ownership and certification
- Scalable architecture supporting 100+ crafts per artisan
- Built-in reputation system for artisans and certifiers

### Testing Status
- ✅ All contracts pass `clarinet check` validation
- ✅ Syntax and type checking completed
- ✅ Warning analysis completed (25 expected warnings for user input handling)

### Files Modified
- `contracts/craft-registry.clar` - New contract (350+ lines)
- `contracts/authenticity-certificates.clar` - New contract (415+ lines)  
- `tests/craft-registry.test.ts` - Test scaffolding
- `tests/authenticity-certificates.test.ts` - Test scaffolding
- `Clarinet.toml` - Updated configuration

This implementation provides a robust foundation for a decentralized craft authenticity marketplace with proper verification mechanisms and comprehensive tracking capabilities.
