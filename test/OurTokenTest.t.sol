// SPDX-License-Identifier: MIT

pragma solidity ^0.8.24;

import {Test, console} from "forge-std/Test.sol";
import {DeployOurToken} from "script/DeployOurToken.s.sol";
import {OurToken} from "src/OurToken.sol";
import {Vm} from "forge-std/Vm.sol";

contract OurTokenTest is Test {
    OurToken public ourToken;
    DeployOurToken public deployer;

    uint256 STARTING_USER_BALANCE = 100 ether;

    address bob = makeAddr("bob");
    address alice = makeAddr("alice");

    function setUp() public {
        deployer = new DeployOurToken();
        ourToken = deployer.run();

        vm.prank(address(msg.sender));
        // vm.deal(address(deployer), 500 ether);
        // vm.hoax(address(deployer), 50 ether);
        ourToken.transfer(bob, STARTING_USER_BALANCE);
    }

    function testBobBalance() public view {
        console.log("Balance of BOB: ", ourToken.balanceOf(address(bob)));
        console.log("Balance of Deployer: ", ourToken.balanceOf(address(deployer)));
        console.log("Funds in Our Token: ", address(ourToken).balance);
        console.log("Balance of Our Token (Msg.sender): ", ourToken.balanceOf(msg.sender));
        console.log("Balance of address(this): ", ourToken.balanceOf(address(this)));

        assertEq(STARTING_USER_BALANCE, ourToken.balanceOf(bob));
    }

    function testAllowencesWorks() public {
        uint256 initialAllowence = 1000;

        vm.prank(bob);
        ourToken.approve(alice, initialAllowence);

        uint256 transferAmount = 500;

        vm.prank(alice);
        ourToken.transferFrom(bob, alice, transferAmount);

        console.log("Balance of bob: ", ourToken.balanceOf(bob));
        console.log("Balance of Alice", ourToken.balanceOf(alice));

        assertEq(ourToken.balanceOf(alice), transferAmount);
        assertEq(ourToken.balanceOf(bob), STARTING_USER_BALANCE - transferAmount);
    }
}
