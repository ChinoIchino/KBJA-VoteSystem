#!/bin/bash


#======================================================================
#                    Honi soit qui mal y pense
#======================================================================

source newvote.sh
source repvote.sh
source editvote.sh

printHelpMain(){
    echo -e "Available commands:
        - ${RED}newvote${RESET} : enter the vote creation environment
        - ${RED}repvote${RESET} ${YELLOW}<id of vote>${RESET} : answer a vote, if the vote have already been answered, modify the registered answers
        - ${RED}editvote${RESET} ${YELLOW}<id of vote>${RESET} : edit a previously created vote, only the author is authorized to do so\n"
}
safeExit(){
    echo -e "\nDETECTED NON-SAFE EXIT\nWrapping up the program, please use the exit command next time.\n"
    kill -9 "$clientPid"
    # ./ServerClient/Client 3 "s" "StopConnection"
    #TODO Add safe exit (saving important information, etc...)

    exit 0
}

# Adding a trap in case the user use, ctrl+C or another method to quit non safely
trap safeExit INT TERM

# Connect the user to the server, and start the writter and listener
./ServerClient/Client "1" &
clientPid="$!"
# echo "Got client pid : $clientPid"

# Send the first packet to the server
# ./ServerClient/Client 5 "s" "StartConnection"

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
    
    if [ "$command" = "exit" ]; then
        # ./ServerClient/Client 3 "s" "StopConnection"
        echo -e "------ Exited Successfully KBJA Environment ------\n"
        kill -9 "$clientPid"
        break;
    elif [ "$command" = "help" ]; then
        # ./ServerClient/Client "4" "1796899956" "r" "rv" "te" # FOR TESTING PURPOSE
        printHelpMain
    elif [ "$command" = "newvote" ]; then
        newVoteEnv
    elif [ "$command" = "repvote" ]; then
        possibleId=$(echo "$input" | awk -F ' ' '{print $2}')
        repVoteEnvMod "$possibleId"

        # Override the repVoteEnv trap with the main one
        trap safeExit INT TERM
    elif [ "$command" = "editvote" ]; then
        possibleId=$(echo "$input" | awk -F ' ' '{print $2}')
        editVoteEnv "$possibleId"
        
        trap safeExit INT TERM
    else
        echo -e "ERROR : Command not found. Having trouble finding a command ? Try the 'help' command.\n"
    fi
done
