#!/bin/bash

#TODO Verify if someone answered already the question. If yes, stop the modifications with a error message

readonly ED_FIFO_PATH=("/tmp/.KBJA_Client_FIFO_GetMessage.fifo")

RED='\033[0;31m'
YELLOW='\033[0;33m'
BLUE='\033[0;34m'
RESET='\033[0m'

printHelpEditVote(){
    echo -e "Possible commands:
        - ${RED}modq${RESET} ${YELLOW}[id of question]${RESET} ${BLUE}\"Are apples green ?\"${RESET} : Modify the question with the id given, the new question need to be between quotes
        - ${RED}moda${RESET} ${YELLOW}[id of question] [id of answer]${RESET} ${BLUE}\"Depend on the maturity\"${RESET} : Modify the answer to a question, the order of the answers are from top to bottom, the new answer need to be between quotes
        - ${RED}modexp${RESET} ${YELLOW}[New deadline in days]${RESET} : Change the expiration date to which other users can answer to this vote. It add the given ammount of days to today's date (WIP)
        - ${RED}rmq${RESET} ${YELLOW}[id of question]${RESET} : Remove the question with the given id
        - ${RED}rma${RESET} ${YELLOW}[id of question]${RESET} [id of answer] : Delete the answer to a question, the order of the answers are from top to bottom
        - ${RED}ls${RESET} : Display all informations about the questions and answers inside the current vote\n"
}

editSafeExit(){
    echo -e "\nDETECTED NON-SAFE EXIT\nAll edits made have NOT been saved\n"
    logFileSegmented+=("Quit abruptly, the edit environment at $(date)")

    ./ServerClient/Client "2" "$idOfVote" "w" "nl" "$(printf '%s\n' "${logFileSegmented[@]}")"
}

# Display all the question of the current vote, with a user friendly display
printQuestionsClean(){
    local sizeOfFileArray="${#questionFileSegmented[@]}"
    local cursor=0

    while (( $cursor < $sizeOfFileArray )); do
        currCommand=$(echo "${questionFileSegmented[$cursor]}" | awk -F '[' '{print $1}')
        currInfo=$(echo "${questionFileSegmented[$cursor]}" | awk -F '[' '{print $2}')
        if [[ "$currCommand" == "nq" ]]; then
            answerCounter=0
            
            idQuestion=$(echo "$currInfo" | awk -F ';' '{print $1}')
            questionName=$(echo "$currInfo" | awk -F ';' '{print $2}')
            isAMultChoice=$(echo "$currInfo" | awk -F ';' '{print $3}' | awk -F ']' '{print $1}')

            # If its not the first question, add a line break, for more digest display
            if [[ "$idQuestion" != "0" ]]; then
                echo ""
            fi
            
            if [[ "$isAMultChoice" == "1" ]]; then
                echo "IdQuestion[$idQuestion] '$questionName' // Is a multiple choice question"
            else
                echo "IdQuestion[$idQuestion] '$questionName'"
            fi
        elif [[ "$currCommand" == "na" ]]; then
            answerName=$(echo "$currInfo" | awk -F ';' '{print $2}' | awk -F ']' '{print $1}')
            
            echo "  IdAnswer[$answerCounter] '$answerName'"
            answerCounter=$((answerCounter + 1))
        fi

        cursor=$((cursor + 1))
    done
    echo ""
}

