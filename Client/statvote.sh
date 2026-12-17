source resultvote.sh

statvote(){
    local possibleId=$1

    ./ServerClient/Client "2" "$possibleId" "r" "rl" "_" &
    logFile=$(cat "$RV_FIFO_PATH")
    wait "$!"

    if [[ "$logFile" == "NULL" ]]; then
        echo -e "ERROR: Vote unavailable. The vote id[$idOfVote], log file wasn't found.\n"
    else
        mapfile -t logFileSegmented < "$logFile"
    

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

        resultvote "$possibleId" >> "$statOfVoteStream"

        echo "" >> "$statOfVoteStream"

        echo "Creation date of the PDF : $(date '+%d-%m-%Y %H:%M:%S')" >> "$statOfVoteStream"

        echo "\end{verbatim}" >> "$statOfVoteStream"

        echo "\end{document}" >> "$statOfVoteStream"

        pdflatex "$statOfVoteStream"

        rm "$statOfVoteStream"
        rm "Statistic-of-vote-$possibleId.log"
        rm "Statistic-of-vote-$possibleId.aux"
    fi
}