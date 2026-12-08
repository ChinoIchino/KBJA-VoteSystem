#!/bin/bash

# readonly VOTE_DATABASE_PATH=("VoteDatabase")

saveQuestionToVote(){
    #TODO save question file into database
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
    #TODO save answer file into db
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
    echo -e "saveLogToVote called !\n"
    #TODO save log file into db
    voteId="$1"
    contentToSave="$2"

    votePath=$(echo "VoteDatabase/Vote-$voteId")
    if [ ! -e $votePath ]; then
        mkdir "$votePath"
    fi

    logPath=$(echo "$votePath/Log.txt")
    echo "$contentToSave">$questionPath
}

choice="$1"
# echo "saveToDB called !"
case "$choice" in
    1)
        saveQuestionToVote "$2" "$3"
        ;;
    2)
        saveAnswerToVote "$2" "$3"
        ;;
    3)
        saveLogToVote "$2" "$3"
        ;;
    *)
        echo "ERROR saveToDatabase.sh : $choice isn't a known flag."
        ;;
esac