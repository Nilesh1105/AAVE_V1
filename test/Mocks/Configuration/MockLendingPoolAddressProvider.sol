// SPDX-License-Identifier: MIT

pragma solidity ^0.8.20;

contract MockLendingPoolAddressProvider {
    address public i_lendingPoolCore;
    address public i_lendingPool;

    function setLendingPoolCore(address _lendingPoolCore) public {
        i_lendingPoolCore = _lendingPoolCore;
    }

    function setLendingPool(address _lendingPool) public {
        i_lendingPool = _lendingPool;
    }

    function getLendingPoolCore() public view returns (address) {
        return i_lendingPoolCore;
    }

    function getLendingPool() public view returns (address) {
        return i_lendingPool;
    }
}
