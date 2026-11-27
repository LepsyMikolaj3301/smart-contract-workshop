// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @notice Puszka do głosowań (własny kontrakt testowy e2e).
/// @dev Waga głosu = saldo ETH głosującego; głosowanie zamyka owner.
contract PollBox {
    event OptionAdded(uint256 indexed id, string text);
    event Voted(address indexed voter, uint256 indexed optionId, uint256 weight);
    event Closed(uint256 at);

    string public name;
    string[] private _options;
    mapping(uint256 => uint256) private _votes; // optionId => suma ważności
    mapping(address => uint256) public votedFor; // voter => optionId + 1 (0 = nie głosował)
    bool public isClosed;
    address public owner;

    constructor(string memory _name) {
        name = _name;
        owner = msg.sender;
    }

    modifier onlyOwner() {
        require(msg.sender == owner, "Tylko owner");
        _;
    }

    modifier whileOpen() {
        require(!isClosed, unicode"Głosowanie zamknięte");
        _;
    }

    function addOption(string calldata text) external onlyOwner whileOpen {
        require(bytes(text).length > 0, "Pusta opcja");
        uint256 id = _options.length;
        _options.push(text);
        emit OptionAdded(id, text);
    }

    function optionCount() external view returns (uint256) {
        return _options.length;
    }

    function option(uint256 id) external view returns (string memory) {
        return _options[id];
    }

    /// @notice Głos ważony saldem ETH głosującego (saldo 0 => waga 1).
    function vote(uint256 optionId) external whileOpen {
        require(optionId < _options.length, "Brak takiej opcji");
        require(votedFor[msg.sender] == 0, unicode"Już głosowałeś");
        uint256 weight = address(msg.sender).balance;
        if (weight == 0) weight = 1;
        _votes[optionId] += weight;
        votedFor[msg.sender] = optionId + 1;
        emit Voted(msg.sender, optionId, weight);
    }

    function tally(uint256 optionId) external view returns (uint256) {
        return _votes[optionId];
    }

    function close() external onlyOwner {
        require(!isClosed, unicode"Już zamknięte");
        isClosed = true;
        emit Closed(block.timestamp);
    }

    /// @notice Zwycięzca = opcja z największą sumą ważności (pierwsza przy remisie).
    function winner() external view returns (uint256) {
        uint256 best = type(uint256).max;
        uint256 bestVotes;
        for (uint256 i = 0; i < _options.length; i++) {
            uint256 v = _votes[i];
            if (i == 0 || v > bestVotes) {
                best = i;
                bestVotes = v;
            }
        }
        return best;
    }
}
