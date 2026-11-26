// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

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
        // TODO 1: zapisz adres twórcy kontraktu (msg.sender) jako owner
    }

    function sign(string calldata _message) external payable {
        // TODO 2: dodaj nowy Entry do tablicy entries (signer, message, tip = msg.value, timestamp = block.timestamp)
        // TODO 3: ustaw hasSigned[msg.sender] = true
        // TODO 4: wyemituj event Signed(msg.sender, _message, msg.value)
    }

    function count() external view returns (uint256) {
        // TODO 5: zwróć liczbę wpisów
        return 0;
    }

    function withdraw() external {
        // TODO 6: require(msg.sender == owner, unicode"Nie jesteś właścicielem");
        //         następnie wyślij całe saldo kontraktu (address(this).balance) do ownera
        //         podpowiedź: (bool ok, ) = owner.call{value: ...}(""); require(ok);
    }
}
