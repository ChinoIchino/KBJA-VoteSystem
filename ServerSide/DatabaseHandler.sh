#!/bin/bash

readonly FIFO_PATH=("/tmp/.KBJA_Server_Reader.fifo")

saveQuestionsToVote(){
    local voteId="$1"
    local contentToSave="$2"

    local votePath=$(echo "VoteDatabase/Vote-$voteId")
    if [ ! -e $votePath ]; then
        mkdir "$votePath"
    fi

    local questionPath=$(echo "$votePath/Questions.txt")
    if [ -e $questionPath ]; then
        rm $questionPath
    fi

    echo "$contentToSave">$questionPath
}
# Compared to the other save function, this one append into the answers file
# To avoid concurrency between threads, the file is read and overriden by the server, and not by KBJA
saveAnswersToVote(){
    local voteId="$1"
    local contentToSave="$2"

    # If the offset is -1, then its a new answer, else its the offset of the user who responded
    local offset="$3"

    local votePath=$(echo "VoteDatabase/Vote-$voteId")
    if [ ! -e $votePath ]; then
        echo "ERROR : Vote wasn't found with the id $voteId. Aborting modifications."
        return
    fi

    local answersPath=$(echo "$votePath/Answers.txt")
    if [ ! -e $answersPath ]; then
        touch $answersPath
    fi

    mapfile -t answersFileSegmented < "$answersPath"
    mapfile -t answersToAppend < <(printf '%s\n' "$contentToSave")

    # If its new answers
    if [[ "$offset" == "-1" ]]; then
        answersFileSegmented+=("${answersToAppend[@]}")
    # If its a answers modification
    else
        local cursor=0
        local limit=$((offset + ${#answersToAppend[@]}))
        for i in $(seq $((offset + 1)) $limit); do
            answersFileSegmented[$i]=${answersToAppend[$cursor]}
            cursor=$((cursor + 1))
        done
    fi

    printf '%s\n' "${answersFileSegmented[@]}" > "$answersPath"
}
saveLogToVote(){
    local voteId="$1"
    local contentToSave="$2"

    local votePath=$(echo "VoteDatabase/Vote-$voteId")
    if [ ! -e $votePath ]; then
        mkdir "$votePath"
    fi

    local logPath=$(echo "$votePath/Info.txt")
    if [ -e $logPath ]; then
        rm $logPath
    fi
    echo "$contentToSave">$logPath
}

readQuestionsFile(){
    local voteId="$1"
    local filePath=$(echo "VoteDatabase/Vote-$voteId/Questions.txt")

    if [ -e $filePath ]; then
        cat "$filePath" > "$FIFO_PATH"
    else
        echo "WARNING DatabaseHandler : Questions file wasn't able to be read, on vote id $voteId. About to return NULL to the user."
        echo "NULL" > "$FIFO_PATH"
    fi
}

readAnswersFile(){
    local voteId="$1"
    local filePath=$(echo "VoteDatabase/Vote-$voteId/Answers.txt")

    if [ -e $filePath ]; then
        cat "$filePath" > "$FIFO_PATH"
    else
        echo "WARNING DatabaseHandler : Answers file wasn't able to be read, on vote id $voteId. About to return NULL to the user."
        echo "NULL" > "$FIFO_PATH"
    fi
}

readLogFile(){
    local voteId="$1"
    local filePath=$(echo "VoteDatabase/Vote-$voteId/Info.txt")

    if [ -e $filePath ]; then
        cat "$filePath" > "$FIFO_PATH"
    else
        echo "WARNING DatabaseHandler : Log file wasn't able to be read, on vote id $voteId. About to return NULL to the user."
        echo "NULL" > "$FIFO_PATH"
    fi
}

deleteVote(){
    local voteId="$1"
    local asker="$2"

    local folderPath=$(echo "VoteDatabase/Vote-$voteId")

    local logFile=$(echo "$folderPath/Info.txt")
    
    mapfile -t logFileSegmented <<< "$(cat $logFile)"
    sizeOfFileArray="${#logFileSegmented[@]}"
    cursor=0

    while (( $cursor < $sizeOfFileArray )); do
        currItem=$(echo "${logFileSegmented[$cursor]})")
        if echo "$currItem" | grep -Eq 'Author.*'; then
            break
        fi
        cursor=$((cursor + 1))
    done

    if [[ "$cursor" == "$sizeOfFileArray" ]]; then
        echo -e "ERROR: The author informations weren't found. This vote seems broken, no one can modify it.\n" 
        return
    fi

    authorizedUser=$(echo "${logFileSegmented[$cursor]}" | awk -F '[' '{print $2}' | awk -F ';' '{print $1}')
    if [[ "$HOSTNAME" != "$authorizedUser" ]]; then
        # echo -e "ERROR: You are not the author of this vote. You are not allowed to modify this vote.\n"
        return
    fi

    if [ -e $folderPath ]; then
        rm -r $folderPath
    else
        echo "WARNING DatabaseHandler : Vote folder for the id $voteId doesn't exist."
    fi
}

choice="$1"

case "$choice" in
    "saveQuestions")
        saveQuestionsToVote "$2" "$3"
        ;;
    "saveAnswers")
        saveAnswersToVote "$2" "$3" "$4"
        ;;
    "saveLog")
        saveLogToVote "$2" "$3"
        ;;
    "readQuestions")
        readQuestionsFile "$2"
        ;;
    "readAnswers")
        readAnswersFile "$2"
        ;;
    "readLogs")
        readLogFile "$2"
        ;;
    "deleteVote")
        deleteVote "$2" "$3"
        ;;
    *)
        echo "ERROR DatabaseHandler.sh : $choice isn't a known flag."
        ;;
esac