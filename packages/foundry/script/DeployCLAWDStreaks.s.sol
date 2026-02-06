// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;
import "./DeployHelpers.s.sol";
import "../contracts/CLAWDStreaks.sol";

contract DeployCLAWDStreaks is ScaffoldETHDeploy {
    function run() external ScaffoldEthDeployerRunner {
        CLAWDStreaks s = new CLAWDStreaks(0x9f86dB9fc6f7c9408e8Fda3Ff8ce4e78ac7a6b07);
        console.logString(string.concat("CLAWDStreaks deployed at: ", vm.toString(address(s))));
    }
}
