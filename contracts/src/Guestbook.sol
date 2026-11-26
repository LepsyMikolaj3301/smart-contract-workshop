// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @notice Księga gości z opcjonalnymi napiwkami (ETH). Wersja referencyjna Zad. 1 i 3.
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
        owner = msg.sender;
    }

    function sign(string calldata _message) external payable {
        entries.push(Entry({signer: msg.sender, message: _message, tip: msg.value, timestamp: block.timestamp}));
        hasSigned[msg.sender] = true;
        emit Signed(msg.sender, _message, msg.value);
    }

    function count() external view returns (uint256) {
        return entries.length;
    }

    function getEntry(uint256 index)
        external
        view
        returns (address signer, string memory message, uint256 tip, uint256 timestamp)
    {
        Entry storage e = entries[index];
        return (e.signer, e.message, e.tip, e.timestamp);
    }

    function withdraw() external {
        require(msg.sender == owner, unicode"Nie jesteś właścicielem");
        (bool ok,) = owner.call{value: address(this).balance}("");
        require(ok, unicode"Przelew nie powiódł się");
    }
}
