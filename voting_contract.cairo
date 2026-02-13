#[starknet::contract]
mod VotingContract {
    use starknet::{ContractAddress, get_caller_address};
    use starknet::storage::{Map, StoragePointerReadAccess, StoragePointerWriteAccess};

    // Struct to represent a candidate
    #[derive(Drop, Serde, starknet::Store)]
    pub struct Candidate {
        pub id: u32,
        pub name: felt252,
        pub vote_count: u32,
    }

    #[storage]
    struct Storage {
        owner: ContractAddress,
        election_active: bool,
        candidate_count: u32,
        candidates: Map<u32, Candidate>,
        votes: Map<u32, u32>,
        has_voted: Map<ContractAddress, bool>,
        voter_choice: Map<ContractAddress, u32>,
    }

    #[event]
    #[derive(Drop, starknet::Event)]
    enum Event {
        CandidateAdded: CandidateAdded,
        ElectionStarted: ElectionStarted,
        ElectionEnded: ElectionEnded,
        VoteCast: VoteCast,
    }

    #[derive(Drop, starknet::Event)]
    struct CandidateAdded {
        candidate_id: u32,
        name: felt252,
    }

    #[derive(Drop, starknet::Event)]
    struct ElectionStarted {
        total_candidates: u32,
    }

    #[derive(Drop, starknet::Event)]
    struct ElectionEnded {}

    #[derive(Drop, starknet::Event)]
    struct VoteCast {
        voter: ContractAddress,
        candidate_id: u32,
    }

    #[constructor]
    fn constructor(ref self: ContractState, owner: ContractAddress) {
        self.owner.write(owner);
        self.election_active.write(false);
        self.candidate_count.write(0);
    }

    #[abi(embed_v0)]
    impl VotingContractImpl of super::IVotingContract<ContractState> {
        // Add a new candidate (only when election is not active)
        fn add_candidate(ref self: ContractState, name: felt252) {
            // Check that election is not active
            assert(!self.election_active.read(), 'Election already started');

            // Increment candidate count
            let current_count = self.candidate_count.read();
            let new_id = current_count + 1;

            // Create new candidate
            let candidate = Candidate { id: new_id, name: name, vote_count: 0 };

            // Store candidate
            self.candidates.write(new_id, candidate);
            self.votes.write(new_id, 0);
            self.candidate_count.write(new_id);

            // Emit event
            self.emit(CandidateAdded { candidate_id: new_id, name: name });

            // Auto-start election when 5 candidates are added
            if new_id == 5 {
                self.election_active.write(true);
                self.emit(ElectionStarted { total_candidates: 5 });
            }
        }

        // Manually start election (owner only)
        fn start_election(ref self: ContractState) {
            // Only owner can start election
            let caller = get_caller_address();
            assert(caller == self.owner.read(), 'Only owner can start election');

            // Check that election is not already active
            assert(!self.election_active.read(), 'Election already active');

            // Check that at least one candidate exists
            assert(self.candidate_count.read() > 0, 'No candidates available');

            // Start election
            self.election_active.write(true);
            self.emit(ElectionStarted { total_candidates: self.candidate_count.read() });
        }

        // End election (owner only)
        fn end_election(ref self: ContractState) {
            // Only owner can end election
            let caller = get_caller_address();
            assert(caller == self.owner.read(), 'Only owner can end election');

            // Check that election is active
            assert(self.election_active.read(), 'Election not active');

            // End election
            self.election_active.write(false);
            self.emit(ElectionEnded {});
        }

        // Vote for a candidate
        fn vote(ref self: ContractState, candidate_id: u32) {
            // Check that election is active
            assert(self.election_active.read(), 'Election not active');

            // Get caller address
            let caller = get_caller_address();

            // Check that caller hasn't voted yet
            assert(!self.has_voted.read(caller), 'Already voted');

            // Check that candidate exists
            assert(candidate_id > 0 && candidate_id <= self.candidate_count.read(), 'Invalid candidate');

            // Record vote
            let current_votes = self.votes.read(candidate_id);
            self.votes.write(candidate_id, current_votes + 1);

            // Update candidate vote count
            let mut candidate = self.candidates.read(candidate_id);
            candidate.vote_count = current_votes + 1;
            self.candidates.write(candidate_id, candidate);

            // Mark voter as having voted
            self.has_voted.write(caller, true);
            self.voter_choice.write(caller, candidate_id);

            // Emit event
            self.emit(VoteCast { voter: caller, candidate_id: candidate_id });
        }

        // Get votes for a specific candidate
        fn get_votes(self: @ContractState, candidate_id: u32) -> u32 {
            assert(candidate_id > 0 && candidate_id <= self.candidate_count.read(), 'Invalid candidate');
            self.votes.read(candidate_id)
        }

        // Get candidate details
        fn get_candidate(self: @ContractState, candidate_id: u32) -> Candidate {
            assert(candidate_id > 0 && candidate_id <= self.candidate_count.read(), 'Invalid candidate');
            self.candidates.read(candidate_id)
        }

        // Get election status
        fn get_election_status(self: @ContractState) -> bool {
            self.election_active.read()
        }

        // Get total number of candidates
        fn get_total_candidates(self: @ContractState) -> u32 {
            self.candidate_count.read()
        }

        // Get contract owner
        fn get_owner(self: @ContractState) -> ContractAddress {
            self.owner.read()
        }

        // Check if an address has voted
        fn has_voter_voted(self: @ContractState, voter: ContractAddress) -> bool {
            self.has_voted.read(voter)
        }

        // Get who a voter voted for
        fn get_voter_choice(self: @ContractState, voter: ContractAddress) -> u32 {
            assert(self.has_voted.read(voter), 'Voter has not voted');
            self.voter_choice.read(voter)
        }
    }
}

// Interface definition
#[starknet::interface]
trait IVotingContract<TContractState> {
    fn add_candidate(ref self: TContractState, name: felt252);
    fn start_election(ref self: TContractState);
    fn end_election(ref self: TContractState);
    fn vote(ref self: TContractState, candidate_id: u32);
    fn get_votes(self: @TContractState, candidate_id: u32) -> u32;
    fn get_candidate(self: @TContractState, candidate_id: u32) -> VotingContract::Candidate;
    fn get_election_status(self: @TContractState) -> bool;
    fn get_total_candidates(self: @TContractState) -> u32;
    fn get_owner(self: @TContractState) -> starknet::ContractAddress;
    fn has_voter_voted(self: @TContractState, voter: starknet::ContractAddress) -> bool;
    fn get_voter_choice(self: @TContractState, voter: starknet::ContractAddress) -> u32;
}