editVoteEnv(){
    local idOfVote="$1"
    trap 'editSafeExit; return' INT TERM


    ./ServerClient/Client "2" "$idOfVote" "r" "rl" "_" &
    
    logFile=$(cat "$ED_FIFO_PATH")
    wait "$!"

    ./ServerClient/Client "2" "$idOfVote" "r" "rq" "_" &
    
    questionFile=$(cat "$ED_FIFO_PATH")
    wait "$!"
    
    if [ "$questionFile" == "NULL" ]; then
        echo -e "ERROR: Question file wasn't able to be retreived on vote id=$idOfVote\n"
        return
    fi

    if [ "$logFile" == "NULL" ]; then
        echo -e "ERROR: Log file wasn't able to be retrieved on vote id=$idOfVote\n"
        return
    fi

    # Save the file content inside a array
    mapfile -t logFileSegmented <<< "$logFile"
    sizeOfFileArray="${#logFileSegmented[@]}"
    cursor=0

    while (( $cursor < $sizeOfFileArray )); do
        currItem=$(echo "${logFileSegmented[$cursor]})")
        if echo "$currItem" | grep -Eq 'Author.*'; then
            break
        fi
        cursor=$((cursor + 1))
    done

    # If the cursor is equal to the file size, then it didn't found the author
    if [[ "$cursor" == "$sizeOfFileArray" ]]; then
        echo -e "ERROR: The author informations weren't found. This vote seems broken, no one can modify it.\n" 
        return
    fi

    authorizedUser=$(echo "${logFileSegmented[$cursor]}" | awk -F '[' '{print $2}' | awk -F ';' '{print $1}')
    if [[ "$HOSTNAME" != "$authorizedUser" ]]; then
        echo -e "ERROR: You are not the author of this vote. You are not allowed to modify this vote.\n"
        return
    fi

    if [ -s $questionFolder/Answers.txt ]; then
        echo -e "ERROR: Someone have already answered this vote. It is not possible anymore to edit it.\n"
        return
    fi

    logFileSegmented+=("Author entered the edit environment at $(date)")

    # Prepare the mapfile for the question
    mapfile -t questionFileSegmented <<< "$questionFile"

    echo -e "\n------ Entering KBJA-edit Environment ------"

    while true; do
        read -p "KBJA-edit> " input
        command=$(echo "$input" | awk '{print $1}')

        if [ "$command" == "exit" ]; then
            logFileSegmented+=("Author quit the edit environment at $(date)")

            ./ServerClient/Client "2" "$idOfVote" "w" "nl" "$(printf '%s\n' "${logFileSegmented[@]}")"
            ./ServerClient/Client "2" "$idOfVote" "w" "nq" "$(printf '%s\n' "${questionFileSegmented[@]}")"

            echo -e "------ Exited successfully from KBJA-edit environment ------\n"
            break;
        elif [ "$command" == "help" ]; then
            printHelpEditVote
        elif [ "$command" == "ls" ]; then
            printQuestionsClean
        elif [ "$command" == "modq" ]; then
            validCommand=true

            if ! echo "$input" | grep -Eq 'modq[[:space:]][0-9]+[[:space:]]".*"'; then
                echo -e "ERROR: The command syntax isn't correct. Please use it like that : modq <id of question> \"The new question\"\n"
                validCommand=false
            fi

            idOfQuestion=$(echo "$input" | awk -F ' ' '{print $2}')

            if [[ $validCommand == true ]]; then
                newQuestion=$(echo "$input" | awk -F '"' '{print $2}')

                sizeOfFileArray="${#questionFileSegmented[@]}"
                cursor=0
                
                currAswIndex=-1

                validCommand=false

                # Goes to the question id given
                while (( $cursor < $sizeOfFileArray )); do
                    currLine=$(echo "${questionFileSegmented[$cursor]}" | awk -F '[' '{print $1}')
                    
                    # If its a question increment the question index
                    if [[ "$currLine" == "nq" ]]; then
                        currAswIndex=$((currAswIndex + 1))
                        # If the question index is equal to the given id, it break the while loop that search inside the file
                        if [[ "$currAswIndex" == "$idOfQuestion" ]]; then
                            validCommand=true
                            break
                        fi
                    fi

                    cursor=$((cursor + 1))
                done
            fi

            # If the question and answer id were found, modify the values at cursor
            if [[ $validCommand == true ]]; then
                questionFileSegmented[$cursor]=$(echo "${questionFileSegmented[$cursor]}" | awk -v newQuestion="$newQuestion" '{sub(/;.*;/, ";" newQuestion ";"); print;}')
                
                logFileSegmented+=("$(date) Modified a question with the command : modq $idOfQuestion \"$newQuestion\"")
            else
                echo -e "ERROR: The question id wasn't found, please enter a valid question id.\n"
            fi
        elif [ "$command" == "moda" ]; then
            validCommand=true

            if ! echo "$input" | grep -Eq 'moda[[:space:]][0-9]+[[:space:]][0-9]+[[:space:]]".*"'; then
                echo -e "ERROR: The command syntax isn't correct. Please use it like that : moda <id of question> <id of answer> \"The new answer\"\n"
                validCommand=false
            fi

            idOfQuestion=$(echo "$input" | awk -F ' ' '{print $2}')
            idOfAnswer=$(echo "$input" | awk -F ' ' '{print $3}')

            if [[ $validCommand == true ]]; then
                newAnswer=$(echo "$input" | awk -F '"' '{print $2}')

                sizeOfFileArray="${#questionFileSegmented[@]}"
                cursor=0
                
                currAswIndex=-1

                validCommand=false

                # Goes to the question id given
                while (( $cursor < $sizeOfFileArray )); do
                    currLine=$(echo "${questionFileSegmented[$cursor]}" | awk -F '[' '{print $1}')
                    
                    # If its a question increment the question index
                    if [[ "$currLine" == "nq" ]]; then
                        currAswIndex=$((currAswIndex + 1))
                        # If the question index is equal to the given id, it break the while loop that search inside the file
                        if [[ "$currAswIndex" == "$idOfQuestion" ]]; then
                            validCommand=true
                            break
                        fi
                    fi

                    cursor=$((cursor + 1))
                done

                if [[ $validCommand == true ]]; then
                    # Verify if the answer id don't leak into another question
                    for (( i=0; i<=$idOfAnswer; i++ ));do
                        currLine=$(echo "${questionFileSegmented[$((cursor + i + 1))]}" | awk -F '[' '{print $1}')

                        # If in the next indexes there is a question, then it has leaked
                        if [[ "$currLine" == "nq" ]]; then
                            echo -e "ERROR : The id of the answer have leaked into another question, please enter a valid answer id.\n"
                            validCommand=false
                            break
                        fi

                        if [[ "$i" == "$idOfAnswer" ]]; then
                            cursor=$((cursor + i + 1))
                        fi                    
                    done
                else
                    echo -e "ERROR: The question id wasn't found, please enter a valid question id.\n"
                fi

                # If the question and answer id were found, modify the values at cursor
                if [[ $validCommand == true ]]; then
                    questionFileSegmented[$cursor]=$(echo "${questionFileSegmented[$cursor]}" | awk -v newAsw="$newAnswer" '{sub(/;.*]/, ";" newAsw "]"); print;}')

                    logFileSegmented+=("$(date) Modified a answer with the command : moda $idOfQuestion $idOfAnswer \"$newAnswer\"")
                fi
            fi
        elif [ "$command" == "modexp" ]; then
            validCommand=true

            if ! echo "$input" | grep -Eq '^modexp[[:space:]][0-9]+$'; then
                validCommand=false
                echo -e "ERROR: The command syntax isn't correct. Please it like that: modexp <ammount of days from today>\n"
            fi

            if [[ "$validCommand" == "true" ]]; then
                ammDays=$(echo "$input" | awk -F ' ' '{print $2}')
                sizeOfFileArray="${#logFileSegmented[@]}"
                cursor=0

                while (( $cursor < $sizeOfFileArray )); do
                    currLine=$(echo "${logFileSegmented[$cursor]}")
                    if echo "$currLine" | grep -Eq 'Expiration date:.*'; then
                        break
                    fi
                    cursor=$((cursor + 1))
                done

                newExpirationDate=$(date +%d-%m-%Y -d "$(date) + $ammDays day")
                logFileSegmented[$cursor]=$(echo "Expiration date: $newExpirationDate")

                logFileSegmented+=("$(date) Modified the expiration date with the command : modexp $ammDays")
            fi
        elif [ "$command" == "rmq" ]; then
            validCommand=true

            idOfQuestion=$(echo "$input" | awk -F ' ' '{print $2}')

            if [[ ! "$idOfQuestion" =~ ^[0-9]+$ ]]; then
                echo -e "ERROR: The question id '$idOfQuestion' is not a valid value.\n"
                validCommand=false
            fi

            if [[ $validCommand == true ]]; then
                sizeOfFileArray="${#questionFileSegmented[@]}"
                cursor=0
                
                currAswIndex=-1

                validCommand=false

                # Goes to the question id given
                while (( $cursor < $sizeOfFileArray )); do
                    currLine=$(echo "${questionFileSegmented[$cursor]}" | awk -F '[' '{print $1}')
                    
                    # If its a question increment the question index
                    if [[ "$currLine" == "nq" ]]; then
                        currAswIndex=$((currAswIndex + 1))
                        # If the question index is equal to the given id, it break the while loop that search inside the file
                        if [[ "$currAswIndex" == "$idOfQuestion" ]]; then
                            validCommand=true
                            break
                        fi
                    fi

                    cursor=$((cursor + 1))
                done
            fi

            if [[ $validCommand == true ]]; then
                ammountOfAnswers=0
                tempCursor=$((cursor + 1))

                # Look at how much answer the question have
                while (( $tempCursor < $sizeOfFileArray )); do
                    currLine=$(echo "${questionFileSegmented[$tempCursor]}" | awk -F '[' '{print $1}')
                    
                    if [[ "$currLine" == "na" ]]; then
                        ammountOfAnswers=$((ammountOfAnswers + 1))
                    else
                        break
                    fi

                    tempCursor=$((tempCursor + 1))
                done

                # Moves all lines after the question to delete on top of it
                while (( "$cursor + $ammountOfAnswers" < $sizeOfFileArray )); do
                    nextIndex=$((cursor + ammountOfAnswers + 1))
                    questionFileSegmented[$cursor]="${questionFileSegmented[$nextIndex]}"

                    cursor=$((cursor + 1))
                done


                mapfile -t fileToFormat < <(printf '%s\n' "${questionFileSegmented[@]}")
                
                cursor=0
                currId=-1
                sizeOfFileArray="${#fileToFormat[@]}"
                # while (( $cursor < $sizeOfFileArray )); 
                while (( $cursor < $((sizeOfFileArray - ammountOfAnswers - 1)) )); do
                    currCommand=$(echo "${fileToFormat[$cursor]}" | awk -F '[' '{print $1}')

                    if [[ "$currCommand" == "nq" ]]; then
                        currId=$((currId + 1))
                        fileToFormat[$cursor]=$(echo "${fileToFormat[$cursor]}" | awk -v newId="$currId" '{sub(/\[[0-9]+;/, "[" newId ";"); print;}')
                    fi

                    cursor=$((cursor + 1))
                done
                # Delete the excess
                fileToFormat=("${fileToFormat[@]:0:$cursor}")
                # Override questionFileSegmented with the formated array
                questionFileSegmented=("${fileToFormat[@]}")

                logFileSegmented+=("$(date) Removed a question with the command : rmq $idOfQuestion")
            else
                echo -e "ERROR: The question id wasn't found, please enter a valid question id.\n"
            fi
        elif [ "$command" == "rma" ]; then
            validCommand=true

            idOfQuestion=$(echo "$input" | awk -F ' ' '{print $2}')
            idOfAnswer=$(echo "$input" | awk -F ' ' '{print $3}')

            if [[ ! "$idOfQuestion" =~ ^[0-9]+$ ]]; then
                echo -e "ERROR: The question id '$idOfQuestion' is not a valid value.\n"
                validCommand=false
            fi

            if [[ ! "$idOfAnswer" =~ ^[0-9]+$ && $validCommand == true ]]; then
                echo -e "ERROR: The answer id '$idOfAnswer' is not a valid value.\n"
                validCommand=false
            fi

            if [[ $validCommand == true ]]; then
                sizeOfFileArray="${#questionFileSegmented[@]}"
                cursor=0
                
                currAswIndex=-1

                validCommand=false

                # Goes to the question id given
                while (( $cursor < $sizeOfFileArray )); do
                    currLine=$(echo "${questionFileSegmented[$cursor]}" | awk -F '[' '{print $1}')
                    
                    # If its a question increment the question index
                    if [[ "$currLine" == "nq" ]]; then
                        currAswIndex=$((currAswIndex + 1))
                        # If the question index is equal to the given id, it break the while loop that search inside the file
                        if [[ "$currAswIndex" == "$idOfQuestion" ]]; then
                            validCommand=true
                            break
                        fi
                    fi

                    cursor=$((cursor + 1))
                done

                if [[ $validCommand == false ]]; then
                    echo -e "ERROR: The question id wasn't found, please enter a valid question id.\n"
                fi

                if [[ $validCommand == true ]]; then
                    # Verify if the answer id don't leak into another question
                    for (( i=0; i<=$idOfAnswer; i++ ));do
                        currLine=$(echo "${questionFileSegmented[$((cursor + i + 1))]}" | awk -F '[' '{print $1}')

                        # If in the next indexes there is a question, then it has leaked
                        if [[ "$currLine" == "nq" ]]; then
                            echo -e "ERROR : The id of the answer have leaked into another question, please enter a valid answer id.\n"
                            validCommand=false
                            break
                        fi

                        if [[ "$i" == "$idOfAnswer" ]]; then
                            cursor=$((cursor + i + 1))
                        fi                    
                    done
                fi

                # If the answer id didnt leak, delete the answer, and fix the file
                if [[ $validCommand == true ]]; then
                    deletedId=$cursor
                    lastValidId=$((${#questionFileSegmented[@]} - 1))
                
                    # Shift elements left to overwrite the deleted answer
                    shiftId=$deletedId
                    while (( shiftId < lastValidId )); do
                        questionFileSegmented[$shiftId]="${questionFileSegmented[$((shiftId + 1))]}"
                        shiftId=$((shiftId + 1))
                    done
                
                    # Remove the trailing duplicated element at the end of the array
                    questionFileSegmented=("${questionFileSegmented[@]:0:$lastValidId}")
                
                    # Update answer IDs for later na lines in this same question
                    scanId=$deletedId
                    while (( scanId < ${#questionFileSegmented[@]} )); do
                        currentCommand=$(echo "${questionFileSegmented[$scanId]}" | awk -F '[' '{print $1}')
                        if [[ "$currentCommand" == "nq" ]]; then
                            break
                        fi
                
                        if [[ "$currentCommand" == "na" ]]; then
                            currentAnswerId=$(echo "${questionFileSegmented[$scanId]}" | awk -F '[][]' '{print $2}' | awk -F ';' '{print $1}')
                            if (( currentAnswerId > idOfAnswer )); then
                                newAnsId=$((currentAnswerId - 1))
                                questionFileSegmented[$scanId]=$(echo "${questionFileSegmented[$scanId]}" | awk -v newId="$newAnsId" '{sub(/\[[0-9]+;/, "[" newId ";"); print}')
                            fi
                        fi
                
                        scanId=$((scanId + 1))
                    done

                    logFileSegmented+=("$(date) Removed a answer with the command : rma $idOfQuestion $idOfAnswer")
                fi
            fi
        else
            echo -e "ERROR : Command not found. Having trouble finding a command ? Try the 'help' command.\n"
        fi
    done
}