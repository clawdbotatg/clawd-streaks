//SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;
import "./DeployHelpers.s.sol";
import { DeployCLAWDStreaks } from "./DeployCLAWDStreaks.s.sol";
contract DeployScript is ScaffoldETHDeploy {
  function run() external { DeployCLAWDStreaks d = new DeployCLAWDStreaks(); d.run(); }
}
