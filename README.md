# Cambric Synthetic Asset Protocol

A comprehensive DeFi protocol for creating, managing, and trading synthetic assets on the Stacks blockchain. Cambric enables users to gain exposure to any asset while maintaining their STX holdings through an over-collateralized synthetic asset system.

## Overview

Cambric introduces a novel synthetic asset ecosystem that allows users to mint synthetic tokens (sUSD, sBTC, sETH, etc.) backed by STX collateral. The protocol features automated liquidation mechanisms, yield farming opportunities, and decentralized governance through the CAMB token.

## Key Features

### Multi-Asset Synthetic Creation
- Create synthetic versions of any asset using STX as collateral
- Support for major cryptocurrencies and traditional assets
- Dynamic collateralization ratios based on asset volatility
- Real-time price feeds through oracle integration

### Intelligent Liquidation System
- Automated liquidation detection for undercollateralized positions
- Incentivized liquidation with penalty distribution
- Efficient liquidation queue processing
- Protection for both borrowers and liquidators

### Yield Farming & Staking
- Stake synthetic assets to earn CAMB governance tokens
- Multiple yield pools with configurable reward rates
- Compound reward mechanisms for maximum returns
- Flexible staking and unstaking options

### Decentralized Governance
- CAMB token holders vote on protocol parameters
- Propose new synthetic assets and oracle integrations
- Weighted voting system based on token holdings
- Time-locked proposal execution

### Security & Risk Management
- Emergency pause functionality for crisis situations
- Comprehensive error handling with detailed error codes
- Multi-layer authorization and access controls
- Oracle redundancy and validation systems

## Protocol Architecture

### Core Components

**Synthetic Assets Registry**
- Manages all available synthetic assets and their parameters
- Tracks total supply and collateral for each asset
- Configurable risk parameters per asset

**Position Management**
- User collateral positions with real-time tracking
- Automatic fee accumulation and liquidation status
- Flexible collateral addition and withdrawal

**Oracle Integration**
- Multi-oracle support for price feeds
- Validation and freshness checks for price data
- Fallback mechanisms for oracle failures

**Governance System**
- Proposal creation and voting mechanisms
- Parameter updates through democratic processes
- Treasury management and protocol upgrades

## Smart Contract Functions

### Core Operations

#### Minting Synthetic Assets
```clarity
(mint-synthetic asset-id collateral-amount synthetic-amount)
```
Create a new synthetic asset position by depositing STX collateral.

#### Managing Positions
```clarity
(add-collateral asset-id amount)
(burn-synthetic asset-id synthetic-amount)
```
Add collateral to improve position health or burn synthetics to withdraw collateral.

#### Liquidation
```clarity
(liquidate-position user asset-id)
```
Liquidate undercollateralized positions to maintain protocol stability.

### Governance Functions

#### Asset Management
```clarity
(add-synthetic-asset name symbol oracle min-ratio liquidation-ratio fee)
(toggle-asset-status asset-id)
```
Add new synthetic assets or modify existing ones through governance.

#### Yield Farming
```clarity
(create-yield-pool asset-id reward-rate)
(stake-in-pool pool-id amount)
```
Create yield farming opportunities and stake synthetic assets for rewards.

### Query Functions

#### Position Information
```clarity
(get-user-position user asset-id)
(get-collateral-ratio user asset-id)
(is-liquidatable user asset-id)
```
Query user positions, collateral ratios, and liquidation status.

#### Protocol Metrics
```clarity
(get-protocol-health)
(get-synthetic-asset asset-id)
(get-yield-pool pool-id)
```
Access protocol-wide statistics and asset information.

## Use Cases

### Cross-Border Payments
Convert STX to synthetic USD for global payments without volatility exposure. Recipients can redeem sUSD for local currency or keep synthetic exposure.

### Portfolio Diversification
Maintain STX holdings while gaining exposure to other assets. Create a diversified portfolio without selling underlying STX position.

