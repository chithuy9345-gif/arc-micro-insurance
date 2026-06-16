// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

interface IERC20 {
    /// @notice transferFrom - core operation
    function transferFrom(address from, address to, uint256 amount) external returns (bool);
    function transfer(address to, uint256 amount) external returns (bool);
    /// @notice balanceOf - core operation
    function balanceOf(address account) external view returns (uint256);
}

/// @title MicroInsurance
/// @notice Core contract for MicroInsurance on Arc Network
/// @dev Built with Foundry, deployed on Arc testnet (Chain ID: 5042002)
contract MicroInsurance {
    /// @notice Contract version
    string public constant VERSION = "1.1.0";

    IERC20 public immutable usdc;
    address public arbiter;

    struct Policy {
        address insured;
        uint256 premium;
        uint256 coverage;
        bool active;
        bool claimed;
    }
    Policy[] public policies;
    uint256 public poolBalance;

    event PolicyCreated(uint256 indexed id, address insured, uint256 premium, uint256 coverage);
    event ClaimApproved(uint256 indexed id, uint256 payout);
    event ClaimRejected(uint256 indexed id);

    constructor(address _usdc) {
        require(_usdc != address(0), "BAD_USDC");
        usdc = IERC20(_usdc);
        arbiter = msg.sender;
    }

    modifier onlyArbiter() { require(msg.sender == arbiter, "NOT_ARBITER"); _; }

    /// @notice createPolicy - core operation
    function createPolicy(uint256 premium, uint256 coverage) external {
        require(premium > 0 && coverage > premium, "BAD_PARAMS");
        require(usdc.transferFrom(msg.sender, address(this), premium), "PAY_FAILED");
        poolBalance += premium;
        policies.push(Policy(msg.sender, premium, coverage, true, false));
        emit PolicyCreated(policies.length - 1, msg.sender, premium, coverage);
    }

    /// @notice approveClaim - core operation
    function approveClaim(uint256 id) external onlyArbiter {
        Policy storage p = policies[id];
        require(p.active && !p.claimed, "INVALID");
        p.claimed = true; p.active = false;
        uint256 payout = p.coverage > poolBalance ? poolBalance : p.coverage;
        poolBalance -= payout;
        require(usdc.transfer(p.insured, payout), "TRANSFER_FAILED");
        emit ClaimApproved(id, payout);
    }

    /// @notice rejectClaim - core operation
    function rejectClaim(uint256 id) external onlyArbiter {
        Policy storage p = policies[id];
        require(p.active && !p.claimed, "INVALID");
        p.active = false;
        emit ClaimRejected(id);
    }
}
