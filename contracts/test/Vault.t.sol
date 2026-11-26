// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {Vault} from "../src/Vault.sol";

contract VaultTest is Test {
    Vault v;
    address a = makeAddr("a");
    address b = makeAddr("b");
    address c = makeAddr("c");
    address dest = makeAddr("dest");

    function setUp() public {
        address[] memory o = new address[](3);
        o[0] = a;
        o[1] = b;
        o[2] = c;
        v = new Vault(o, 2, 1 hours);
        vm.deal(address(this), 10 ether);
        (bool ok,) = address(v).call{value: 5 ether}("");
        require(ok);
    }

    function test_FullFlow() public {
        vm.prank(a);
        uint256 id = v.requestWithdraw(dest, 2 ether);
        vm.prank(a);
        v.approve(id);
        vm.prank(b);
        v.approve(id);

        vm.warp(block.timestamp + 1 hours);
        vm.prank(c);
        v.execute(id);
        assertEq(dest.balance, 2 ether);
        assertEq(v.balance(), 3 ether);
    }

    function test_TooEarly() public {
        vm.prank(a);
        uint256 id = v.requestWithdraw(dest, 1 ether);
        vm.prank(a);
        v.approve(id);
        vm.prank(b);
        v.approve(id);
        vm.prank(a);
        vm.expectRevert(unicode"Zbyt wcześnie");
        v.execute(id);
    }

    function test_NotEnoughApprovals() public {
        vm.prank(a);
        uint256 id = v.requestWithdraw(dest, 1 ether);
        vm.prank(a);
        v.approve(id);
        vm.warp(block.timestamp + 2 hours);
        vm.prank(a);
        vm.expectRevert(unicode"Za mało zatwierdzeń");
        v.execute(id);
    }

    function test_DoubleApproveAndNonOwner() public {
        vm.prank(a);
        uint256 id = v.requestWithdraw(dest, 1 ether);
        vm.prank(a);
        v.approve(id);
        vm.prank(a);
        vm.expectRevert(unicode"Już zatwierdzono");
        v.approve(id);
        vm.prank(dest);
        vm.expectRevert(unicode"Nie jesteś jednym z właścicieli");
        v.approve(id);
    }

    function test_NoDoubleExecute() public {
        vm.prank(a);
        uint256 id = v.requestWithdraw(dest, 1 ether);
        vm.prank(a);
        v.approve(id);
        vm.prank(b);
        v.approve(id);
        vm.warp(block.timestamp + 1 hours);
        vm.prank(a);
        v.execute(id);
        vm.prank(a);
        vm.expectRevert(unicode"Już wykonano");
        v.execute(id);
    }
}
