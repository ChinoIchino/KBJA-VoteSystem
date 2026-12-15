#!/bin/bash

readonly FIFO_PATH=("/tmp/.KBJA_Client_FIFO_GetMessage.fifo")
readonly ANSWER_FILE=("/tmp/.KBJA_Answers.txt")


# If the user quit abruptly inside the answer environment, it send him back to the main one
repSafeExit(){
    echo -e "\nDETECTED NON-SAFE EXIT\nAll responses given won't be saved\n"
    logFileSegmented+=("$(date) $HOSTNAME : Quit abruptly, his answers weren't saved")

    ./ServerClient/Client "2" "$idOfVote" "w" "nl" "$(printf '%s\n' "${logFileSegmented[@]}")"
}

# Append a new vote
repVoteEnv(){
    trap 'repSafeExit; return' INT TERM

    # There isn't any verification for what is given into the idOfVote
    # Because it SHOULDN'T BE anything else than a int
    local idOfVote="$1"

    local offset="$2"

    ./ServerClient/Client "2" "$idOfVote" "r" "rq" "_" &
    questionFile=$(cat "$FIFO_PATH")
    wait "$!"

    ./ServerClient/Client "2" "$idOfVote" "r" "rl" "_" &
    logFile=$(cat "$FIFO_PATH")
    wait "$!"

    mapfile -t logFileSegmented <<< "$logFile"

    if [[ "$offset" == "" ]]; then
        logFileSegmented+=("$(date) $HOSTNAME : Started answering the vote")
        # echo "$(date) $HOSTNAME : Started answering the vote" >> $logFile
    else
        logFileSegmented+=("$(date) $HOSTNAME : Started modifying his answers")
        # echo "$(date) $HOSTNAME : Started modifying his answers" >> $logFile
    fi

    # Save the Questions.txt content inside a array
    readarray -t fileArray <<< "$questionFile"
    sizeOfFileArray="${#fileArray[@]}"
    cursor=0

    echo -e "\n------ Entering KBJA-rep Environment ------"

    answersArray=()
    answersArrayCursor=0
    while (( $cursor < $sizeOfFileArray )); do
        if [[ $forceQuit == true ]]; then
            return;
        fi

        # Get the question line
        currLine=$(echo "${fileArray[$cursor]}" | awk -F '[' '{print $2}' | awk -F ']' '{print $1}')

        # Get the attributs of the question
        isMultChoice=$(echo "$currLine" | awk -F ';' '{print $3}')
        currIndex=$(echo "$currLine" | awk -F ';' '{print $1}')
        currText=$(echo "$currLine" | awk -F ';' '{print $2}')

        # Update the oldIndex
        oldIndex=$((currIndex))

        if (( isMultChoice == 1 )); then
            echo -e "\n$currText (Might have multiple answers):"
        else
            echo -e "\n$currText"
        fi

        cursor=$((cursor + 1))
        answerNumber=1

        while (( $cursor < $sizeOfFileArray )); do
            nextPrefix=$(echo "${fileArray[$cursor]}" | awk -F '[' '{print $1}')
            if [[ "$nextPrefix" != "na" ]]; then
                break;
            fi

            currLine=$(echo "${fileArray[$cursor]}" | awk -F '[' '{print $2}' | awk -F ']' '{print $1}')
            currAnswer=$(echo "$currLine" | awk -F ';' '{print $2}')

            echo "$answerNumber: $currAnswer"

            answerNumber=$((answerNumber + 1))
            cursor=$((cursor + 1))
        done
        
        read -p "KBJA-asw> Answer: " input
        
        # Verify if the current response is conform
        if [[ $isMultChoice == 1 ]]; then
            mapfile -t segmentedResponses < <(echo "$input" | awk -F ' ' '{for(i=1; i<=NF; i++) print $i}')
            newChoices=()

            # Goes by every responses given for the question
            for currInput in "${segmentedResponses[@]}"; do
                # echo "CurrInput : $currInput"
                validAnswer=true

                # Verify if the current answer is a number and the number is a valid answer
                if [[ $currInput =~ ^[0-9]+$ ]] && (( $currInput > 0 && $currInput < $answerNumber )); then
                    # Verify if the answer was not already stored
                    for currItem in "${newChoices[@]}"; do
                        if [[ "$currItem" == "$currInput" ]]; then
                            validAnswer=$((false))
                            break
                        fi
                    done
                else
                    validAnswer=$((false))
                fi


                # If its a new valid answer it goes into the answers
                if [[ $validAnswer == true ]]; then
                    newChoices+=("$currInput")
                fi
            done

            # If there is at least one valid choice
            if [[ "${#newChoices[@]}" -ge 1 ]]; then
                # Save all the answers into the "asw[questionId;<All the answers>]" format
                answersArray[answersArrayCursor]=$(echo "asw[$oldIndex;")
                for chosenItem in "${newChoices[@]}"; do
                    answersArray[answersArrayCursor]+=$(echo "$chosenItem ")
                done
                answersArray[answersArrayCursor]+="]"

                answersArrayCursor=$((answersArrayCursor + 1))
            else
                echo "It isn't a correct answer! Please use spaces between multiple answers"

                # Goes back to the un-answered question
                answerNumber=$((answerNumber - 1))
                cursor=$((cursor - 1 - $answerNumber))
            fi
        else
            if [[ $input =~ ^[0-9]+$ ]] && (( input > 0 && input < $answerNumber )); then
                answersArray[answersArrayCursor]=$(echo "asw[$oldIndex;$input]")
                answersArrayCursor=$((answersArrayCursor + 1))
            else
                echo "It isn't a correct answer!"

                # Goes back to the un-answered question
                answerNumber=$((answerNumber - 1))
                cursor=$((cursor - 1 - $answerNumber))
            fi
        fi
    done

    logFileSegmented+=("$(date) $HOSTNAME : Finished answering all the questions")
    
    # If a offset wasn't given, then its the first time the user is answering to the vote
    if [[ "$offset" == "" ]]; then
        mapfile -t answersToAdd <<< "newasw[$HOSTNAME]"
        # answersToAdd+=("newasw[$HOSTNAME]")
        for index in $(seq 0 $((answersArrayCursor - 1))); do
            answersToAdd+=("${answersArray[$index]}")
        done

        ./ServerClient/Client "3" "$idOfVote" "w" "na" "$(printf '%s\n' "${answersToAdd[@]}")" "-1"
    else
        ./ServerClient/Client "3" "$idOfVote" "w" "na" "$(printf '%s\n' "${answersArray[@]}")" "$offset"
    fi

    echo -e "All the question have been answered\n------ Exited successfully from KBJA-asw environment ------\n"

}

