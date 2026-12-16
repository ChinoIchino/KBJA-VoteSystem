#!/bin/bash


#======================================================================
#                    Honi soit qui mal y pense
#======================================================================

source newvote.sh
source repvote.sh
source editvote.sh

printHelpMain(){
    echo "Available commands:"
    echo "- newvote : enter the vote creation environment"
    echo "- repvote <id of vote>: answer a vote, if the vote have already been answered, modify the registered answers"
    echo "- rmvote <id of vote>: delete the whole vote file for the selected id"
    echo "- catvote <id of vote>: print all question(s) and answer(s) of a vote"
    echo "- closevote <id of vote>: Change the expiration date to now so the vote is close imediately"
    echo "- lsvote <user>: Print all vote made by the choose user"
    echo "- resultvote <id of vote>: Show the histogram of a vote"
    echo "- statvote <id of vote>: Create a pdf file about the statistic of a vote"
    echo "- sysvote : Create a pdf file about the statistics of the KBJA environement"
    echo -e "- editvote <id of vote>: edit a previously created vote, only the author is authorized to do so\n"
}
safeExit(){
    echo -e "\nDETECTED NON-SAFE EXIT\nWrapping up the program, please use the exit command next time.\n"
    ./ServerClient/Client 2 "StopConnection"
    #TODO Add safe exit (saving important information, etc...)

    exit 0
}

# Adding a trap in case the user use, ctrl+C or another method to quit non safely
trap safeExit INT TERM

RED='\033[0;31m'
INVERT='\033[0;30;47m'
BLUE='\033[0;34m'
RESET='\033[0m'

VOTE_FOLDER=("/home/arctan/Documents/Dev/Workspace/L3_Info/KBJA_Vote/KBJA/FakeSharedEnv/")

