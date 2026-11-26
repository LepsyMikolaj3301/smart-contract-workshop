// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {Registry} from "../src/Registry.sol";

contract RegistryTest is Test {
    Registry r;

    function setUp() public {
        r = new Registry();
    }

    function test_Register() public {
        r.register("Alice", address(0xBEEF));
        assertEq(r.count(), 1);
        (string memory n, address a, address g) = r.getParticipant(0);
        assertEq(n, "Alice");
        assertEq(a, address(this));
        assertEq(g, address(0xBEEF));
    }

    function test_CannotRegisterTwice() public {
        r.register("Alice", address(1));
        vm.expectRevert(unicode"Już zarejestrowano");
        r.register("Alice2", address(2));
    }

    function test_EmptyNameReverts() public {
        vm.expectRevert("Pusta nazwa");
        r.register("", address(1));
    }
}
