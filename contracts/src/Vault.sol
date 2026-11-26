// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @notice Sejf: multisig (M-of-N) + timelock (Zad. 5).
contract Vault {
    struct WithdrawRequest {
        address to;
        uint256 amount;
        uint256 createdAt;
        uint256 approvals;
        bool executed;
    }

    address[] public owners;
    uint256 public requiredApprovals;
    uint256 public withdrawDelay;

    uint256 public requestCount;
    mapping(uint256 => WithdrawRequest) public requests;
    mapping(uint256 => mapping(address => bool)) public approved;
    mapping(address => bool) public isOwner;

    event Deposited(address indexed from, uint256 amount);
    event WithdrawRequested(uint256 indexed id, address to, uint256 amount);
    event Approved(uint256 indexed id, address indexed approver);
    event Executed(uint256 indexed id);

    modifier onlyOwner() {
        require(isOwner[msg.sender], unicode"Nie jesteś jednym z właścicieli");
        _;
    }

    constructor(address[] memory _owners, uint256 _requiredApprovals, uint256 _withdrawDelay) {
        require(_requiredApprovals > 0 && _owners.length >= _requiredApprovals, unicode"Nieprawidłowa liczba wymaganych zatwierdzeń");
        for (uint256 i = 0; i < _owners.length; i++) {
            require(!isOwner[_owners[i]], unicode"Zduplikowany właściciel");
            isOwner[_owners[i]] = true;
        }
        owners = _owners;
        requiredApprovals = _requiredApprovals;
        withdrawDelay = _withdrawDelay;
    }

    receive() external payable {
        emit Deposited(msg.sender, msg.value);
    }

    function requestWithdraw(address _to, uint256 _amount) external onlyOwner returns (uint256 id) {
        id = requestCount++;
        requests[id] = WithdrawRequest({
            to: _to, amount: _amount, createdAt: block.timestamp, approvals: 0, executed: false
        });
        emit WithdrawRequested(id, _to, _amount);
    }

    function approve(uint256 _id) external onlyOwner {
        require(_id < requestCount, unicode"Brak takiego żądania");
        WithdrawRequest storage r = requests[_id];
        require(!r.executed, unicode"Już wykonano");
        require(!approved[_id][msg.sender], unicode"Już zatwierdzono");
        approved[_id][msg.sender] = true;
        r.approvals++;
        emit Approved(_id, msg.sender);
    }

    function execute(uint256 _id) external onlyOwner {
        require(_id < requestCount, unicode"Brak takiego żądania");
        WithdrawRequest storage r = requests[_id];
        require(!r.executed, unicode"Już wykonano");
        require(r.approvals >= requiredApprovals, unicode"Za mało zatwierdzeń");
        require(block.timestamp >= r.createdAt + withdrawDelay, unicode"Zbyt wcześnie");
        r.executed = true;
        (bool ok,) = r.to.call{value: r.amount}("");
        require(ok, unicode"Przelew nie powiódł się");
        emit Executed(_id);
    }

    function balance() external view returns (uint256) {
        return address(this).balance;
    }

    function ownersCount() external view returns (uint256) {
        return owners.length;
    }
}
