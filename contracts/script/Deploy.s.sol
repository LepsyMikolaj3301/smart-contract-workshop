// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Script, console} from "forge-std/Script.sol";
import {Registry} from "../src/Registry.sol";
import {SimpleSwap} from "../src/SimpleSwap.sol";

contract DeployAll is Script {
    function run() external {
        vm.startBroadcast();
        Registry registry = new Registry();
        SimpleSwap swap = new SimpleSwap();
        vm.stopBroadcast();
        console.log("REGISTRY=%s", address(registry));
        console.log("SWAP=%s", address(swap));
    }
}
