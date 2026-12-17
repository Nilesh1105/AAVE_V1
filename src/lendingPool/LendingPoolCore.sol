// SPDX-License-Identifier: MIT

pragma solidity ^0.8.20;

import {CoreLibrary} from "../libraries/CoreLibrary.sol";

contract LendingPoolCore {
    ////////////////////////////////////////
    //Errors                              //
    ////////////////////////////////////////
    error LendingPoolCore__AddressIsZero();
    error LendingPoolCore__ReserveAddressToRemoveIsNotEqualToLastReserveAddress(
        address reserveToRemove, address lastReserveAddress
    );
    error LendingPoolCore__ReserveHasBorrows(uint256 totalBorrows);
    error LendingPoolCore__NoReserveInList();

    ////////////////////////////////////////
    //State Variables                     //
    ////////////////////////////////////////
    mapping(address reserveAddress => CoreLibrary.ReserveData reserveData) internal s_reserve;
    mapping(address user => mapping(address reserve => CoreLibrary.UserReserveData userReserveData)) internal
        s_userReserveData;
    mapping(address reserve => bool isAdded) internal s_isReserveAdded;
    address[] internal s_reserveList;

    ////////////////////////////////////////
    //Events                              //
    ////////////////////////////////////////
    event ReserveRemoved(address indexed reserveToRemove);

    ////////////////////////////////////////
    //Modifiers                           //
    ////////////////////////////////////////
    modifier onlyLendingPoolConfigurator() {
        _;
    }

    // q - This is incomplete modifier

    ////////////////////////////////////////
    //Internal & Private Functions        //
    ////////////////////////////////////////
    function _addReserve(address _reserve) internal {
        if (s_isReserveAdded[_reserve]) {
            return;
        }

        s_reserveList.push(_reserve);
        s_isReserveAdded[_reserve] = true;
    }

    ////////////////////////////////////////
    //External & Public Functions         //
    ////////////////////////////////////////
    function getReservesList() external view returns (address[] memory) {
        return s_reserveList;
    }

    ////////////////////////////////////////////////////////////////////////////////////////////////
    function removeLastReserve(address _reserveToRemove) external onlyLendingPoolConfigurator {
        if (_reserveToRemove == address(0)) {
            revert LendingPoolCore__AddressIsZero();
        }

        if (s_reserveList.length == 0) {
            revert LendingPoolCore__NoReserveInList();
        }

        address lastReserveAddress = s_reserveList[s_reserveList.length - 1];

        if (_reserveToRemove != lastReserveAddress) {
            revert LendingPoolCore__ReserveAddressToRemoveIsNotEqualToLastReserveAddress(
                _reserveToRemove, lastReserveAddress
            );
        }

        uint256 totalBorrows = getReserveTotalBorrows(_reserveToRemove);

        if (totalBorrows != 0) {
            revert LendingPoolCore__ReserveHasBorrows(totalBorrows);
        }

        s_reserveList.pop();
        delete s_reserve[_reserveToRemove];
        s_isReserveAdded[_reserveToRemove] = false;

        emit ReserveRemoved(_reserveToRemove);
    }

    function getReserveTotalBorrows(address _reserve) public view returns (uint256) {
        return CoreLibrary.getTotalBorrows(s_reserve[_reserve]);
    }
}
