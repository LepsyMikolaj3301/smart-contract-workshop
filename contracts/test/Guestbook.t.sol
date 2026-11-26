// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {Guestbook} from "../src/Guestbook.sol";

contract GuestbookTest is Test {
    Guestbook gb;
    address alice = makeAddr("alice");

    function setUp() public {
        gb = new Guestbook();
        vm.deal(alice, 10 ether);
    }

    function test_SignWithTip() public {
        vm.prank(alice);
        gb.sign{value: 1 ether}("hello");
        assertEq(gb.count(), 1);
        (address s, string memory m, uint256 tip,) = gb.getEntry(0);
        assertEq(s, alice);
        assertEq(m, "hello");
        assertEq(tip, 1 ether);
        assertTrue(gb.hasSigned(alice));
    }

    function test_SignWithoutTip() public {
        vm.prank(alice);
        gb.sign("free");
        assertEq(gb.count(), 1);
    }

    function test_OnlyOwnerWithdraws() public {
        vm.prank(alice);
        gb.sign{value: 1 ether}("x");
        vm.prank(alice);
        vm.expectRevert(unicode"Nie jesteś właścicielem");
        gb.withdraw();

        uint256 before = address(this).balance;
        gb.withdraw();
        assertEq(address(this).balance - before, 1 ether);
    }

    receive() external payable {}
}
