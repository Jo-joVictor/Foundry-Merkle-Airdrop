// SPDX-License-Identifier: MIT
pragma solidity ^0.8.18;

import {Script, console} from "forge-std/Script.sol";
import {MerkleAirdrop} from "../src/MerkleAirdrop.sol";
import {Michael} from "../src/Michael.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";

contract Interact is Script {
    // Replace with your deployed addresses
    address public AIRDROP_ADDRESS;
    address public TOKEN_ADDRESS;

    function setUp() public {
        // Load addresses from environment or set manually
        AIRDROP_ADDRESS = vm.envOr("AIRDROP_ADDRESS", address(0));
        TOKEN_ADDRESS = vm.envOr("TOKEN_ADDRESS", address(0));
    }

    function run() external pure {
        // Show menu
        console.log("\n=== MerkleAirdrop Interaction Menu ===");
        console.log("Available functions:");
        console.log("1. checkAirdropStatus()");
        console.log("2. checkRecipientStatus()");
        console.log("3. claimAirdrop()");
        console.log("4. recoverTokens()");
    }

    // Check airdrop contract status
    function checkAirdropStatus() public view {
        require(AIRDROP_ADDRESS != address(0), "Set AIRDROP_ADDRESS first");
        
        MerkleAirdrop airdrop = MerkleAirdrop(AIRDROP_ADDRESS);
        Michael token = Michael(TOKEN_ADDRESS);

        console.log("\n=== Airdrop Status ===");
        console.log("Airdrop Address:", AIRDROP_ADDRESS);
        console.log("Token Address:", TOKEN_ADDRESS);
        console.log("Token Balance:", token.balanceOf(AIRDROP_ADDRESS) / 1e18, "MIK");
        console.log("Total Claimed:", airdrop.getTotalClaimed() / 1e18, "MIK");
        console.log("Is Active:", airdrop.isActive());
        console.log("Start Time:", airdrop.getStartTime());
        console.log("Expiration Time:", airdrop.getExpirationTime());
        console.log("Merkle Root:");
        console.logBytes32(airdrop.getMerkleRoot());
    }

    // Check if a specific recipient has claimed
    function checkRecipientStatus(address recipient) public view {
        require(AIRDROP_ADDRESS != address(0), "Set AIRDROP_ADDRESS first");
        
        MerkleAirdrop airdrop = MerkleAirdrop(AIRDROP_ADDRESS);
        Michael token = Michael(TOKEN_ADDRESS);

        console.log("\n=== Recipient Status ===");
        console.log("Address:", recipient);
        console.log("Has Claimed:", airdrop.hasClaimed(recipient));
        console.log("Token Balance:", token.balanceOf(recipient) / 1e18, "MIK");
    }

    // Claim airdrop (requires signature parameters)
    function claimAirdrop(
        address account,
        uint256 amount,
        bytes32[] calldata proof,
        uint8 v,
        bytes32 r,
        bytes32 s
    ) public {
        require(AIRDROP_ADDRESS != address(0), "Set AIRDROP_ADDRESS first");
        
        uint256 claimerPrivateKey = vm.envUint("CLAIMER_PRIVATE_KEY");
        
        MerkleAirdrop airdrop = MerkleAirdrop(AIRDROP_ADDRESS);
        Michael token = Michael(TOKEN_ADDRESS);

        console.log("\n=== Claiming Airdrop ===");
        console.log("Account:", account);
        console.log("Amount:", amount / 1e18, "MIK");
        
        uint256 balanceBefore = token.balanceOf(account);
        console.log("Balance Before:", balanceBefore / 1e18, "MIK");

        vm.startBroadcast(claimerPrivateKey);
        airdrop.claim(account, amount, proof, v, r, s);
        vm.stopBroadcast();

        uint256 balanceAfter = token.balanceOf(account);
        console.log("Balance After:", balanceAfter / 1e18, "MIK");
        console.log("SUCCESS: Claimed", (balanceAfter - balanceBefore) / 1e18, "MIK");
    }

    // Recover unclaimed tokens after expiration (owner only)
    function recoverTokens() public {
        require(AIRDROP_ADDRESS != address(0), "Set AIRDROP_ADDRESS first");
        
        uint256 ownerPrivateKey = vm.envUint("PRIVATE_KEY");
        
        MerkleAirdrop airdrop = MerkleAirdrop(AIRDROP_ADDRESS);
        Michael token = Michael(TOKEN_ADDRESS);

        console.log("\n=== Recovering Tokens ===");
        
        uint256 contractBalance = token.balanceOf(AIRDROP_ADDRESS);
        console.log("Contract Balance:", contractBalance / 1e18, "MIK");

        vm.startBroadcast(ownerPrivateKey);
        airdrop.recoverTokens(TOKEN_ADDRESS);
        vm.stopBroadcast();

        console.log("SUCCESS: Tokens recovered");
    }

    // Helper: Get message hash for signing
    function getMessageHash(address account, uint256 amount) public view returns (bytes32) {
        require(AIRDROP_ADDRESS != address(0), "Set AIRDROP_ADDRESS first");
        
        MerkleAirdrop airdrop = MerkleAirdrop(AIRDROP_ADDRESS);
        bytes32 hash = airdrop.getMessageHash(account, amount);
        
        console.log("\n=== Message Hash ===");
        console.log("Account:", account);
        console.log("Amount:", amount / 1e18, "MIK");
        console.log("Hash:");
        console.logBytes32(hash);
        
        return hash;
    }

    // Helper: Check all 4 recipients
    function checkAllRecipients() public view {
        require(AIRDROP_ADDRESS != address(0), "Set AIRDROP_ADDRESS first");
        
        MerkleAirdrop airdrop = MerkleAirdrop(AIRDROP_ADDRESS);
        Michael token = Michael(TOKEN_ADDRESS);

        address[4] memory recipients = [
            0xEeaD1C9a07cbDcB51d6C658672A9BCc3c742a47D,
            0x2C8a6AD355c6635A29eeb59AD2a4DFf58333DeED,
            0x660c67397FD36EfB9116f90F555558B4da685790,
            0x92188D4D8814886Ff08E1199d125E1995F432f1e
        ];

        console.log("\n=== All Recipients Status ===");
        for (uint256 i = 0; i < recipients.length; i++) {
            console.log("\nRecipient", i + 1, ":", recipients[i]);
            console.log("  Has Claimed:", airdrop.hasClaimed(recipients[i]));
            console.log("  Balance:", token.balanceOf(recipients[i]) / 1e18, "MIK");
        }
    }

    // Mint additional tokens (owner only)
    function mintTokens(address to, uint256 amount) public {
        require(TOKEN_ADDRESS != address(0), "Set TOKEN_ADDRESS first");
        
        uint256 ownerPrivateKey = vm.envUint("PRIVATE_KEY");
        
        Michael token = Michael(TOKEN_ADDRESS);

        console.log("\n=== Minting Tokens ===");
        console.log("To:", to);
        console.log("Amount:", amount / 1e18, "MIK");

        vm.startBroadcast(ownerPrivateKey);
        token.mint(to, amount);
        vm.stopBroadcast();

        console.log("SUCCESS: Minted", amount / 1e18, "MIK tokens");
    }
}