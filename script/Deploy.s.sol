// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Script, console} from "forge-std/Script.sol";
import {BeaconProxy} from "@openzeppelin/contracts/proxy/beacon/BeaconProxy.sol";
import {VersionedBeacon} from "../src/VersionedBeacon.sol";
import {TokenV1} from "../src/TokenV1.sol";

contract Deploy is Script {
    function run() external {
        address deployer = vm.envAddress("DEPLOYER_ADDRESS");
        uint256 pk = vm.envUint("PRIVATE_KEY");

        vm.startBroadcast(pk);

        // 1. Deploy V1 implementation (logic only, no state)
        TokenV1 implV1 = new TokenV1();
        console.log("TokenV1 impl:", address(implV1));

        // 2. Deploy VersionedBeacon pointing to V1
        VersionedBeacon beacon = new VersionedBeacon(address(implV1), deployer);
        console.log("VersionedBeacon:", address(beacon));

        // 3. Deploy BeaconProxy with initialization data
        bytes memory initData = abi.encodeCall(
            TokenV1.initialize,
            ("VegaToken", "VGT", 1_000_000e18, deployer)
        );
        BeaconProxy proxy = new BeaconProxy(address(beacon), initData);
        console.log("BeaconProxy (token):", address(proxy));

        vm.stopBroadcast();

        console.log("\n=== Deployment Summary ===");
        console.log("TokenV1 impl  :", address(implV1));
        console.log("Beacon        :", address(beacon));
        console.log("Token Proxy   :", address(proxy));
        console.log("Version count :", beacon.getVersionCount());
        console.log("Active index  :", beacon.currentVersionIndex());
    }
}
