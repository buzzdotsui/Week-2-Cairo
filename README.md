# Cairo Voting Contract

A decentralized voting system built on Starknet using Cairo 1.x. This smart contract enables secure, transparent elections with automatic election start and double-vote prevention.

## Features

- ✅ **Add Candidates**: Register candidates before the election starts
- ✅ **Auto-Start Election**: Election automatically begins when 5 candidates are registered
- ✅ **Manual Election Control**: Owner can manually start/end elections
- ✅ **Secure Voting**: One vote per address with double-vote prevention
- ✅ **Real-time Vote Counting**: Query votes at any time
- ✅ **Transparent Events**: All actions emit events for transparency

## Contract Architecture

### Storage Structure

```cairo
- owner: ContractAddress         // Contract owner (deployer)
- election_active: bool          // Whether election is currently active
- candidate_count: u32           // Total number of candidates
- candidates: Map<u32, Candidate> // Candidate details
- votes: Map<u32, u32>           // Vote count per candidate
- has_voted: Map<ContractAddress, bool>  // Track voters
- voter_choice: Map<ContractAddress, u32> // Track vote choices
```

### Core Functions

#### 1. **add_candidate(name: felt252)**
- Adds a new candidate to the election
- ⚠️ Only callable when election is NOT active
- 🎯 Automatically starts election when 5th candidate is added
- Emits `CandidateAdded` event

#### 2. **start_election()**
- Manually starts the election
- 🔒 Only owner can call this function
- ✅ Requires at least 1 candidate
- Emits `ElectionStarted` event

#### 3. **end_election()**
- Ends the current election
- 🔒 Only owner can call this function
- ⛔ No more votes accepted after this
- Emits `ElectionEnded` event

#### 4. **vote(candidate_id: u32)**
- Cast a vote for a candidate
- ✅ Only callable when election is active
- 🚫 Prevents double voting
- ✔️ Validates candidate exists
- Emits `VoteCast` event

#### 5. **get_votes(candidate_id: u32) -> u32**
- Returns vote count for a specific candidate
- 👁️ View function (read-only)

#### 6. **get_candidate(candidate_id: u32) -> Candidate**
- Returns complete candidate details
- 👁️ View function (read-only)

#### 7. **get_election_status() -> bool**
- Returns whether election is currently active
- 👁️ View function (read-only)

#### 8. **get_total_candidates() -> u32**
- Returns total number of registered candidates
- 👁️ View function (read-only)

#### 9. **get_owner() -> ContractAddress**
- Returns contract owner address
- 👁️ View function (read-only)

#### 10. **has_voter_voted(voter: ContractAddress) -> bool**
- Check if an address has already voted
- 👁️ View function (read-only)

#### 11. **get_voter_choice(voter: ContractAddress) -> u32**
- Returns which candidate a voter voted for
- ⚠️ Reverts if voter hasn't voted
- 👁️ View function (read-only)

## Installation & Setup

### Prerequisites

1. **Install Scarb** (Cairo package manager):
   ```bash
   curl --proto '=https' --tlsv1.2 -sSf https://docs.swmansion.com/scarb/install.sh | sh
   ```

2. **Install Starkli** (Starknet CLI):
   ```bash
   curl https://get.starkli.sh | sh
   starkliup
   ```

### Build the Contract

```bash
scarb build
```

This generates:
- `target/dev/voting_contract_VotingContract.contract_class.json` - Contract class
- `target/dev/voting_contract_VotingContract.compiled_contract_class.json` - Compiled contract

## Deployment

### 1. Declare the Contract

```bash
starkli declare target/dev/voting_contract_VotingContract.contract_class.json \
  --rpc <RPC_URL> \
  --account <ACCOUNT_FILE> \
  --keystore <KEYSTORE_FILE>
```

### 2. Deploy the Contract

```bash
starkli deploy <CLASS_HASH> <OWNER_ADDRESS> \
  --rpc <RPC_URL> \
  --account <ACCOUNT_FILE> \
  --keystore <KEYSTORE_FILE>
```

**Constructor Parameters:**
- `owner`: The address that will control the election (typically deployer)

### Example Deployment (Testnet)

```bash
# Declare
starkli declare target/dev/voting_contract_VotingContract.contract_class.json \
  --rpc https://starknet-sepolia.public.blastapi.io \
  --account ~/.starkli-wallets/deployer/account.json \
  --keystore ~/.starkli-wallets/deployer/keystore.json

# Deploy (replace with your class hash and owner address)
starkli deploy 0x... 0x1234... \
  --rpc https://starknet-sepolia.public.blastapi.io \
  --account ~/.starkli-wallets/deployer/account.json \
  --keystore ~/.starkli-wallets/deployer/keystore.json
```

## Usage Examples

### Add Candidates

```bash
# Add first candidate
starkli invoke <CONTRACT_ADDRESS> add_candidate <CANDIDATE_NAME> \
  --rpc <RPC_URL> \
  --account <ACCOUNT_FILE> \
  --keystore <KEYSTORE_FILE>

# Example: Add candidate named "Alice"
starkli invoke 0xabc... add_candidate 0x416c696365 \
  --rpc https://starknet-sepolia.public.blastapi.io \
  --account ~/.starkli-wallets/deployer/account.json \
  --keystore ~/.starkli-wallets/deployer/keystore.json
```

