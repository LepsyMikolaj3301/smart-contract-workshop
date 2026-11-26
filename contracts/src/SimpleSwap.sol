// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {IERC20} from "./lib/IERC20.sol";

/// @notice Atomowa wymiana dwóch ERC-20 bez pośrednika (bonus).
contract SimpleSwap {
    struct Offer {
        address creator;
        address tokenOffered;
        uint256 amountOffered;
        address tokenWanted;
        uint256 amountWanted;
        bool filled;
        bool cancelled;
    }

    Offer[] public offers;

    event OfferCreated(
        uint256 indexed id,
        address indexed creator,
        address tokenOffered,
        uint256 amountOffered,
        address tokenWanted,
        uint256 amountWanted
    );
    event OfferFilled(uint256 indexed id, address indexed filler);
    event OfferCancelled(uint256 indexed id);

    /// @notice "Dam X tokenów A, chcę Y tokenów B". Wymaga wcześniejszego approve() na tym kontrakcie.
    function createOffer(address _tokenOffered, uint256 _amountOffered, address _tokenWanted, uint256 _amountWanted)
        external
        returns (uint256 id)
    {
        require(_amountOffered > 0 && _amountWanted > 0, "Kwota zerowa");
        _safeTransferFrom(_tokenOffered, msg.sender, address(this), _amountOffered);
        id = offers.length;
        offers.push(
            Offer({
                creator: msg.sender,
                tokenOffered: _tokenOffered,
                amountOffered: _amountOffered,
                tokenWanted: _tokenWanted,
                amountWanted: _amountWanted,
                filled: false,
                cancelled: false
            })
        );
        emit OfferCreated(id, msg.sender, _tokenOffered, _amountOffered, _tokenWanted, _amountWanted);
    }

    /// @notice Wysyłasz żądane tokeny twórcy, dostajesz oferowane. Wymaga approve() na tokenWanted.
    function fillOffer(uint256 _id) external {
        require(_id < offers.length, "Brak takiej oferty");
        Offer storage o = offers[_id];
        require(!o.filled && !o.cancelled, unicode"Oferta niedostępna");
        o.filled = true; // efekty przed interakcjami
        _safeTransferFrom(o.tokenWanted, msg.sender, o.creator, o.amountWanted);
        _safeTransfer(o.tokenOffered, msg.sender, o.amountOffered);
        emit OfferFilled(_id, msg.sender);
    }

    function cancelOffer(uint256 _id) external {
        require(_id < offers.length, "Brak takiej oferty");
        Offer storage o = offers[_id];
        require(msg.sender == o.creator, unicode"Nie jesteś twórcą oferty");
        require(!o.filled && !o.cancelled, unicode"Nie można anulować");
        o.cancelled = true;
        _safeTransfer(o.tokenOffered, o.creator, o.amountOffered);
        emit OfferCancelled(_id);
    }

    function offerCount() external view returns (uint256) {
        return offers.length;
    }

    function _safeTransfer(address token, address to, uint256 amount) private {
        (bool ok, bytes memory ret) = token.call(abi.encodeCall(IERC20.transfer, (to, amount)));
        require(ok && (ret.length == 0 || abi.decode(ret, (bool))), unicode"Przelew tokena nie powiódł się");
    }

    function _safeTransferFrom(address token, address from, address to, uint256 amount) private {
        (bool ok, bytes memory ret) = token.call(abi.encodeCall(IERC20.transferFrom, (from, to, amount)));
        require(ok && (ret.length == 0 || abi.decode(ret, (bool))), unicode"Przelew tokena (transferFrom) nie powiódł się");
    }
}