# Verify if the user have already responded to the vote or no.
# Both possibility will call repVoteEnv() after verifying.
# If the user had already registered answers to the vote, the new responses will override the old ones.
repVoteEnvMod(){
    local idOfVote="$1"


    ./ServerClient/Client "2" "$idOfVote" "r" "rl" "_" &
    logFile=$(cat "$FIFO_PATH")
    wait "$!"
    
    mapfile -t logFileSegmented <<< "$logFile"
    sizeOfFileArray="${#logFileSegmented[@]}"
    cursor=0
    
    while (( $cursor < $sizeOfFileArray )); do
        currLine=$(echo "${logFileSegmented[$cursor]}")
        if echo "$currLine" | grep -Eq 'Expiration date:.*'; then
            expDate=$(echo "$currLine" | awk -F ' ' '{print $3}')
            break
        fi
        cursor=$((cursor + 1))
    done


    # Format used to compare both date
    currDateFormated=$(date +%Y%m%d)
    expDateFormated=$(awk -F '-' '{printf "%04d%02d%02d", $3, $2, $1}' <<< "$expDate")
    if (( 10#$currDateFormated > 10#$expDateFormated )); then
        echo -e "ERROR: Vote has expired. It was available until $expDate midnight.\n"
        return
    fi

    # Harvest the questions file
    ./ServerClient/Client "2" "$idOfVote" "r" "rq" "_" &
    questionFile=$(cat "$FIFO_PATH")
    wait "$!"

    # Harvest the answers file
    ./ServerClient/Client "2" "$idOfVote" "r" "ra" "_" &
    answersFile=$(cat "$FIFO_PATH")
    wait "$!"

    if [[ "$answersFile" == "NULL" ]]; then
        repVoteEnv "$idOfVote"
        return
    fi

    readarray -t fileArray <<< "$answersFile"
    sizeOfFileArray="${#fileArray[@]}"
    cursor=0

    while (( $cursor < $sizeOfFileArray )); do
        currLine=$(echo "${fileArray[$cursor]}" | awk -F '[' '{print $1}')
        if [[ "$currLine" == "newasw" ]]; then
            currUser=$(echo "${fileArray[$cursor]}" | awk -F '[' '{print $2}' | awk -F ']' '{print $1}')
            if [[ "$currUser" == "$HOSTNAME" ]]; then
                break
            fi
        fi
        cursor=$((cursor + 1))
    done

    if [[ "$cursor" == "$sizeOfFileArray" ]]; then
        repVoteEnv "$idOfVote"
    else
        echo "You have already answered this vote, the new answers will override the old ones."
        repVoteEnv "$idOfVote" "$cursor"
    fi
}
