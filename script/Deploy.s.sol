// SPDX-License-Identifier: MIT
pragma solidity ^0.8.18;

import {Script, console} from "forge-std/Script.sol";
import {MerkleAirdrop} from "../src/MerkleAirdrop.sol";
import {Michael} from "../src/Michael.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";

contract Deploy is Script {
    // Your merkle root
    bytes32 public constant MERKLE_ROOT = 0x6ca27f42c07c4174051ccff754332d7da0513d513bedbe8ce35b3fa05fc66522;
    
    // Airdrop parameters
    uint256 public constant AIRDROP_DURATION = 30 days;
    uint256 public TOTAL_AIRDROP = 4 * (25 * 1e18); // 100 MCH tokens (4 recipients * 25 each)

    function run() external returns (Michael, MerkleAirdrop) {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        
        vm.startBroadcast(deployerPrivateKey);

        // Deploy Michael token
        console.log("Deploying Michael (MCH) token...");
        Michael token = new Michael();
        console.log("Michael token deployed at:", address(token));

        // Deploy MerkleAirdrop
        console.log("\nDeploying MerkleAirdrop...");
        MerkleAirdrop airdrop = new MerkleAirdrop(
            MERKLE_ROOT,
            IERC20(address(token)),
            block.timestamp, // Start immediately
            AIRDROP_DURATION
        );
        console.log("MerkleAirdrop deployed at:", address(airdrop));

        // Transfer tokens to airdrop contract
        console.log("\nTransferring tokens to airdrop...");
        token.transfer(address(airdrop), TOTAL_AIRDROP);
        console.log("Transferred:", TOTAL_AIRDROP / 1e18, "MCH tokens");

        vm.stopBroadcast();

        // Display deployment info
        console.log("\n=== DEPLOYMENT COMPLETE ===");
        console.log("Token Address:", address(token));
        console.log("Airdrop Address:", address(airdrop));
        console.log("Merkle Root:");
        console.logBytes32(MERKLE_ROOT);
        console.log("\nAirdrop Details:");
        console.log("- Start Time:", block.timestamp);
        console.log("- Expiration:", block.timestamp + AIRDROP_DURATION);
        console.log("- Duration:", AIRDROP_DURATION / 1 days, "days");
        console.log("- Total Supply:", TOTAL_AIRDROP / 1e18, "MCH");
        console.log("\nRecipients:");
        console.log("1. 0xEeaD1C9a07cbDcB51d6C658672A9BCc3c742a47D - 25 MCH");
        console.log("2. 0x2C8a6AD355c6635A29eeb59AD2a4DFf58333DeED - 25 MCH");
        console.log("3. 0x660c67397FD36EfB9116f90F555558B4da685790 - 25 MCH");
        console.log("4. 0x92188D4D8814886Ff08E1199d125E1995F432f1e - 25 MCH");

        return (token, airdrop);
    }
}