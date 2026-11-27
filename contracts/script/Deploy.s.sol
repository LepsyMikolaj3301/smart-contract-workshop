// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Script, console} from "forge-std/Script.sol";
import {Registry} from "../src/Registry.sol";

contract DeployAll is Script {
    function run() external {
        vm.startBroadcast();
        Registry registry = new Registry();
        vm.stopBroadcast();
        console.log("REGISTRY=%s", address(registry));
    }
}
