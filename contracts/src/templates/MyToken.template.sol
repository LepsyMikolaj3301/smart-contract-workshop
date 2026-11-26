// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {ERC20} from "../lib/ERC20.sol";

contract MyToken is ERC20 {
    // TODO 1: przekaż do ERC20 nazwę i symbol (konstruktor poniżej już je przyjmuje jako argumenty)
    constructor(string memory name_, string memory symbol_, uint256 initialSupply) ERC20(name_, symbol_) {
        // TODO 2: wymintuj initialSupply * 10 ** decimals na adres twórcy (msg.sender)
        //         podpowiedź: _mint(adres, ilość);
    }
}
