// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

// Rozwiązanie szablonu contracts/src/templates/Guestbook.template.sol (krok 1, robiony razem).
// Do wklejenia w mine/Guestbook.sol. Numery TODO jak w szablonie.
contract Guestbook {
    struct Entry {
        address signer;
        string message;
        uint256 tip;
        uint256 timestamp;
    }

    address public owner;
    Entry[] public entries;
    mapping(address => bool) public hasSigned;

    event Signed(address indexed signer, string message, uint256 tip);

    constructor() {
        owner = msg.sender; // TODO 1
    }

    function sign(string calldata _message) external payable {
        entries.push(Entry(msg.sender, _message, msg.value, block.timestamp)); // TODO 2
        hasSigned[msg.sender] = true; // TODO 3
        emit Signed(msg.sender, _message, msg.value); // TODO 4
    }

    function count() external view returns (uint256) {
        return entries.length; // TODO 5
    }

    function withdraw() external {
        require(msg.sender == owner, unicode"Nie jesteś właścicielem"); // TODO 6
        (bool ok, ) = owner.call{value: address(this).balance}("");
        require(ok);
    }
}