### Yield Generation
Stake synthetic assets in yield farming pools to earn CAMB governance tokens. Compound rewards through multiple farming strategies.

### Hedging Strategies
Hedge against crypto market volatility by maintaining long STX positions while shorting synthetic versions of other cryptocurrencies.

### Arbitrage Opportunities
Exploit price differences between synthetic and real assets across different platforms and markets.

### Institutional Treasury Management
Corporations can diversify treasury holdings while maintaining blockchain exposure and compliance requirements.

## Tokenomics

### CAMB Governance Token
- Vote on protocol parameters and upgrades
- Receive protocol fee distributions
- Required for proposal creation (minimum threshold)
- Earned through yield farming and protocol participation

### Revenue Streams
- **Stability Fees**: Annual fees on open synthetic positions
- **Liquidation Penalties**: Distributed between liquidators and protocol treasury
- **Governance Participation**: Transaction fees from protocol usage

### Risk Parameters
- **Minimum Collateral Ratio**: 150% for stable assets, higher for volatile assets
- **Liquidation Threshold**: 120% to trigger position liquidation
- **Liquidation Penalty**: 10% penalty split between liquidators and protocol

## Security Features

### Multi-Layer Protection
- Contract owner controls for critical functions
- Emergency pause mechanism for crisis situations
- Comprehensive input validation and error handling
- Oracle validation with freshness checks

### Liquidation Safety
- Automated liquidation detection prevents protocol insolvency
- Incentivized liquidation ensures timely position closure
- Liquidation queue prevents system overload

### Governance Security
- Minimum token requirements for proposal creation
- Time-locked voting periods prevent rushed decisions
- Weighted voting based on token holdings

## Protocol Economics

### Collateral Management
STX tokens serve as the primary collateral for all synthetic assets. Users must maintain minimum collateralization ratios to prevent liquidation.

### Fee Structure
- **Stability Fee**: 2-3% annually on outstanding synthetic debt
- **Liquidation Fee**: 10% penalty on liquidated positions
- **Protocol Fee**: Small percentage of all transactions

### Oracle Integration
Real-time price feeds ensure accurate synthetic asset pricing. Multiple oracle sources provide redundancy and prevent manipulation.

## Development Status

The Cambric protocol is production-ready with comprehensive testing coverage. The smart contract includes all core functionality for synthetic asset creation, management, and governance.

### Deployed Assets
- **sUSD**: Synthetic US Dollar
- **sBTC**: Synthetic Bitcoin  
- **sSTX**: Synthetic Stacks

### Governance Parameters
- **Minimum Collateral Ratios**: 150-200% depending on asset volatility
- **Liquidation Thresholds**: 120-150% for different asset classes
- **Stability Fees**: 2-3% annual rates

## Integration Guide

### For DeFi Protocols
Cambric synthetic assets can be integrated into existing DeFi protocols as collateral, trading pairs, or yield farming rewards.

### For Institutional Users
The protocol provides enterprise-grade features for treasury management, risk hedging, and compliance-friendly asset exposure.

### For Developers
Comprehensive smart contract functions enable building sophisticated financial products on top of the Cambric protocol.

## Community & Governance

### Participating in Governance
Hold CAMB tokens to participate in protocol governance. Create proposals for new features, assets, or parameter changes.

### Community Channels
Join the community to stay updated on protocol developments, governance proposals, and ecosystem growth.

### Contributing
The protocol welcomes contributions from developers, researchers, and community members to expand functionality and improve security.

## Risk Disclosure

### Smart Contract Risks
Smart contracts may contain bugs or vulnerabilities despite extensive testing. Users should understand the risks before interacting with the protocol.

### Market Risks
Synthetic asset prices may deviate from underlying asset prices due to market conditions, oracle failures, or liquidity constraints.

### Liquidation Risks
Positions may be liquidated if collateral ratios fall below minimum thresholds. Users should monitor positions and add collateral when necessary.

### Governance Risks
Protocol parameters may change through governance votes. Users should stay informed about governance proposals and their potential impacts.
