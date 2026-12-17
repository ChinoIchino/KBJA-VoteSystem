#!/bin/bash


#======================================================================
#                    Honi soit qui mal y pense
#======================================================================

source newvote.sh
source repvote.sh
source editvote.sh
source closevote.sh
source catvote.sh
source statvote.sh

printHelpMain(){
    echo -e "Available commands:
        - ${RED}newvote${RESET} : enter the vote creation environment
        - ${RED}repvote${RESET} ${YELLOW}<id of vote>${RESET} : answer a vote, if the vote have already been answered, modify the registered answers
        - ${RED}editvote${RESET} ${YELLOW}<id of vote>${RESET} : edit a previously created vote, only the author is authorized to do so
        - ${RED}rmvote${RESET} ${YELLOW}<id of vote>${RESET} : delete the whole vote file for the selected id
        - ${RED}catvote${RESET} ${YELLOW}<id of vote>${RESET} : print all question(s) and answer(s) of a vote
        - ${RED}closevote${RESET} ${YELLOW}<id of vote>${RESET} : Change the expiration date to now so the vote is close imediately
        - ${RED}resultvote${RESET} ${YELLOW}<id of vote>${RESET} : Show the histogram of a vote
        - ${RED}statvote${RESET} ${YELLOW}<id of vote>${RESET} : Create a pdf file about the statistic of a vote\n"
}
safeExit(){
    echo -e "\nDETECTED NON-SAFE EXIT\nWrapping up the program, please use the exit command next time.\n"
    kill -9 "$clientPid"

    exit 0
}

# Adding a trap in case the user use, ctrl+C or another method to quit non safely
trap safeExit INT TERM

# Connect the user to the server, and start the writter and listener
./ServerClient/Client "1" &
clientPid="$!"

RED='\033[0;31m'
INVERT='\033[0;30;47m'
BLUE='\033[0;34m'
YELLOW='\033[0;33m'
RESET='\033[0m'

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

while true; do
    read -p "KBJA> " input
    
    command=$(echo "$input" | awk '{print $1}')
    
    case "$command" in
        "exit")
        echo -e "------ Exited Successfully KBJA Environment ------\n"
        kill -9 "$clientPid"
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
        ./ServerClient/Client "2" "$possibleId" "s" "dall" "_"
        ;;
    "catvote")
        possibleId=$(echo "$input" | awk -F ' ' '{print $2}')
        catvote "$possibleId"
        ;;
    "closevote")
        possibleId=$(echo "$input" | awk -F ' ' '{print $2}')
        closevote "$possibleId"
        ;;
    "statvote")
        possibleId=$(echo "$input" | awk -F ' ' '{print $2}')
        statvote "$possibleId"
        ;;
    "resultvote")
        possibleId=$(echo "$input" | awk -F ' ' '{print $2}')
        resultvote "$possibleId"
        ;;
    *) 
        echo -e "ERROR : Command not found. Having trouble finding a command ? Try the 'help' command.\n"
        ;;
    esac
done
