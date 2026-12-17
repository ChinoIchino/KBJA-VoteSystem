readonly CL_FIFO_PATH=("/tmp/.KBJA_Client_FIFO_GetMessage.fifo")

closevote(){
    local possibleId="$1"

    ./ServerClient/Client "2" "$possibleId" "r" "rl" "_" &
    local logFile=$(cat "$CL_FIFO_PATH")
    wait "$!"

    if [[ "$logFile" == "NULL" ]]; then
        echo -e "ERROR: Vote unavailable. The vote id[$possibleId], log file wasn't found.\n"
        return
    else
        mapfile -t logFileSegmented <<< "$logFile"
        local sizeOfFileArray="${#logFileSegmented[@]}"
        local cursor=0

        while (( $cursor < $sizeOfFileArray )); do
            currLine=$(echo "${logFileSegmented[$cursor]}")
            if echo "$currLine" | grep -Eq 'Expiration date:.*'; then
                # echo "Found the line : '$currLine'"
                break
            fi
            cursor=$((cursor + 1))
        done

        newExpirationDate=$(date '+%d-%m-%Y %H:%M:%S')
        logFileSegmented[$cursor]=$(echo "Expiration date: $newExpirationDate")

        logFileSegmented+=("$(date) Vote closed manually (closevote)")
        
        ./ServerClient/Client "2" "$possibleId" "w" "nl" "$(printf '%s\n' "${logFileSegmented[@]}")"
    fi

}