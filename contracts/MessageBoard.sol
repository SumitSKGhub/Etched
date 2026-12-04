// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title MessageBoard
/// @notice Public on-chain board. Anyone can post a short message; anyone can read.
/// @dev Testnet learning project (Sepolia). Not audited, not for real funds.
contract MessageBoard {
    uint256 public constant MAX_LENGTH = 280;

    struct Message {
        address author;
        string text;
        uint256 timestamp;
    }

    Message[] private _messages;

    event MessagePosted(
        uint256 indexed id,
        address indexed author,
        string text,
        uint256 timestamp
    );

    error EmptyMessage();
    error MessageTooLong(uint256 length, uint256 max);

    /// @notice Write call: costs gas, needs a signed transaction.
    function postMessage(string calldata text) external {
        uint256 length = bytes(text).length;
        if (length == 0) revert EmptyMessage();
        if (length > MAX_LENGTH) revert MessageTooLong(length, MAX_LENGTH);

        uint256 id = _messages.length;
        _messages.push(Message(msg.sender, text, block.timestamp));

        emit MessagePosted(id, msg.sender, text, block.timestamp);
    }

    /// @notice Read call: free. How many messages exist.
    function messageCount() external view returns (uint256) {
        return _messages.length;
    }

    /// @notice Read call: free. A page of messages, oldest first.
    /// @param offset index of the first message to return
    /// @param limit  maximum number of messages to return
    function getMessages(uint256 offset, uint256 limit)
        external
        view
        returns (Message[] memory page)
    {
        uint256 total = _messages.length;
        if (offset >= total) return new Message[](0);

        uint256 end = offset + limit;
        if (end > total) end = total;

        page = new Message[](end - offset);
        for (uint256 i = offset; i < end; i++) {
            page[i - offset] = _messages[i];
        }
    }
}
