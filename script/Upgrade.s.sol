// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Script, console} from "forge-std/Script.sol";
import {VersionedBeacon} from "../src/VersionedBeacon.sol";
import {TokenV2} from "../src/TokenV2.sol";
import {TokenV3} from "../src/TokenV3.sol";

/// @notice Deploys the next implementation and registers it in the beacon.
/// @dev Set TARGET_VERSION env var to "V2" or "V3".
///      Set BEACON_ADDRESS env var to the deployed VersionedBeacon address.
contract Upgrade is Script {
    function run() external {
        uint256 pk = vm.envUint("PRIVATE_KEY");
        address beaconAddr = vm.envAddress("BEACON_ADDRESS");
        string memory targetVersion = vm.envString("TARGET_VERSION");

        VersionedBeacon beacon = VersionedBeacon(beaconAddr);

        console.log("Before upgrade:");
        console.log("  Version count:", beacon.getVersionCount());
        console.log("  Active index :", beacon.currentVersionIndex());

        vm.startBroadcast(pk);

        address newImpl;
        if (keccak256(bytes(targetVersion)) == keccak256("V2")) {
            newImpl = address(new TokenV2());
            console.log("Deployed TokenV2 impl:", newImpl);
        } else if (keccak256(bytes(targetVersion)) == keccak256("V3")) {
            newImpl = address(new TokenV3());
            console.log("Deployed TokenV3 impl:", newImpl);
        } else {
            revert("Unknown TARGET_VERSION: use V2 or V3");
        }

        beacon.upgradeToVersion(newImpl);

        vm.stopBroadcast();

        console.log("\n=== After Upgrade ===");
        console.log("New impl       :", newImpl);
        console.log("Version count  :", beacon.getVersionCount());
        console.log("Active index   :", beacon.currentVersionIndex());
        console.log("Active impl    :", beacon.implementation());
    }
}
