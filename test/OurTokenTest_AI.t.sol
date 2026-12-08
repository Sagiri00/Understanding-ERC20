// SPDX-License-Identifier: MIT

pragma solidity ^0.8.24;

import {DeployOurToken} from "../script/DeployOurToken.s.sol";
import {OurToken} from "../src/OurToken.sol";
import {Test} from "forge-std/Test.sol";
import {IERC20Errors} from "lib/openzeppelin-contracts/contracts/interfaces/draft-IERC6093.sol";

interface MintableToken {
    function mint(address, uint256) external;
}

contract OurTokenTest_AI is Test {
    OurToken public ourToken;
    DeployOurToken public deployer;

    address public owner; // receives the initial supply
    address public bob = makeAddr("bob");
    address public alice = makeAddr("alice");

    uint256 public constant STARTING_BALANCE = 100 ether;

    // Redeclared so they can be used with expectEmit
    event Transfer(address indexed from, address indexed to, uint256 value);
    event Approval(address indexed owner, address indexed spender, uint256 value);

    function setUp() public {
        deployer = new DeployOurToken();
        ourToken = deployer.run();

        // Assumes the script uses vm.startBroadcast() with no arguments
        owner = msg.sender;

        vm.prank(owner);
        ourToken.transfer(bob, STARTING_BALANCE);
    }

    /*//////////////////////////////////////////////////////////////
                           METADATA & SUPPLY
    //////////////////////////////////////////////////////////////*/

    function testInitialSupply() public {
        assertEq(ourToken.totalSupply(), deployer.INITIAL_SUPPLY());
    }

    function testMetadata() public {
        assertEq(ourToken.name(), "Our Token");
        assertEq(ourToken.symbol(), "OT");
        assertEq(ourToken.decimals(), 18);
    }

    function testDeployerReceivesRemainingSupply() public {
        assertEq(ourToken.balanceOf(owner), deployer.INITIAL_SUPPLY() - STARTING_BALANCE);
    }

    function testConstructorEmitsTransferFromZero() public {
        vm.expectEmit(true, true, false, true);
        emit Transfer(address(0), address(this), 1 ether);
        new OurToken(1 ether);
    }

    function testUsersCantMint() public {
        vm.expectRevert();
        MintableToken(address(ourToken)).mint(address(this), 1);
    }

    /*//////////////////////////////////////////////////////////////
                               TRANSFERS
    //////////////////////////////////////////////////////////////*/

    function testTransferUpdatesBalances() public {
        vm.prank(bob);
        bool success = ourToken.transfer(alice, 40 ether);

        assertTrue(success);
        assertEq(ourToken.balanceOf(bob), STARTING_BALANCE - 40 ether);
        assertEq(ourToken.balanceOf(alice), 40 ether);
        assertEq(ourToken.totalSupply(), deployer.INITIAL_SUPPLY());
    }

    function testTransferEmitsEvent() public {
        vm.expectEmit(true, true, false, true, address(ourToken));
        emit Transfer(bob, alice, 1 ether);

        vm.prank(bob);
        ourToken.transfer(alice, 1 ether);
    }

    function testTransferEntireBalance() public {
        vm.prank(bob);
        ourToken.transfer(alice, STARTING_BALANCE);

        assertEq(ourToken.balanceOf(bob), 0);
        assertEq(ourToken.balanceOf(alice), STARTING_BALANCE);
    }

    function testTransferZeroAmount() public {
        vm.prank(alice);
        assertTrue(ourToken.transfer(bob, 0));
        assertEq(ourToken.balanceOf(bob), STARTING_BALANCE);
    }

    function testTransferToSelf() public {
        vm.prank(bob);
        ourToken.transfer(bob, 1 ether);
        assertEq(ourToken.balanceOf(bob), STARTING_BALANCE);
    }

    function testTransferRevertsOnInsufficientBalance() public {
        vm.prank(bob);
        vm.expectRevert(
            abi.encodeWithSelector(
                IERC20Errors.ERC20InsufficientBalance.selector, bob, STARTING_BALANCE, STARTING_BALANCE + 1
            )
        );
        ourToken.transfer(alice, STARTING_BALANCE + 1);
    }

    function testTransferRevertsToZeroAddress() public {
        vm.prank(bob);
        vm.expectRevert(abi.encodeWithSelector(IERC20Errors.ERC20InvalidReceiver.selector, address(0)));
        ourToken.transfer(address(0), 1);
    }

    /*//////////////////////////////////////////////////////////////
                               ALLOWANCES
    //////////////////////////////////////////////////////////////*/

    function testApproveSetsAllowanceAndEmits() public {
        vm.expectEmit(true, true, false, true, address(ourToken));
        emit Approval(bob, alice, 50 ether);

        vm.prank(bob);
        assertTrue(ourToken.approve(alice, 50 ether));
        assertEq(ourToken.allowance(bob, alice), 50 ether);
        assertEq(ourToken.allowance(alice, bob), 0);
    }

    function testApproveOverwritesAllowance() public {
        vm.startPrank(bob);
        ourToken.approve(alice, 50 ether);
        ourToken.approve(alice, 10 ether);
        vm.stopPrank();

        assertEq(ourToken.allowance(bob, alice), 10 ether);
    }

    function testTransferFromSpendsAllowance() public {
        vm.prank(bob);
        ourToken.approve(alice, 50 ether);

        address carol = makeAddr("carol");
        vm.prank(alice);
        assertTrue(ourToken.transferFrom(bob, carol, 20 ether));

        assertEq(ourToken.balanceOf(carol), 20 ether);
        assertEq(ourToken.balanceOf(alice), 0);
        assertEq(ourToken.balanceOf(bob), STARTING_BALANCE - 20 ether);
        assertEq(ourToken.allowance(bob, alice), 30 ether);
    }

    function testTransferFromRevertsWithoutAllowance() public {
        vm.prank(alice);
        vm.expectRevert(abi.encodeWithSelector(IERC20Errors.ERC20InsufficientAllowance.selector, alice, 0, 1));
        ourToken.transferFrom(bob, alice, 1);
    }

    function testTransferFromRevertsAboveAllowance() public {
        vm.prank(bob);
        ourToken.approve(alice, 10 ether);

        vm.prank(alice);
        vm.expectRevert(
            abi.encodeWithSelector(IERC20Errors.ERC20InsufficientAllowance.selector, alice, 10 ether, 10 ether + 1)
        );
        ourToken.transferFrom(bob, alice, 10 ether + 1);
    }

    function testAllowanceUnchangedWhenTransferFromReverts() public {
        vm.prank(bob);
        ourToken.approve(alice, STARTING_BALANCE * 2);

        vm.prank(alice);
        vm.expectRevert(
            abi.encodeWithSelector(
                IERC20Errors.ERC20InsufficientBalance.selector, bob, STARTING_BALANCE, STARTING_BALANCE + 1
            )
        );
        ourToken.transferFrom(bob, alice, STARTING_BALANCE + 1);

        assertEq(ourToken.allowance(bob, alice), STARTING_BALANCE * 2);
    }

    function testInfiniteAllowanceIsNotReduced() public {
        vm.prank(bob);
        ourToken.approve(alice, type(uint256).max);

        vm.prank(alice);
        ourToken.transferFrom(bob, alice, 10 ether);

        assertEq(ourToken.allowance(bob, alice), type(uint256).max);
    }

    function testApproveRevertsForZeroAddress() public {
        vm.prank(bob);
        vm.expectRevert(abi.encodeWithSelector(IERC20Errors.ERC20InvalidSpender.selector, address(0)));
        ourToken.approve(address(0), 1);
    }

    /*//////////////////////////////////////////////////////////////
                                  FUZZ
    //////////////////////////////////////////////////////////////*/

    function testFuzzTransfer(address to, uint256 amount) public {
        vm.assume(to != address(0) && to != bob);
        amount = bound(amount, 0, STARTING_BALANCE);
        uint256 toBefore = ourToken.balanceOf(to);

        vm.prank(bob);
        ourToken.transfer(to, amount);

        assertEq(ourToken.balanceOf(bob), STARTING_BALANCE - amount);
        assertEq(ourToken.balanceOf(to), toBefore + amount);
        assertEq(ourToken.totalSupply(), deployer.INITIAL_SUPPLY());
    }

    function testFuzzTransferFrom(uint256 approved, uint256 amount) public {
        approved = bound(approved, 0, STARTING_BALANCE);
        amount = bound(amount, 0, approved);

        vm.prank(bob);
        ourToken.approve(alice, approved);

        vm.prank(alice);
        ourToken.transferFrom(bob, alice, amount);

        assertEq(ourToken.balanceOf(alice), amount);
        assertEq(ourToken.balanceOf(bob), STARTING_BALANCE - amount);
        assertEq(ourToken.allowance(bob, alice), approved - amount);
    }
}