**Note:** Convert names to felt252 format (hexadecimal). Use online converters or:
```bash
python3 -c "print(hex(int.from_bytes('Alice'.encode(), 'big')))"
```

### Vote for a Candidate

```bash
# Vote for candidate ID 1
starkli invoke <CONTRACT_ADDRESS> vote 1 \
  --rpc <RPC_URL> \
  --account <ACCOUNT_FILE> \
  --keystore <KEYSTORE_FILE>
```

### Check Election Status

```bash
starkli call <CONTRACT_ADDRESS> get_election_status \
  --rpc <RPC_URL>
```

### Get Vote Count

```bash
# Get votes for candidate ID 1
starkli call <CONTRACT_ADDRESS> get_votes 1 \
  --rpc <RPC_URL>
```

### Get Total Candidates

```bash
starkli call <CONTRACT_ADDRESS> get_total_candidates \
  --rpc <RPC_URL>
```

### End Election (Owner Only)

```bash
starkli invoke <CONTRACT_ADDRESS> end_election \
  --rpc <RPC_URL> \
  --account <ACCOUNT_FILE> \
  --keystore <KEYSTORE_FILE>
```

## Interaction with Starknet.js

```javascript
import { Contract, Provider } from "starknet";

const provider = new Provider({ sequencer: { network: "sepolia" } });
const contractAddress = "0x...";
const abi = [...]; // Load from compiled contract

const contract = new Contract(abi, contractAddress, provider);

// Add candidate
await contract.add_candidate("0x416c696365"); // "Alice" in felt252

// Vote
await contract.vote(1);

// Get votes
const votes = await contract.get_votes(1);
console.log(`Candidate 1 has ${votes} votes`);

// Check election status
const isActive = await contract.get_election_status();
console.log(`Election active: ${isActive}`);
```

## Testing

### Manual Testing Flow

1. **Deploy contract** with your address as owner
2. **Add 4 candidates** (election should NOT start yet)
3. **Check election status** → Should return `false`
4. **Add 5th candidate** → Election auto-starts!
5. **Check election status** → Should return `true`
6. **Attempt to add 6th candidate** → Should fail (election active)
7. **Vote from different addresses** for various candidates
8. **Attempt to vote twice** from same address → Should fail
9. **Check vote counts** for candidates
10. **End election** as owner → No more votes accepted

### Testing with Starknet Foundry (Optional)

If you want to add unit tests:

```bash
# Install Starknet Foundry
curl -L https://raw.githubusercontent.com/foundry-rs/starknet-foundry/master/scripts/install.sh | sh

# Run tests
snforge test
```

## Security Features

- ✅ **Double Vote Prevention**: Each address can only vote once
- ✅ **Election State Management**: Candidates can only be added before election starts
- ✅ **Access Control**: Only owner can start/end elections manually
- ✅ **Input Validation**: All inputs are validated before processing
- ✅ **Transparent Events**: All actions emit events for auditability

## Key Design Decisions

1. **Auto-start at 5 Candidates**: When the 5th candidate is added, the election automatically starts. This satisfies the requirement elegantly without requiring additional transactions.

2. **One Vote Per Address**: Using the voter's Starknet address as their identity ensures each person can only vote once.

3. **Owner Controls**: The contract deployer has special privileges to manually control election timing, providing flexibility when needed.

4. **Permanent Vote Record**: Once cast, votes are permanently recorded on-chain and cannot be changed.

## Contract Limitations & Future Enhancements

**Current Limitations:**
- No vote delegation
- No weighted voting
- Single election instance (cannot reset for new election)
- Candidate names are felt252 (limited to 31 characters)

**Potential Enhancements:**
- Add ability to reset contract for new elections
- Implement vote delegation
- Add candidate descriptions/platforms
- Support longer candidate names using arrays
- Add voting periods with timestamps
- Implement quadratic voting or ranked-choice voting

## Project Structure

```
cairo/
├── Scarb.toml              # Project configuration
├── .gitignore              # Git ignore file
├── README.md               # This file
└── src/
    ├── lib.cairo           # Main contract module
    └── voting_contract.cairo  # Voting contract implementation
```

## Requirements Met

✅ Start election (manual + automatic at 5 candidates)
✅ End election
✅ Calculate votes (real-time vote counting)
✅ Add candidate
✅ Vote for candidate
✅ Cannot add candidates once election starts
✅ Auto-start election at 5 candidates

## Resources

- [Cairo Book](https://book.cairo-lang.org/)
- [Starknet Documentation](https://docs.starknet.io/)
- [Scarb Documentation](https://docs.swmansion.com/scarb/)
- [Starkli Documentation](https://book.starkli.rs/)

## License

MIT License - Feel free to use this contract for educational purposes.

## Author

Built with Cairo 1.x for Starknet
