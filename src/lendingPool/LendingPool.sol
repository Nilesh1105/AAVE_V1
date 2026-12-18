// SPDX-License-Identifier: MIT

pragma solidity ^0.8.20;

import {ReentrancyGuard} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";
import {LendingPoolAddressProvider} from "../configuration/LendingPoolAddressProvider.sol";
import {LendingPoolCore} from "./LendingPoolCore.sol";

contract LendingPool is ReentrancyGuard {
    ////////////////////////////////////////
    //Errors                              //
    ////////////////////////////////////////
    error LendingPool__ReserveIsNotActive();
    error LendingPool__ReserveIsFreezed();
    error LendingPool__ReserveIsFrozen();
    error LendingPool__AddressIsZero();

    ////////////////////////////////////////
    //State Variables                     //
    ////////////////////////////////////////
    LendingPoolAddressProvider private s_addressesProvider;
    LendingPoolCore private s_core;

    ////////////////////////////////////////
    //Modifiers                           //
    ////////////////////////////////////////
    modifier onlyActiveReserve(address _reserve) {
        if (!s_core.getReserveIsActive(_reserve)) {
            revert LendingPool__ReserveIsNotActive();
        }
        _;
    }

    modifier onlyUnfreezedReserve(address _reserve) {
        if (s_core.getReserveIsFreezed(_reserve)) {
            revert LendingPool__ReserveIsFreezed();
        }
        _;
    }

    modifier onlyAmountGreaterThanZero(uint256 _amount) {
        if (_amount == 0) {
            revert LendingPool__ReserveIsFrozen();
        }
        _;
    }

    ////////////////////////////////////////
    //Functions                           //
    ////////////////////////////////////////
    constructor(address _providerAddress) {
        if (_providerAddress == address(0)) {
            revert LendingPool__AddressIsZero();
        }

        s_addressesProvider = LendingPoolAddressProvider(_providerAddress);
        address coreAddress = s_addressesProvider.getLendingPoolCore();

        if (coreAddress == address(0)) {
            revert LendingPool__AddressIsZero();
        }

        s_core = LendingPoolCore(coreAddress);
    }

    ////////////////////////////////////////
    //External Functions                  //
    ////////////////////////////////////////
    function deposit(address _reserve, uint256 _amount, uint16 _referralCode)
        external
        payable
        nonReentrant
        onlyActiveReserve(_reserve)
        onlyUnfreezedReserve(_reserve)
        onlyAmountGreaterThanZero(_amount)
    {}
}
