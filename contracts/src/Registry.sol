// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @notice Rejestr kontraktów uczestników (krok 3: wymiana). Pole `guestbook` przyjmuje adres dowolnego kontraktu.
contract Registry {
    struct Participant {
        string name;
        address addr;
        address guestbook;
        uint256 registeredAt;
    }

    Participant[] public participants;
    mapping(address => bool) public isRegistered;

    event Registered(address indexed addr, string name, address guestbook);

    function register(string calldata _name, address _guestbook) external {
        require(!isRegistered[msg.sender], unicode"Już zarejestrowano");
        require(bytes(_name).length > 0, "Pusta nazwa");
        participants.push(
            Participant({name: _name, addr: msg.sender, guestbook: _guestbook, registeredAt: block.timestamp})
        );
        isRegistered[msg.sender] = true;
        emit Registered(msg.sender, _name, _guestbook);
    }

    function count() external view returns (uint256) {
        return participants.length;
    }

    function getParticipant(uint256 index) external view returns (string memory name, address addr, address guestbook) {
        Participant storage p = participants[index];
        return (p.name, p.addr, p.guestbook);
    }
}
