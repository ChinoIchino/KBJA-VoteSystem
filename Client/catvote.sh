readonly CT_FIFO_PATH=("/tmp/.KBJA_Client_FIFO_GetMessage.fifo")

catvote(){
    local possibleId=$1
    
    ./ServerClient/Client "2" "$possibleId" "r" "rl" "_" &
    logFile=$(cat "$CT_FIFO_PATH")
    wait "$!"

    if [[ "$logFile" == "NULL" ]]; then
        echo -e "ERROR: Vote unavailable. The vote id[$idOfVote], log file wasn't found.\n"
    else
        mapfile -t logFileSegmented <<< "$logFile"
        sizeOfFileArray="${#logFileSegmented[@]}"
        questionNumber=0
        cursor=0
        type="0"
        while (( $cursor < $sizeOfFileArray )); do
            currLine=$(echo "${logFileSegmented[$cursor]}")
            if echo "$currLine" | grep -Eq '.*nq\[.*'; then
                type="0"
                question=$(echo "$currLine" | sed -n 's/.*Question:\(.*\) \/ Have multiple choice:.*/\1/p')
                #.*Question ignore tout ce qu'il y a avant 
                #\(.*\) recup le contenu demandé
                #\/ Have multiple choice: marque la fin du cpntenu à recup
                #\1 pour print uniquement le contenu recup
                questionNumber=$((questionNumber + 1))
                echo ""
                echo "Question $questionNumber :"
                echo "$question"
            elif echo "$currLine" | grep -Eq '.*na\[.*'; then
                if [ "$type" == "0" ]; then
                    echo "Answers :"
                fi
                type="1"
                answer=$(echo "$currLine" | sed -n 's/.*Answer:\(.*\)]/\1/p')
                echo "$answer"
            fi
            cursor=$((cursor + 1))
        done
        echo ""
    fi
}