// TODO Add a signal so the server can stop properly

#include <sys/socket.h>
#include <sys/wait.h>
#include <sys/types.h>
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
#define MAX_BUF 8192

pthread_mutex_t processingMutex = PTHREAD_MUTEX_INITIALIZER;

void* processInformation(void *rawPacket){
    // pthread_mutex_lock(&processingMutex);
    char* packet = (char*) rawPacket;
    // printf("processInfo : %s\n", packet);
    
    char* token = malloc(MAX_BUF);
    token = strtok(packet, "$");
    // Skip the hostname to the vote id
    token = strtok(NULL, "$");
    
    // Save vote id
    char* voteId = malloc(20);
    voteId = token;
    printf("Got id = %s\n", voteId);

    // Look at the type
    token = strtok(NULL, "$");
    switch (*token){
        // The user request a modification
        case 'w':{
            token = strtok(NULL, "$");
            // New vote
            printf("Got command : %s\n", token);
            if(strcmp(token, "nv")){
                // printf("Got to argvForBash\n");
                
                pthread_mutex_lock(&processingMutex);
                    pid_t bashPid = fork();
                    // printf("Inside bashPid if statm // BashPid = %d || CurrPid = %d || ParentPid = %d\n", bashPid, getpid(), getppid());
                    // If its the child process, execute the bash script
                    if(bashPid == 0){
                        char *const argvForBash[] = {
                            "./saveToDatabase.sh",
                            "1",
                            voteId,
                            strtok(NULL, "$"),
                            NULL // Without the NULL, bash doesn't start
                        };
                        execv("./saveToDatabase.sh", argvForBash);
                    }
                    waitpid(bashPid, NULL, 0);
                pthread_mutex_unlock(&processingMutex);
            }
            // Log file to save
            else if(strcmp(token, "log")){
                //TODO
                // char *const argvForBash[] = {
                //     "./saveToDatabase.sh",
                //     "3"
                // };

                // pthread_mutex_lock(&processingMutex);
                // execv("./saveToDatabase.sh", argvForBash);
                // pthread_mutex_unlock(&processingMutex);
            }else{
                printf("ERROR Server.c : processInformation function received a packet with a unknown command '%s'\n", token);
            }
            // Mutex to avoid concurrencies
            
            
            break;
        }
        // The user request to read
        case 'r':{
            
            break;
        }
        default:{
            printf("ERROR Server.c : processInformation function received a packet with a unknown type '%s'\n", token);
            break;
        }
    }
    
    free(rawPacket);
    // pthread_mutex_unlock(&processingMutex);
}

int main(int argc, char *argv[]){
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
    while (1){
        sendto(sd, &buff, MAX_BUF, 0, (struct sockaddr*) &servAddr, sizeof(servAddr));
        rc = recvfrom(sd, &buff, MAX_BUF, 0, (struct sockaddr *) &cliAddr, &cliLen);
        if(rc < 0){
            printf("Houla\n");
        }
        if(buff[0] != '\0'){
            char* tempBuff = malloc(MAX_BUF);
            memcpy(tempBuff, buff, MAX_BUF);
            buff[0] = '\0';

            // printf("RECU : '%s'\n", tempBuff);
            pthread_t thread;
            pthread_create(&thread, NULL, processInformation, (void*)tempBuff);


            // free(tempBuff);

            sendto(sd, &testMessage, MAX_BUF, 0, (struct sockaddr*) &cliAddr, sizeof(cliAddr));
        }
    }
    free(buff);
    close(sd);
    return 0;
}