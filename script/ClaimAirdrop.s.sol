// SPDX-License-Identifier: MIT
pragma solidity ^0.8.18;

import {Script, console} from "forge-std/Script.sol";
import {MerkleAirdrop} from "../src/MerkleAirdrop.sol";
import {Michael} from "../src/Michael.sol";

contract ClaimAirdrop is Script {
    address constant AIRDROP = 0xBb62b57C42dd2665141FF1Ea442D6f2A3256D345;
    address constant TOKEN = 0x97bbe7Fa94E55f79E0Bc12B8Ff8A3E04807620b9;
    uint256 constant AMOUNT = 25 ether;

    function run() external {
        // STEP 1: Set recipient address
        address recipient = 0x660c67397FD36EfB9116f90F555558B4da685790;
        
        // STEP 2: Paste merkle proof from output.json
        bytes32[] memory proof = new bytes32[](2);
        proof[0] = 0x66a74de5abc4efc3edba805b9891df8838f32f2c836ece9047e48c39b8011aeb; // REPLACE
        proof[1] = 0x28aed3e99e03630a3273c101c30773449b5e6347bf0fb733d90ba7bd95ba0455; // REPLACE

        claim(recipient, proof);
    }

    function claim(address recipient, bytes32[] memory proof) public {
        uint256 claimerKey = vm.envUint("CLAIMER_PRIVATE_KEY");
        
        MerkleAirdrop airdrop = MerkleAirdrop(AIRDROP);
        Michael token = Michael(TOKEN);

        console.log("\n=== CLAIMING ===");
        console.log("Recipient:", recipient);
        console.log("Amount:", AMOUNT / 1e18, "MCH");

        // Check status
        require(!airdrop.hasClaimed(recipient), "Already claimed!");
        require(airdrop.isActive(), "Airdrop not active!");

        uint256 balanceBefore = token.balanceOf(recipient);
        console.log("Balance Before:", balanceBefore / 1e18, "MCH");

        // Sign message
        bytes32 messageHash = airdrop.getMessageHash(recipient, AMOUNT);
        (uint8 v, bytes32 r, bytes32 s) = vm.sign(claimerKey, messageHash);

        // Claim
        vm.startBroadcast(claimerKey);
        airdrop.claim(recipient, AMOUNT, proof, v, r, s);
        vm.stopBroadcast();

        uint256 balanceAfter = token.balanceOf(recipient);
        console.log("Balance After:", balanceAfter / 1e18, "MCH");
        console.log("\nSUCCESS! Claimed:", (balanceAfter - balanceBefore) / 1e18, "MCH");
    }
}