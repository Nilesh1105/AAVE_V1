// SPDX-License-Identifier: MIT

pragma solidity ^0.8.20;

import {CoreLibrary} from "../libraries/CoreLibrary.sol";
import {LendingPoolAddressProvider} from "../configuration/LendingPoolAddressProvider.sol";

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
    error LendingPoolCore__OnlyLendingPoolConfigurator();

    ////////////////////////////////////////
    //State Variables                     //
    ////////////////////////////////////////
    LendingPoolAddressProvider private immutable i_addressProvider;
    mapping(address reserveAddress => CoreLibrary.ReserveData reserveData) internal s_reserve;
    mapping(address user => mapping(address reserve => CoreLibrary.UserReserveData userReserveData)) internal
        s_userReserveData;
    mapping(address reserve => bool isAdded) internal s_isReserveAdded;
    address[] internal s_reserveList;

    ////////////////////////////////////////
    //Events                              //
    ////////////////////////////////////////
    event ReserveRemoved(address indexed reserveToRemove);
    event ReserveInitialized(
        address indexed reserve, address indexed aTokenAddress, address indexed interestRateStrategyAddress
    );

    ////////////////////////////////////////
    //Modifiers                           //
    ////////////////////////////////////////
    modifier onlyLendingPoolConfigurator() {
        if (msg.sender != i_addressProvider.getLendingPoolConfiguration()) {
            revert LendingPoolCore__OnlyLendingPoolConfigurator();
        }
        _;
    }

    // q - This is incomplete modifier

    ////////////////////////////////////////
    //Functions                           //
    ////////////////////////////////////////
    constructor(address _addressProvider) {
        if (_addressProvider == address(0)) {
            revert LendingPoolCore__AddressIsZero();
        }
        i_addressProvider = LendingPoolAddressProvider(_addressProvider);
    }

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
    function initReserve(
        address _reserve,
        address _aTokenAddress,
        uint256 _decimals,
        address _interestRateStrategyAddress
    ) external onlyLendingPoolConfigurator {
        CoreLibrary.init(s_reserve[_reserve], _aTokenAddress, _decimals, _interestRateStrategyAddress);
        _addReserve(_reserve);

        emit ReserveInitialized(_reserve, _aTokenAddress, _interestRateStrategyAddress);
    }

    /////////////////////////////////////////////
    //External & Public - View & Pure Functions//
    /////////////////////////////////////////////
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

    function getReserveNormalizedIncome(address _reserveAddress) external view returns (uint256) {
        CoreLibrary.ReserveData memory reserve = s_reserve[_reserveAddress];
        return CoreLibrary.getNormalizedIncome(reserve);
    }

    function getReserveTotalBorrows(address _reserve) public view returns (uint256) {
        return CoreLibrary.getTotalBorrows(s_reserve[_reserve]);
    }

    function getReserveIsActive(address _reserve) external view returns (bool) {
        return s_reserve[_reserve].isActive;
    }

    function getReserveIsFreezed(address _reserve) external view returns (bool) {
        return s_reserve[_reserve].isFreezed;
    }
}
