# Focus-Session-Tab-Wormhole-Recorder

A decentralized smart contract system that captures and analyzes productivity patterns during digital research sessions, specifically tracking the phenomenon of "tab proliferation" and context-switching behavior.

## Overview

This project implements a blockchain-based tracking system that monitors how a simple focused search query can transform into an extensive multi-tab browsing expedition. The system measures cognitive load, distraction susceptibility, and productivity degradation as users navigate the digital information landscape.

## Core Concept

Focus-Session-Tab-Wormhole-Recorder captures how "just one search" turns into a 38-tab field expedition, providing quantifiable metrics on:
- Context-switching latency and its amplification effects
- Clickbait gravitational pull on productivity
- Task persistence across tab proliferation
- Digital attention span decay patterns

## Smart Contracts

### 1. Context-Switch-Latency-Amplifier

Measures the half-life of your original task after tab 5. This contract tracks:
- Initial task definition and timestamp
- Tab opening sequence and intervals
- Context retention score degradation
- Latency amplification factors
- Recovery time estimation

**Key Features:**
- Session initialization with original task context
- Real-time tab event tracking
- Exponential decay modeling of task memory
- Statistical analysis of context-switching patterns
- Session summary and productivity scoring

### 2. Link-Lure-Susceptibility-Analyzer

Scores clickbait gravitational pull on your productivity. This contract analyzes:
- Link click behavior patterns
- Deviation from original search intent
- Engagement duration per tab
- Relevance scoring against initial task
- Susceptibility index calculation

**Key Features:**
- Link interaction logging
- Relevance vs. distraction classification
- Personalized susceptibility profiling
- Pattern recognition for common traps
- Productivity impact quantification

## Technical Architecture

### Data Structures

**Session Tracking:**
- Session ID (unique identifier)
- Initial task description
- Start timestamp
- Tab sequence array
- Context retention metrics
- Final productivity score

**Tab Records:**
- Tab ID
- Opening timestamp
- URL/domain classification
- Engagement duration
- Relevance score
- Parent tab reference

**User Profiles:**
- User principal
- Historical session data
- Average susceptibility score
- Pattern vectors
- Improvement metrics

### Key Functions

#### Session Management
- `initialize-session`: Start a new tracking session
- `end-session`: Finalize and score the session
- `get-session-details`: Retrieve session information
- `get-user-history`: Access historical performance

#### Event Tracking
- `record-tab-open`: Log new tab creation
- `record-tab-close`: Log tab closure
- `record-tab-switch`: Log context switching
- `update-engagement`: Track time spent per tab

#### Analytics
- `calculate-latency-score`: Compute context-switching impact
- `calculate-susceptibility-score`: Assess distraction vulnerability
- `generate-session-report`: Create comprehensive analysis
- `get-productivity-insights`: Extract actionable recommendations

## Use Cases

### Personal Productivity Tracking
Monitor your own browsing patterns to understand productivity killers and develop better focus habits.

### Team Performance Analysis
Organizations can analyze aggregate patterns (anonymized) to understand common distraction sources and optimize work environments.

### Research Behavior Studies
Academic researchers can leverage the data for cognitive load studies and attention span research.

### Browser Extension Integration
Connect browser extensions to automatically feed data into the smart contracts for seamless tracking.

### Gamification and Improvement
Create challenges and achievements for maintaining focus, reducing tab count, or improving relevance scores.

## Data Privacy

All tracking occurs on-chain with user consent. Users maintain full control over their data:
- Opt-in tracking model
- User-controlled data access permissions
- Anonymization options for aggregate studies
- Right to delete historical data

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Stacks wallet for contract deployment
- Node.js for running tests

### Installation

```bash
# Clone the repository
git clone https://github.com/mullerabba59-svg/Focus-Session-Tab-Wormhole-Recorder.git

# Navigate to project directory
cd Focus-Session-Tab-Wormhole-Recorder

# Install dependencies
npm install

# Check contracts
clarinet check

# Run tests
npm test
```

### Deployment

```bash
# Test in local environment
clarinet console

# Deploy to testnet
clarinet deploy --testnet

# Deploy to mainnet
clarinet deploy --mainnet
```

## Testing

Comprehensive test suites ensure contract reliability:

```bash
# Run all tests
clarinet test

# Run specific contract tests
clarinet test --filter context-switch
clarinet test --filter link-lure
```

## Contributing

Contributions are welcome! Please follow these guidelines:
1. Fork the repository
2. Create a feature branch
3. Write comprehensive tests
4. Submit a pull request with detailed description

## Future Enhancements

- **Machine Learning Integration**: Predictive models for distraction likelihood
- **Real-time Alerts**: Notify users when entering high-risk distraction zones
- **Social Features**: Compare patterns with peers (anonymized)
- **Cross-Platform Support**: Mobile app integration
- **Advanced Visualizations**: Interactive dashboards and heat maps

## License

MIT License - See LICENSE file for details

## Acknowledgments

Built with Clarity smart contracts on the Stacks blockchain, leveraging Bitcoin's security for decentralized productivity tracking.

## Contact

For questions or suggestions, please open an issue on GitHub or reach out through the Stacks community channels.

---

**Remember:** The first step to solving a problem is measuring it. Start tracking your tab wormholes today!
