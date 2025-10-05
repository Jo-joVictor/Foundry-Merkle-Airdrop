# MerkleAirdrop - Secure Token Distribution System

A production-ready Solidity smart contract system for distributing ERC20 tokens using Merkle trees and EIP-712 signatures for dual-layer verification. Built with Foundry.

## Overview

This project demonstrates advanced cryptographic verification patterns for secure token airdrops. It combines:
- **Merkle Proofs**: Gas-efficient eligibility verification
- **EIP-712 Signatures**: Protection against front-running and unauthorized claims
- **Time-based Distribution**: Configurable start and expiration times
- **Owner Recovery**: Reclaim unclaimed tokens after expiration

## Features

- Dual verification system (Merkle + Signature)
- Time-controlled claiming period
- Reentrancy protection
- Safe ERC20 transfers
- Owner-controlled token recovery
- Gas-optimized operations
- Comprehensive test coverage

## Project Structure

```
.
├── src/
│   ├── MerkleAirdrop.sol      # Main airdrop contract
│   └── Michael.sol            # ERC20 token contract
├── script/
    ├── target/          # .json type file for addresses and proofs
        └── input.json # Addresses and Amounts
        └── output.json  # Merkle Proofs
│   ├── Deploy.s.sol           # Deployment script
│   ├── ClaimAirdrop.s.sol     # Claim execution script
│   ├── GenerateMerkleProofs.s.sol  # Proof generation utility
│   └── Interact.s.sol         # Contract interaction utilities
├── test/
│   └── MerkleAirdropTest.t.sol  # Unit tests
└── .env.example               # Environment variables template
```

## Prerequisites

