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

            VOTE_FOLDER=("/home/arctan/Documents/Dev/Workspace/L3_Info/KBJA_Vote/KBJA/FakeSharedEnv/")
            folderToDelete=("$VOTE_FOLDER/Vote-$possibleId")
            if [ ! -e "$folderToDelete" ]; then
                echo -e "ERROR: Vote unavailable. Id[$possibleId] wasn't found\n"
            fi
            rm -r "$folderToDelete"
            echo "Vote file delete"
            ;;
        *) 
            echo -e "ERROR : Command not found. Having trouble finding a command ? Try the 'help' command.\n"
            ;;
    esac
done
