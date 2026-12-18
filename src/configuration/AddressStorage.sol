// SPDX-License-Identifier: MIT

pragma solidity ^0.8.20;

contract AddressStorage {
    ////////////////////////////////////////
    //Custom Errors                       //
    ////////////////////////////////////////
    error AddressStorage__AddressIsZero();

    ////////////////////////////////////////
    //State Variables                     //
    ////////////////////////////////////////
    mapping(bytes32 => address) private s_addresses;

    ////////////////////////////////////////
    //Internal Functions                  //
    ////////////////////////////////////////
    function _setAddress(bytes32 _key, address _address) internal {
        if (_address == address(0)) {
            revert AddressStorage__AddressIsZero();
        }

        s_addresses[_key] = _address;
    }

    /////////////////////////////////////////////
    //External & Public - View & Pure Functions//
    /////////////////////////////////////////////
    function getAddress(bytes32 _key) public view returns (address) {
        return s_addresses[_key];
    }
}
