typedef struct Packet{
    short int hostnameSize;
    char *hostname;

    char *buffer;
} Packet;

/**
 * Initialize all the attribut used by the packet.
 * The hostname cannot exceed 128 char.
 * @param packet : The object to initialize
 * @param hostname : The name of the client
 * @param MESSAGE_MAX_SIZE : The maximum length of a message
 */
void initPacket(Packet* packet, char hostname[], const size_t MESSAGE_MAX_SIZE){
    packet->hostname = malloc(128);
    packet->buffer = malloc(MESSAGE_MAX_SIZE + 1);

    for(int i = 0; i < 128; i++){
        if(hostname[i] == '\0'){
            packet->hostnameSize = i;
            break;
        }

        packet->hostname[i] = hostname[i];
    }
    packet->hostname[packet->hostnameSize] = '\0';
    
    packet->buffer[MESSAGE_MAX_SIZE] = '\0';
}

/**
 * Concatenate the host name and the user input into a single string
 * that can safely be sent to the server for verification
 * Format : HOSTNAME$MESSAGE
 * @param packet : The packet were the informations will be retrieved from
 * @return The format expected by the server, to handle user informations
 */
char* getFormatedPacket(Packet *packet){
    char *toReturn = malloc(packet->hostnameSize + 128);

    // Save the entirety of the hostname
    short int cursor = 0;
    for(int i = 0; i < packet->hostnameSize; i++){
        toReturn[cursor++] = packet->hostname[i];
    }
    toReturn[cursor++] = '$';

    // Save the entirety of the message
    for(int i = 0; i < 128; i++){
        // If the current caracter is a null terminator
        if(packet->buffer[i] == '\0') break;

        toReturn[cursor++] = packet->buffer[i];
    }
    toReturn[cursor++] = '\0';

    return toReturn;
}