- [Foundry](https://book.getfoundry.sh/getting-started/installation)
- [Git](https://git-scm.com/downloads)
- Sepolia testnet ETH for deployment
- Node.js (optional, for additional tooling)

## Installation

1. Clone the repository:
```bash
git clone <your-repo-url>
cd MIK-AIRDROP
```

2. Install dependencies:
```bash
forge install
```

Required dependencies:
```bash
forge install OpenZeppelin/openzeppelin-contracts --no-commit
forge install dmfxyz/murky --no-commit
```

3. Create environment file:
```bash
cp .env.example .env
```

4. Configure `.env`:
```bash
SEPOLIA_RPC_URL=https://eth-sepolia.g.alchemy.com/v2/YOUR_API_KEY
PRIVATE_KEY=0x... # Deployer private key
ETHERSCAN_API_KEY=YOUR_ETHERSCAN_API_KEY
```

## Deployment

### Step 1: Deploy Contracts

```bash
source .env

forge script script/Deploy.s.sol:Deploy \
  --rpc-url $SEPOLIA_RPC_URL \
  --private-key $PRIVATE_KEY \
  --broadcast \
  --verify
```

This deploys:
- Michael (MCH) token contract
- MerkleAirdrop contract
- Transfers initial supply to airdrop contract

### Step 2: Save Deployment Addresses

After deployment, note the contract addresses from the output and update your `.env`:
```bash
AIRDROP_ADDRESS=0x...
TOKEN_ADDRESS=0x...
```

## Current Deployment (Sepolia Testnet)

- **Token (MCH)**: `0x97bbe7Fa94E55f79E0Bc12B8Ff8A3E04807620b9`
- **MerkleAirdrop**: `0xBb62b57C42dd2665141FF1Ea442D6f2A3256D345`
- **Merkle Root**: `0x6ca27f42c07c4174051ccff754332d7da0513d513bedbe8ce35b3fa05fc66522`
- **Total Supply**: 100 MCH (25 MCH per recipient)
- **Duration**: 30 days

### Eligible Recipients

1. `0xEeaD1C9a07cbDcB51d6C658672A9BCc3c742a47D` - 25 MCH
2. `0x2C8a6AD355c6635A29eeb59AD2a4DFf58333DeED` - 25 MCH
3. `0x660c67397FD36EfB9116f90F555558B4da685790` - 25 MCH
4. `0x92188D4D8814886Ff08E1199d125E1995F432f1e` - 25 MCH

## Claiming Tokens

### Step 1: Generate Merkle Proofs

```bash
forge script script/GenerateMerkleProofs.s.sol:GenerateMerkleProofs
```

This outputs the Merkle proof for each recipient. Copy the proof values for your recipient.

### Step 2: Update ClaimAirdrop.s.sol

In `script/ClaimAirdrop.s.sol`, update the `run()` function:

```solidity
function run() external {
    address recipient = 0xYourRecipientAddress;
    
    bytes32[] memory proof = new bytes32[](2);
    proof[0] = 0x...; // First proof element
    proof[1] = 0x...; // Second proof element

    claim(recipient, proof);
}
```

### Step 3: Add Recipient Private Key

Add to `.env`:
```bash
CLAIMER_PRIVATE_KEY=0x... # Private key of the recipient claiming tokens
```

### Step 4: Execute Claim

```bash
source .env

forge script script/ClaimAirdrop.s.sol:ClaimAirdrop \
  --rpc-url $SEPOLIA_RPC_URL \
  --broadcast
```

The script automatically:
- Generates EIP-712 signature using the recipient's private key
- Submits the claim transaction
- Transfers tokens to the recipient

## Contract Interactions

### Check Airdrop Status

```bash
forge script script/Interact.s.sol:Interact \
  --sig "checkAirdropStatus()" \
  --rpc-url $SEPOLIA_RPC_URL
```

### Check All Recipients

```bash
forge script script/Interact.s.sol:Interact \
  --sig "checkAllRecipients()" \
  --rpc-url $SEPOLIA_RPC_URL
```

### Check Specific Recipient

```bash
forge script script/Interact.s.sol:Interact \
  --sig "checkRecipientStatus(address)" \
  0xRecipientAddress \
  --rpc-url $SEPOLIA_RPC_URL
```

### Recover Unclaimed Tokens (Owner Only)

After the airdrop expires (30 days):

```bash
forge script script/Interact.s.sol:Interact \
  --sig "recoverTokens()" \
  --rpc-url $SEPOLIA_RPC_URL \
  --private-key $PRIVATE_KEY \
  --broadcast
```

## Testing

Run the test suite:

```bash
forge test
```

Run with verbose output:

```bash
forge test -vvv
```

Run specific test:

```bash
forge test --match-test testMerkleProofVerification -vvv
```

## How It Works

### Merkle Tree Structure

1. Create leaf nodes: `keccak256(bytes.concat(keccak256(abi.encode(address, amount))))`
2. Build tree from leaves
3. Store only the root on-chain (gas efficient)
4. Recipients provide proof path to verify eligibility

### EIP-712 Signature

1. User signs a typed message containing their address and claim amount
2. Signature proves ownership of the claiming address
3. Prevents front-running attacks where someone could claim using another person's Merkle proof

### Claim Process

```
1. Check time constraints (started and not expired)
2. Check not already claimed
3. Verify contract has sufficient balance
4. Verify EIP-712 signature
5. Verify Merkle proof
6. Mark as claimed
7. Transfer tokens
```

## Security Features

- **ReentrancyGuard**: Protects against reentrancy attacks
- **SafeERC20**: Prevents issues with non-standard ERC20 tokens
- **Ownable**: Access control for privileged functions
- **Time-based Controls**: Start and expiration timestamps
- **Dual Verification**: Both signature and Merkle proof required
- **CEI Pattern**: Checks-Effects-Interactions pattern followed

## Gas Optimization

- Immutable variables for constants
- Minimal storage writes
- Efficient Merkle proof verification
- Single token transfer per claim

## Contract Addresses (Sepolia)

View on Etherscan:
- Token: https://sepolia.etherscan.io/address/0x97bbe7fa94e55f79e0bc12b8ff8a3e04807620b9
- Airdrop: https://sepolia.etherscan.io/address/0xbb62b57c42dd2665141ff1ea442d6f2a3256d345

## Common Issues

### Issue: "Invalid proof"
- **Solution**: Ensure you're using the correct Merkle proof from `GenerateMerkleProofs.s.sol`
- Verify the recipient address matches exactly

### Issue: "Invalid signature"
- **Solution**: Ensure `CLAIMER_PRIVATE_KEY` matches the recipient address
- The signer must be the recipient themselves

### Issue: "Already claimed"
- **Solution**: Each address can only claim once. Check claim status first.

### Issue: "Airdrop expired"
- **Solution**: Claims must be made within the 30-day window. Use `recoverTokens()` if expired.

## License

MIT

## Author

Jojo Victor

## Additional Resources

- [Foundry Book](https://book.getfoundry.sh/)
- [OpenZeppelin Contracts](https://docs.openzeppelin.com/contracts/)
- [EIP-712](https://eips.ethereum.org/EIPS/eip-712)
- [Merkle Trees Explained](https://en.wikipedia.org/wiki/Merkle_tree)

## Acknowledgments

Built with:
- Foundry development framework
- OpenZeppelin security libraries
- Murky Merkle tree implementation