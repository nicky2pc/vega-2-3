// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Script, console} from "forge-std/Script.sol";
import {VersionedBeacon} from "../src/VersionedBeacon.sol";

/// @notice Rolls the beacon back to any historical implementation by index.
/// @dev Set BEACON_ADDRESS and ROLLBACK_INDEX env vars.
contract Rollback is Script {
    function run() external {
        uint256 pk = vm.envUint("PRIVATE_KEY");
        address beaconAddr = vm.envAddress("BEACON_ADDRESS");
        uint256 rollbackIndex = vm.envUint("ROLLBACK_INDEX");

        VersionedBeacon beacon = VersionedBeacon(beaconAddr);

        console.log("Before rollback:");
        console.log("  Active index :", beacon.currentVersionIndex());
        console.log("  Active impl  :", beacon.implementation());
        console.log("  Version count:", beacon.getVersionCount());

        vm.startBroadcast(pk);
        beacon.rollbackTo(rollbackIndex);
        vm.stopBroadcast();

        console.log("\nAfter rollback:");
        console.log("  Active index :", beacon.currentVersionIndex());
        console.log("  Active impl  :", beacon.implementation());
    }
}
