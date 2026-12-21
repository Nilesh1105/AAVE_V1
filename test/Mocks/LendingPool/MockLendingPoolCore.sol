// SPDX-License-Identifier: MIT

pragma solidity ^0.8.20;

contract MockLendingPoolCore {
    struct TestReserveData {
        uint256 normalizedIncome;
    }

    mapping(address reserve => TestReserveData reserveData) public s_reserve;

    function setReserveNormalizedIncome(address _reserve, uint256 _normalizedIncome) public {
        s_reserve[_reserve].normalizedIncome = _normalizedIncome;
    }

    function getReserveNormalizedIncome(address _reserve) external view returns (uint256) {
        return s_reserve[_reserve].normalizedIncome;
    }
}
