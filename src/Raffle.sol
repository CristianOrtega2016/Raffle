// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import { VRFV2PlusClient } from "@chainlink/contracts/src/v0.8/vrf/dev/libraries/VRFV2PlusClient.sol";
import { VRFConsumerBaseV2Plus } from "@chainlink/contracts/src/v0.8/vrf/dev/VRFConsumerBaseV2Plus.sol";
/**
 * @title A example Raffle contract
 * @author Cristian Ortega
 * @notice This contract is for creating a sample raffle
 * @dev Implements Chainlink VRFv2.5
 */

abstract contract Raffle is VRFConsumerBaseV2Plus {
    /*Errors*/
    error Raffle__SendMoreToEnterRaffle();

    uint256 private immutable i_entranceFee;
    // @dev The duration of the lottery in seconds
    uint256 private immutable i_interval;
    address payable[] private s_players;
    uint256 private s_lastTimeStamp;
    bytes32 private immutable i_keyHash;
    uint64 private immutable i_subscriptionId;
    uint16 private constant REQUEST_CONFIRMATIONS = 3;
    uint32 private immutable i_callbackGasLimit;
    uint32 private immutable i_numWords;


    /* Events */
    event RaffleEnter(address indexed player);

    constructor(uint256 entranceFee , uint256 interval, address vrfCoordinator, bytes32 gasLane,
     uint64 subscriptionId, uint32 callbackGasLimit, uint32 numWords) VRFConsumerBaseV2Plus(vrfCoordinator) {
        i_entranceFee = entranceFee;
        i_interval = interval;
        s_lastTimeStamp = block.timestamp;
        i_keyHash = gasLane;
        i_subscriptionId = subscriptionId;
        i_callbackGasLimit = callbackGasLimit;
        i_numWords = numWords;
    }
    
    function enterRaffle() external payable {
        //require(msg.value >= i_entranceFee, "Not enough ETH to enter the raffle");
        // require(msg.value >= i_entranceFee, Send);
        if(msg.value < i_entranceFee) {
            revert Raffle__SendMoreToEnterRaffle();
        }
        s_players.push(payable(msg.sender));
        // 1. Makes migration easier
        // 2. Makes front end easier "indexing"

        emit RaffleEnter(msg.sender);

    }

    /**1. Get a random number
     * 2. Use random number to pick a winner
     * 3. Be automatically called
     */
    function pickWinner() external{
        // check to see if enough time has passed
        if((block.timestamp - s_lastTimeStamp) < i_interval){
            revert();
        }
        // Get a random number from Chainlink VRF 2.5
        // 1. Request RNG
        VRFV2PlusClient.RandomWordsRequest memory request = 
           VRFV2PlusClient.RandomWordsRequest({
                keyHash: i_keyHash,
                subId: i_subscriptionId,
                requestConfirmations: REQUEST_CONFIRMATIONS,
                callbackGasLimit: i_callbackGasLimit,
                numWords: i_numWords,
                extraArgs: VRFV2PlusClient._argsToBytes(
                    // Set nativePayment to true, so we don't have to fund the contract with LINK
                    VRFV2PlusClient.ExtraArgsV1({
                        nativePayment: false
                    }) 
                )
                
            });
            uint256 requestId = s_vrfCoordinator.requestRandomWords(request);
        // 2. Get RNG

    }
    function fulfillRandomWords(uint256 requestId, uint256[] calldata randomWords) internal override {
        // 3. Use RNG to pick a winner
        uint256 indexOfWinner = randomWords[0] % s_players.length;
        address payable recentWinner = s_players[indexOfWinner];
        // 4. Transfer the money to the winner
        (bool success, ) = recentWinner.call{value: address(this).balance}("");
        require(success, "Transfer failed");
        // 5. Reset the lottery for the next round
        s_players = new address payable[](0);
        s_lastTimeStamp = block.timestamp;
    }

    /**
     * Getter functions
     */

    function getEntranceFee() external view returns (uint256) {
        return i_entranceFee;
    }


}