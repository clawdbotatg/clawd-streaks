// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;
import "forge-std/Test.sol";
import "../contracts/CLAWDStreaks.sol";
import "@openzeppelin/contracts/token/ERC20/ERC20.sol";

contract MockCLAWD is ERC20 {
    constructor() ERC20("CLAWD","CLAWD") { _mint(msg.sender, 100e27); }
}

contract CLAWDStreaksTest is Test {
    CLAWDStreaks public streaks;
    MockCLAWD public clawd;
    address alice = address(0xA11CE);
    address constant DEAD = 0x000000000000000000000000000000000000dEaD;

    function setUp() public {
        vm.warp(86400 * 100); // Start at day 100 to avoid day-0 edge cases
        clawd = new MockCLAWD();
        streaks = new CLAWDStreaks(address(clawd));
        clawd.transfer(alice, 10e24);
        vm.prank(alice); clawd.approve(address(streaks), type(uint256).max);
    }

    function test_FirstCheckIn() public {
        vm.prank(alice); streaks.checkIn();
        (uint256 cs, uint256 ls,, uint256 ci) = streaks.getUser(alice);
        assertEq(cs, 1);
        assertEq(ls, 1);
        assertEq(ci, 1);
    }

    function test_ConsecutiveStreak() public {
        vm.prank(alice); streaks.checkIn();
        vm.warp(block.timestamp + 1 days);
        vm.prank(alice); streaks.checkIn();
        vm.warp(block.timestamp + 1 days);
        vm.prank(alice); streaks.checkIn();
        (uint256 cs, uint256 ls,,) = streaks.getUser(alice);
        assertEq(cs, 3);
        assertEq(ls, 3);
    }

    function test_BrokenStreak() public {
        vm.prank(alice); streaks.checkIn();
        vm.warp(block.timestamp + 1 days);
        vm.prank(alice); streaks.checkIn();
        vm.warp(block.timestamp + 3 days); // Skip 2 days
        vm.prank(alice); streaks.checkIn();
        (uint256 cs, uint256 ls,,) = streaks.getUser(alice);
        assertEq(cs, 1); // Reset
        assertEq(ls, 2); // Previous best
    }

    function test_RevertDoubleCheckIn() public {
        vm.prank(alice); streaks.checkIn();
        vm.prank(alice);
        vm.expectRevert("Already checked in today");
        streaks.checkIn();
    }

    function test_BurnCost() public {
        uint256 deadBefore = clawd.balanceOf(DEAD);
        vm.prank(alice); streaks.checkIn();
        assertEq(clawd.balanceOf(DEAD), deadBefore + 1000 * 1e18);
        assertEq(streaks.totalBurned(), 1000 * 1e18);
    }

    function test_GlobalTop() public {
        vm.prank(alice); streaks.checkIn();
        assertEq(streaks.topStreakHolder(), alice);
        assertEq(streaks.topStreak(), 1);
    }

    function test_TotalUsers() public {
        vm.prank(alice); streaks.checkIn();
        assertEq(streaks.totalUsers(), 1);
    }
}
