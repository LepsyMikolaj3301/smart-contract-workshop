// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {SimpleSwap} from "../src/SimpleSwap.sol";
import {WorkshopToken} from "../src/token/WorkshopToken.sol";

contract SimpleSwapTest is Test {
    SimpleSwap swap;
    WorkshopToken ktk;
    WorkshopToken pcn;
    address kasia = makeAddr("kasia");
    address piotr = makeAddr("piotr");

    function setUp() public {
        swap = new SimpleSwap();
        vm.prank(kasia);
        ktk = new WorkshopToken("KasiaToken", "KTK", 1000);
        vm.prank(piotr);
        pcn = new WorkshopToken("PiotrCoin", "PCN", 500);
    }

    function _offer() internal returns (uint256 id) {
        vm.startPrank(kasia);
        ktk.approve(address(swap), 100 ether);
        id = swap.createOffer(address(ktk), 100 ether, address(pcn), 50 ether);
        vm.stopPrank();
    }

    function test_AtomicSwap() public {
        uint256 id = _offer();
        vm.startPrank(piotr);
        pcn.approve(address(swap), 50 ether);
        swap.fillOffer(id);
        vm.stopPrank();
        assertEq(ktk.balanceOf(piotr), 100 ether);
        assertEq(pcn.balanceOf(kasia), 50 ether);
        assertEq(ktk.balanceOf(address(swap)), 0);
    }

    function test_FillWithoutApproveReverts() public {
        uint256 id = _offer();
        vm.prank(piotr);
        vm.expectRevert();
        swap.fillOffer(id);
        // oferta wciąż dostępna (atomowość)
        (,,,,, bool filled,) = swap.offers(id);
        assertFalse(filled);
    }

    function test_CancelRefunds() public {
        uint256 id = _offer();
        vm.prank(piotr);
        vm.expectRevert(unicode"Nie jesteś twórcą oferty");
        swap.cancelOffer(id);
        vm.prank(kasia);
        swap.cancelOffer(id);
        assertEq(ktk.balanceOf(kasia), 1000 ether);
    }

    function test_NoDoubleFill() public {
        uint256 id = _offer();
        vm.startPrank(piotr);
        pcn.approve(address(swap), 100 ether);
        swap.fillOffer(id);
        vm.expectRevert(unicode"Oferta niedostępna");
        swap.fillOffer(id);
    }
}
