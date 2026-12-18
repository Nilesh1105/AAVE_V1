// SPDX-License-Identifier: MIT

pragma solidity ^0.8.20;

import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";
import {AddressStorage} from "./AddressStorage.sol";

contract LendingPoolAddressProvider is Ownable, AddressStorage {
    ////////////////////////////////////////
    //State Variables                     //
    ////////////////////////////////////////
    bytes32 private constant LENDING_POOL_CORE = "LENDING_POOL_CORE";
    bytes32 private constant LENDING_POOL = "LENDING_POOL";

    ////////////////////////////////////////
    //Events                              //
    ////////////////////////////////////////
    event LendingPoolCoreUpdated(address indexed newAddress);
    event LendingPoolUpdated(address indexed lendingPool);

    ////////////////////////////////////////
    //Functions                           //
    ////////////////////////////////////////
    constructor(address _owner) Ownable(_owner) {}

    ////////////////////////////////////////
    //External Functions                  //
    ////////////////////////////////////////
    function setLendingPoolCore(address _lendingPoolCore) external onlyOwner {
        _setAddress(LENDING_POOL_CORE, _lendingPoolCore);
        emit LendingPoolCoreUpdated(_lendingPoolCore);
    }

    function setLendingPool(address _lendingPool) external onlyOwner {
        _setAddress(LENDING_POOL, _lendingPool);
        emit LendingPoolUpdated(_lendingPool);
    }

    /////////////////////////////////////////////
    //External & Public - View & Pure Functions//
    /////////////////////////////////////////////
    function getLendingPoolCore() external view returns (address) {
        return getAddress(LENDING_POOL_CORE);
    }

    function getLendingPool() external view returns (address) {
        return getAddress(LENDING_POOL);
    }

    function getLendingPoolConfiguration() external view returns (address) {}
}