catvote(){
    logFile="$VOTE_FOLDER/Vote-$possibleId/Info.log"
    if [ ! -e "$logFile" ]; then
        echo -e "ERROR: Vote unavailable. The vote id[$idOfVote] doesn't contain any author identity.\n"
    else
        mapfile -t logFileSegmented < "$logFile"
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

closevote(){
    logFile="$VOTE_FOLDER/Vote-$possibleId/Info.log"
    if [ ! -e "$logFile" ]; then
        echo -e "ERROR: Vote unavailable. The vote id[$idOfVote] doesn't contain any author identity.\n"
    else
        mapfile -t logFileSegmented < "$logFile"
        sizeOfFileArray="${#logFileSegmented[@]}"
        cursor=0

        while (( $cursor < $sizeOfFileArray )); do
            currLine=$(echo "${logFileSegmented[$cursor]}")
            if echo "$currLine" | grep -Eq 'Expiration date:.*'; then
                echo "Found the line : '$currLine'"
                break
            fi
            cursor=$((cursor + 1))
        done

        newExpirationDate=$(date '+%d-%m-%Y %H:%M:%S')
        logFileSegmented[$cursor]=$(echo "Expiration date: $newExpirationDate")
        printf "%s\n" "${logFileSegmented[@]}">$logFile

        echo "$(date) Vote closed manually (closevote)" >> $logFile
    fi
}

resultvote(){

    local logFile="$VOTE_FOLDER/Vote-$possibleId/Info.log"
    local answerFile="$VOTE_FOLDER/Vote-$possibleId/Answers.txt"

    if [ ! -e "$logFile" ]; then
        echo -e "ERROR: Vote unavailable. The vote id[$idOfVote] doesn't contain any author identity.\n"
        return
    fi
    if [ ! -e "$answerFile" ]; then
        echo -e "ERROR: Vote unavailable. The vote id[$idOfVote] doesn't contain any author identity.\n"
        return
    fi

        mapfile -t logFileSegmented < "$logFile"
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

    mapfile -t answerFileSegmented < "$answerFile"
    local sizeOfAnswerFileArray="${#answerFileSegmented[@]}"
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

statvote(){
    logFile="$VOTE_FOLDER/Vote-$possibleId/Info.log"
    if [ ! -e "$logFile" ]; then
        echo -e "ERROR: Vote unavailable. The vote id[$idOfVote] doesn't contain any author identity.\n"
    else
        mapfile -t logFileSegmented < "$logFile"
    fi

    local statOfVoteStream="Statistic-of-vote-$possibleId.tex"

    touch "$statOfVoteStream"
    chmod u+w $statOfVoteStream

    echo "\documentclass{article}" > "$statOfVoteStream"
    echo "\usepackage[utf8]{inputenc}" >> "$statOfVoteStream"
    echo "\begin{document}" >> "$statOfVoteStream"

    echo "\section*{Statistic of the vote Vote-$possibleId}" >> "$statOfVoteStream"

    echo "\begin{verbatim}" >> "$statOfVoteStream"

    echo "${logFileSegmented[0]}" >> "$statOfVoteStream"
    echo "${logFileSegmented[1]}" >> "$statOfVoteStream"
    echo "${logFileSegmented[2]}" >> "$statOfVoteStream"

    resultvote >> "$statOfVoteStream"

    echo "" >> "$statOfVoteStream"

    echo "Creation date of the PDF : $(date '+%d-%m-%Y %H:%M:%S')" >> "$statOfVoteStream"

    echo "\end{verbatim}" >> "$statOfVoteStream"

    echo "\end{document}" >> "$statOfVoteStream"

    pdflatex "$statOfVoteStream"

    rm "$statOfVoteStream"
    rm "Statistic-of-vote-$possibleId.log"
    rm "Statistic-of-vote-$possibleId.aux"
}

sysvote(){

    local statOfVoteStream="SystemKABJA.tex"

    touch "$statOfVoteStream"
    chmod u+w $statOfVoteStream

    echo "\documentclass{article}" > "$statOfVoteStream"
    echo "\usepackage[utf8]{inputenc}" >> "$statOfVoteStream"
    echo "\begin{document}" >> "$statOfVoteStream"

    echo "\section*{Statistic the KBJA vote system}" >> "$statOfVoteStream"

    echo "\begin{verbatim}" >> "$statOfVoteStream"

    for currentVoteFolder in "$VOTE_FOLDER"*/; do

        [ -d "$currentVoteFolder" ] || continue

        logFile="$currentVoteFolder/Info.log"
        if [ ! -e "$logFile" ]; then
            echo -e "ERROR: Vote unavailable. The vote id[$idOfVote] doesn't contain any author identity.\n"
        else
            mapfile -t logFileSegmented < "$logFile"
        fi

        echo "Vote : $(basename "$currentVoteFolder")" >> "$statOfVoteStream"

        echo "${logFileSegmented[0]}" >> "$statOfVoteStream"
        echo "${logFileSegmented[1]}" >> "$statOfVoteStream"
        echo "${logFileSegmented[2]}" >> "$statOfVoteStream"

        ammountOfAnswerers "$currentVoteFolder" >> "$statOfVoteStream"

        possibleId=$(echo "$currentVoteFolder" | sed -n 's/.*Vote-\([^/]*\)\/$/\1/p')

        resultvote >> "$statOfVoteStream"

        echo "" >> "$statOfVoteStream"

    done

    echo "" >> "$statOfVoteStream"


    echo "Creation date of the PDF : $(date '+%d-%m-%Y %H:%M:%S')" >> "$statOfVoteStream"

    echo "\end{verbatim}" >> "$statOfVoteStream"

    echo "\end{document}" >> "$statOfVoteStream"

    pdflatex "$statOfVoteStream"

    rm "$statOfVoteStream"
    rm "SystemKABJA.log"
    rm "SystemKABJA.aux"

}

ammountOfAnswerers(){
    local voteFolder=$1

    local answerFile="$voteFolder/Answers.txt"

    if [ ! -e "$answerFile" ]; then
        echo -e "ERROR: Vote unavailable. The vote id[$idOfVote] doesn't contain any author identity.\n"
        return
    fi

    mapfile -t answerFileSegmented < "$answerFile"
    local sizeOfAnswerFileArray="${#answerFileSegmented[@]}"

    local answerNumber=0
    local questionNumber=0
    local cursor=0
    local counter=0

    while (( $cursor < $sizeOfAnswerFileArray )); do
            currLine=$(echo "${answerFileSegmented[$cursor]}")
            if (echo "$currLine" | grep -Eq '.*newasw.*'); then
                counter=$((counter + 1))
            fi
            cursor=$((cursor + 1))
    done
    echo "Ammount of people who votes : $counter"
}

lsvote(){
    local user=$1
    echo "Vote made by $user :"
    
    for currentVoteFolder in "$VOTE_FOLDER"*/; do

        [ -d "$currentVoteFolder" ] || continue

        logFile="$currentVoteFolder/Info.log"
        if [ ! -e "$logFile" ]; then
            echo -e "ERROR: Vote unavailable. The vote id[$idOfVote] doesn't contain any author identity.\n"
        else
            mapfile -t logFileSegmented < "$logFile"
        fi

        if echo "${logFileSegmented[2]}" | grep -Eq "Author\[.*;${user}\]"; then
            local possibleId=$(echo "$currentVoteFolder" | sed -n 's/.*Vote-\([^/]*\)\/$/\1/p')
            echo "$(basename "$currentVoteFolder")"
        fi

    done

    echo ""
}

echo -e "
${INVERT}|${RESET}  ${BLUE}@@@@@       &@@@@# .@@@@@@@@@@@@#     ${RED} @@@@@          @@@@#          ${INVERT}|${RESET}
${INVERT}|${RESET}  ${BLUE}@###@     @@###@@  &@#############@&  ${RED}.@###@         @%###@&         ${INVERT}|${RESET}
${INVERT}|${RESET}  ${BLUE}@###@  ,@&###@&    &@##%@     %@###@* ${RED}.@###@        @%##@##@%        ${INVERT}|${RESET}    You Succesfully
${INVERT}|${RESET}  ${BLUE}@###@%@%##&@/      &@##%@     *@###@, ${RED}.@###@       @&##@@&##@%       ${INVERT}|${RESET}        Entered
${INVERT}|${RESET}  ${BLUE}@###@###@@         &@############@@,  ${RED}.@###@      @&##@% @&##@%      ${INVERT}|${RESET}          KBJA
${INVERT}|${RESET}  ${BLUE}@####&&###@%       &@##%@@@@@@@####@/ ${RED}.@###@     @&##@@@@@@%##@%     ${INVERT}|${RESET}      Environment
${INVERT}|${RESET}  ${BLUE}@###@ (@%##%@/     &@##%@      %@###@ ${RED}.@###@    @&#############@#    ${INVERT}|${RESET}    
${INVERT}|${RESET}  ${BLUE}@###@   %@###&@.   &@##%@      @@###@ ${RED}.@###@   @&##@@      *@###@#   ${INVERT}|${RESET}    MIT Licence Are
${INVERT}|${RESET}  ${BLUE}@###@     &@###@@  &@###%%%%%#####%@, ${RED}.@###@  @&##@@        *@###@(  ${INVERT}|${RESET}    Applied To This
${INVERT}|${RESET}  ${BLUE}@@@@@       @@@@@@ #@@@@@@@@@@@@@(    ${RED}.@###@ &@@@@@          *@@@@@  ${INVERT}|${RESET}        Program
${INVERT}|${RESET}                                  ${RED},@@@@@###&@                          ${INVERT}|${RESET}
${INVERT}|${RESET}                                  ${RED},@%###%@@*                           ${INVERT}|${RESET}
"
echo "------ Entering KBJA Environment ------"
# Connect the user to the server
./ServerClient/Client 1 &

# Send the first packet to the server
./ServerClient/Client 2 "StartConnection"

while true; do
    read -p "KBJA> " input
    
    command=$(echo "$input" | awk '{print $1}')
    
    case "$command" in
        "exit")
            ./ServerClient/Client 2 "StopConnection"
            echo -e "------ Exited Successfully KBJA Environment ------\n"
            break;
            ;;
        "help")
            printHelpMain
            ;;
        "newvote")
            newVoteEnv
            ;;
        "repvote")
            possibleId=$(echo "$input" | awk -F ' ' '{print $2}')
            repVoteEnvMod "$possibleId"

            # Override the repVoteEnv trap with the main one
            trap safeExit INT TERM
            ;;
        "editvote")
            possibleId=$(echo "$input" | awk -F ' ' '{print $2}')
            editVoteEnv "$possibleId"
            
            trap safeExit INT TERM
            ;;
        "rmvote")
            possibleId=$(echo "$input" | awk -F ' ' '{print $2}')

            
            folderToDelete=("$VOTE_FOLDER/Vote-$possibleId")
            if [ ! -e "$folderToDelete" ]; then
                echo -e "ERROR: Vote unavailable. Id[$possibleId] wasn't found\n"
            fi
            rm -r "$folderToDelete"
            echo "Vote file delete"
            ;;
        "catvote")
            possibleId=$(echo "$input" | awk -F ' ' '{print $2}')
            folderForResearch=("$VOTE_FOLDER/Vote-$possibleId")
            if [ ! -e "$folderForResearch" ]; then
                echo -e "ERROR: Vote unavailable. Id[$possibleId] wasn't found\n"
            fi
            catvote
            ;;
        "closevote")
            possibleId=$(echo "$input" | awk -F ' ' '{print $2}')
            folderForResearch=("$VOTE_FOLDER/Vote-$possibleId")
            if [ ! -e "$folderForResearch" ]; then
                echo -e "ERROR: Vote unavailable. Id[$possibleId] wasn't found\n"
            fi
            closevote
            ;;
        "resultvote")
            possibleId=$(echo "$input" | awk -F ' ' '{print $2}')
            folderForResearch=("$VOTE_FOLDER/Vote-$possibleId")
            if [ ! -e "$folderForResearch" ]; then
                echo -e "ERROR: Vote unavailable. Id[$possibleId] wasn't found\n"
            fi
            resultvote
            ;;
        "statvote")
            possibleId=$(echo "$input" | awk -F ' ' '{print $2}')
            folderForResearch=("$VOTE_FOLDER/Vote-$possibleId")
            if [ ! -e "$folderForResearch" ]; then
                echo -e "ERROR: Vote unavailable. Id[$possibleId] wasn't found\n"
            fi
            statvote
            ;;
        "sysvote")
            sysvote
            ;;
        "lsvote")
            userToResearch=$(echo "$input" | awk -F ' ' '{print $2}')
            lsvote "$userToResearch"
            ;;
        *) 
            echo -e "ERROR : Command not found. Having trouble finding a command ? Try the 'help' command.\n"
            ;;
    esac
done
