// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

/**
 * @title CLAWDStreaks
 * @notice Daily check-in streak tracker. Burn 1K CLAWD per check-in.
 *         Miss a day → streak resets. Tracks longest streak per user + global.
 */
contract CLAWDStreaks is ReentrancyGuard {
    using SafeERC20 for IERC20;

    IERC20 public immutable clawd;
    address public constant DEAD = 0x000000000000000000000000000000000000dEaD;

    uint256 public constant CHECK_IN_COST = 1000 * 1e18;
    uint256 public constant DAY = 1 days;

    uint256 public totalBurned;
    uint256 public totalCheckIns;
    uint256 public totalUsers;

    struct UserData {
        uint256 currentStreak;
        uint256 longestStreak;
        uint256 lastCheckIn;
        uint256 totalCheckIns;
    }

    mapping(address => UserData) public users;

    // Global top streak
    address public topStreakHolder;
    uint256 public topStreak;

    event CheckedIn(address indexed user, uint256 streak, uint256 longest);

    constructor(address _clawd) {
        clawd = IERC20(_clawd);
    }

    function checkIn() external nonReentrant {
        UserData storage u = users[msg.sender];

        // First-time user
        if (u.lastCheckIn == 0) {
            totalUsers++;
        }

        // Check not already checked in today
        uint256 today = block.timestamp / DAY;
        uint256 lastDay = u.lastCheckIn / DAY;
        require(today > lastDay || u.lastCheckIn == 0, "Already checked in today");

        // Burn cost
        clawd.safeTransferFrom(msg.sender, DEAD, CHECK_IN_COST);
        totalBurned += CHECK_IN_COST;

        // Update streak
        if (u.lastCheckIn == 0 || today == lastDay + 1) {
            // Consecutive day or first check-in
            u.currentStreak++;
        } else {
            // Missed day(s) — reset
            u.currentStreak = 1;
        }

        if (u.currentStreak > u.longestStreak) {
            u.longestStreak = u.currentStreak;
        }

        u.lastCheckIn = block.timestamp;
        u.totalCheckIns++;
        totalCheckIns++;

        // Update global top
        if (u.currentStreak > topStreak) {
            topStreak = u.currentStreak;
            topStreakHolder = msg.sender;
        }

        emit CheckedIn(msg.sender, u.currentStreak, u.longestStreak);
    }

    function getUser(address user) external view returns (
        uint256 currentStreak, uint256 longestStreak, uint256 lastCheckIn, uint256 checkIns
    ) {
        UserData storage u = users[user];
        // Compute effective current streak (might be broken if missed today)
        uint256 today = block.timestamp / DAY;
        uint256 lastDay = u.lastCheckIn / DAY;
        uint256 effective = u.currentStreak;
        if (u.lastCheckIn > 0 && today > lastDay + 1) {
            effective = 0; // Streak broken
        }
        return (effective, u.longestStreak, u.lastCheckIn, u.totalCheckIns);
    }
}
