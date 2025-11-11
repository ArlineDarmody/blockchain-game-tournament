## Overview

This PR introduces the tournament-organizer smart contract for a decentralized esports tournament platform. The implementation provides complete tournament lifecycle management, player registration, match tracking, leaderboard systems, and automated prize pool handling without centralized control.

## Key Features

### Tournament Creation
- Create tournaments with customizable parameters
- Configure game type, max players, and entry fees
- Set initial prize pools
- Tournament status tracking (open, started, completed, cancelled)
- Organizer authorization controls

### Player Registration
- Register for open tournaments
- Automatic entry fee collection
- Registration validation (no duplicates, capacity checks)
- Prize pool accumulation from entry fees
- Player count tracking

### Match Management
- Create matches between registered players
- Track match rounds and progression
- Optional winner field for completed matches
- Match completion status tracking
- Organizer-only match creation

### Leaderboard System
- Real-time win/loss tracking per player
- Automatic stats updates after match completion
- Tournament-specific leaderboards
- Rank tracking capability
- Player performance history

### Tournament Lifecycle
- Open → Started → Completed status flow
- Minimum player requirements for starting
- Organizer-controlled tournament start
- Tournament completion finalization
- Status-based operation guards

## Contract Functions

### Public Functions
- `create-tournament` - Create new tournament with parameters
- `register` - Register player for tournament
- `start-tournament` - Begin tournament (organizer only)
- `create-match` - Create match between players
- `report-result` - Record match winner and update stats
- `complete-tournament` - Finalize tournament

### Read-Only Functions
- `get-tournament` - Retrieve tournament details
- `get-registration` - View player registration info
- `get-match` - Access match details
- `get-player-stats` - Check leaderboard stats
- `is-player-registered` - Verify registration status

## Technical Implementation

- **245 lines** of production-ready Clarity code
- Composite map keys for multi-dimensional data
- Tournament status state machine
- Automatic prize pool calculation
- Win/loss tracking with leaderboard updates
- Round-based match organization

## Security Features

- Organizer-only tournament management
- Registration validation (duplicates, capacity)
- Tournament status guards for operations
- Player verification for match creation
- Participant validation for results
- Completion checks for match updates

## Data Models

### Tournaments
Complete tournament configuration with organizer, game, fees, prize pools, and status

### Registrations
Maps (tournament-id, player) to registration timestamp and paid fee

### Matches
Match records with players, winner, round, and completion status

### Leaderboard
Per-tournament player statistics with wins, losses, and ranks

## Use Cases

- Esports tournament organization
- Prize pool management
- Competitive gaming ladders
- Match result verification
- Player ranking systems
- Community tournaments

## Testing

Contract passes `clarinet check` with standard warnings for unchecked user input (expected for strings and IDs).
