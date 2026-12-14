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
saveAnswersToVote(){
    # echo -e "saveAnswerToVote called !\n"
    local voteId="$1"
    local contentToSave="$2"

    local votePath=$(echo "VoteDatabase/Vote-$voteId")
    if [ ! -e $votePath ]; then
        echo "ERROR : Vote wasn't found with the id $voteId. Aborting modifications."
        return
    fi

    local answersPath=$(echo "$votePath/Answers.txt")
        if [ -e $answersPath ]; then
        rm $answersPath
    fi
    echo "$contentToSave">$answersPath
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
    if [ ! -e $filePath ]; then
        echo "ERROR DatabaseHandler : Questions file wasn't able to be read, on vote id $voteId."
        return
    fi

    if [ -e $filePath ]; then
        cat "$filePath" > "$FIFO_PATH"
    else
        echo "NULL" > "$FIFO_PATH"
    fi
}

readAnswersFile(){
    local voteId="$1"
    local filePath=$(echo "VoteDatabase/Vote-$voteId/Answers.txt")
    if [ ! -e $filePath ]; then
        echo "ERROR DatabaseHandler : Answers file wasn't able to be read, on vote id $voteId."
        return
    fi

    if [ -e $filePath ]; then
        cat "$filePath" > "$FIFO_PATH"
    else
        echo "NULL" > "$FIFO_PATH"
    fi
}

readLogFile(){
    local voteId="$1"
    local filePath=$(echo "VoteDatabase/Vote-$voteId/Info.txt")
    if [ ! -e $filePath ]; then
        echo "ERROR DatabaseHandler : Log file wasn't able to be read, on vote id $voteId."
        return
    fi

    if [ -e $filePath ]; then
        cat "$filePath" > "$FIFO_PATH"
    else
        echo "NULL" > "$FIFO_PATH"
    fi
}

choice="$1"

case "$choice" in
    "saveQuestions")
        saveQuestionsToVote "$2" "$3"
        ;;
    "saveAnswers")
        saveAnswersToVote "$2" "$3"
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
    *)
        echo "ERROR DatabaseHandler.sh : $choice isn't a known flag."
        ;;
esac