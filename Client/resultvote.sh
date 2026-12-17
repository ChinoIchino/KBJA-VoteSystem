readonly RV_FIFO_PATH=("/tmp/.KBJA_Client_FIFO_GetMessage.fifo")

resultvote(){
    local possibleId=$1

    ./ServerClient/Client "2" "$possibleId" "r" "ra" "_" &
    local answerFile=$(cat "$RV_FIFO_PATH")
    wait "$!"

    ./ServerClient/Client "2" "$possibleId" "r" "rl" "_" &
    local logFile=$(cat "$RV_FIFO_PATH")
    wait "$!"

    if [[ "$logFile" == "NULL" ]]; then
        echo -e "ERROR: Vote unavailable. The vote id[$idOfVote] log file wasn't found.\n"
        return
    fi
    if [[ "$answerFile" == "NULL" ]]; then
        echo -e "ERROR: Vote unavailable. The vote id[$idOfVote] answer file wasn't found.\n"
        return
    fi

        mapfile -t logFileSegmented <<< "$logFile"
        local sizeOfLogFileArray="${#logFileSegmented[@]}"

        local answerNumber=0
        local questionNumber=0
        local cursor=0
        while (( $cursor < $sizeOfLogFileArray )); do
            currLine=$(echo "${logFileSegmented[$cursor]}")
            if echo "$currLine" | grep -Eq '.*nq\[.*'; then
                answerNumber=0
                local question=$(echo "$currLine" | sed -n 's/.*Question:\(.*\) \/ Have multiple choice:.*/\1/p')
                questionNumber=$((questionNumber + 1))
                echo ""
                echo "Question $questionNumber :"
                echo "$question"
            elif echo "$currLine" | grep -Eq '.*na\[.*'; then
                local answer=$(echo "$currLine" | sed -n 's/.*Answer:\(.*\)]/\1/p')
                answerNumber=$((answerNumber + 1))
                echo "$answer"
                showHistogram "$((questionNumber - 1))" "$answerNumber" "$answerFile"
            fi
            cursor=$((cursor + 1))
        done
        echo ""
}


showHistogram(){
    local questionNumber=$1
    local answerNumber=$2
    local answerFile=$3
    local cursor=0
    local counter=0

    mapfile -t answerFileSegmented <<< "$answerFile"
    sizeOfAnswerFileArray="${#answerFileSegmented[@]}"
    while (( $cursor < $sizeOfAnswerFileArray )); do
            currLine=$(echo "${answerFileSegmented[$cursor]}")
            if [[ "$currLine" =~ ^asw\[$questionNumber\;$answerNumber\]$ ]]; then
                counter=$((counter + 1))
            fi
            cursor=$((cursor + 1))
    done

    numberOfChar=$((counter * 5))
    local i=0
    local peak=""
    for ((i=0; i<numberOfChar; i++)); do
        peak+="="
    done

    echo "$peak ($counter)"
}