// TODO Add a signal so the server can stop properly

// #include <sys/types.h>
// #include <sys/stat.h>
// #include <fcntl.h>
#include <sys/socket.h>
#include <netinet/in.h>
#include <arpa/inet.h>
#include <netdb.h>
#include <stdio.h>
#include <unistd.h>
#include <pthread.h>
#include <string.h>
#include <stdlib.h>

#define FATAL(m)   \
    {              \
        perror(m); \
        exit(1);   \
    }
#define LOCAL_SERVER_PORT 21121
#define MAX_BUF 255

void* processInformation(void *rawPacket){
    char* packet = (char*) rawPacket;
    printf("processInfo : %s\n", packet);
    
    // TODO Tokens can be used to process informations
    // char* type = malloc(20);
    // type = strtok(packet, "$");
    // printf("Token : %s\n", type);
    // type = strtok(NULL, "$");
    // printf("Token : %s\n", type);

    // free(type);
    free(packet);
}

int main(int argc, char *argv[])
{
    int sd, rc, cliLen;
    struct sockaddr_in cliAddr, servAddr;
    char buff[MAX_BUF];
    buff[0] = '\0';
    
    sd = socket(AF_INET, SOCK_DGRAM, 0);
    
    if (sd < 0) FATAL("socket");
    
    servAddr.sin_family = AF_INET;
    servAddr.sin_addr.s_addr = htonl(INADDR_ANY);
    servAddr.sin_port = htons(LOCAL_SERVER_PORT);
    
    rc = bind(sd, (struct sockaddr *)&servAddr, sizeof(servAddr));
    
    if (rc < 0) FATAL("bind");
    
    printf("%s: attente des clients sur le port UDP %u\n", argv[0], LOCAL_SERVER_PORT);
    char testMessage[] = {"SERVER : Message received"};
    while (1)
    {
        
        sendto(sd, &buff, MAX_BUF, 0, (struct sockaddr*) &servAddr, sizeof(servAddr));
        rc = recvfrom(sd, &buff, MAX_BUF, 0, (struct sockaddr *) &cliAddr, &cliLen);
        if(rc < 0){
            printf("Houla\n");
        }
        if(buff[0] != '\0'){
            char* tempBuff = malloc(MAX_BUF);
            memcpy(tempBuff, buff, MAX_BUF);

            pthread_t thread;
            pthread_create(&thread, NULL, processInformation, (void*)tempBuff);

            printf("RECU : '%s'\n", tempBuff);
            buff[0] = '\0';

            sendto(sd, &testMessage, MAX_BUF, 0, (struct sockaddr*) &cliAddr, sizeof(cliAddr));
        }
    }
    free(buff);
    close(sd);
    return 0;
}