#!/bin/bash

readonly FIFO_PATH=("/tmp/.KBJA_Server_Reader.fifo")

saveQuestionToVote(){
    voteId="$1"
    contentToSave="$2"
    echo -e "saveQuestionToVote called !\nvoteId=$voteId // content=$contentToSave\n"

    votePath=$(echo "VoteDatabase/Vote-$voteId")
    if [ ! -e $votePath ]; then
        # echo "ERROR : Vote wasn't found with the id $voteId. Aborting modifications."
        mkdir "$votePath"
    fi

    questionPath=$(echo "$votePath/Questions.txt")
    echo "$contentToSave">$questionPath
}
saveAnswerToVote(){
    echo -e "saveAnswerToVote called !\n"
    voteId="$1"
    contentToSave="$2"

    votePath=$(echo "VoteDatabase/Vote-$voteId")
    if [ ! -e $votePath ]; then
        echo "ERROR : Vote wasn't found with the id $voteId. Aborting modifications."
        return
    fi

    answersPath=$(echo "$votePath/Answers.txt")
    echo "$contentToSave">>$answersPath
}
saveLogToVote(){
    voteId="$1"
    contentToSave="$2"

    votePath=$(echo "VoteDatabase/Vote-$voteId")
    if [ ! -e $votePath ]; then
        mkdir "$votePath"
    fi

    logPath=$(echo "$votePath/Log.txt")
    echo "$contentToSave">$questionPath
}

readQuestionsFile(){
    voteId="$1"
    filePath=$(echo "VoteDatabase/Vote-$voteId/Questions.txt")
    if [ ! -e $filePath ]; then
        echo "ERROR DatabaseHandler : Questions file wasn't able to be read, on vote id $voteId."
        return
    fi

    cat "$filePath" > $FIFO_PATH
    echo "Function finished appending into pipe"
}

readAnswersFile(){
    voteId="$1"
    filePath=$(echo "VoteDatabase/Vote-$voteId/Answers.txt")
    if [ ! -e $filePath ]; then
        echo "ERROR DatabaseHandler : Answers file wasn't able to be read, on vote id $voteId."
        return
    fi

    cat "$filePath" > $FIFO_PATH
}

readLogFile(){
    voteId="$1"
    filePath=$(echo "VoteDatabase/Vote-$voteId/Info.log")
    if [ ! -e $filePath ]; then
        echo "ERROR DatabaseHandler : Log file wasn't able to be read, on vote id $voteId."
        return
    fi

    cat "$filePath" > $FIFO_PATH
}

choice="$1"
# echo "saveToDB called !"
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