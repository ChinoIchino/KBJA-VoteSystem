// TODO Add a signal so the server can stop properly

#include <sys/socket.h>
#include <sys/wait.h>
#include <sys/types.h>
#include <sys/stat.h>
#include <fcntl.h>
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
#define LOCAL_SERVER_PORT 10021 // 21120
#define MAX_BUF 8192
#define FIFO_PATH "/tmp/.KBJA_Server_Reader.fifo"

int *sd;
int rc, cliLen;
struct sockaddr_in* cliAddr;
// socklen_t *cliLen;
struct sockaddr_in servAddr;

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
            // TODO This part of the code can be optimized
            token = strtok(NULL, "$");
            // New vote
            // printf("Got command : %s\n", token);
            if(strcmp(token, "nv")){
                // printf("Got to argvForBash\n");
                
                pthread_mutex_lock(&processingMutex);
                    pid_t bashPid = fork();
                    // printf("Inside bashPid if statm // BashPid = %d || CurrPid = %d || ParentPid = %d\n", bashPid, getpid(), getppid());
                    // If its the child process, execute the bash script
                    if(bashPid == 0){
                        char *const argvForBash[] = {
                            "./DatabaseHandler.sh",
                            "saveQuestions",
                            voteId,
                            strtok(NULL, "$"),
                            NULL // Without the NULL, bash doesn't start
                        };
                        execv("./DatabaseHandler.sh", argvForBash);
                    }
                    waitpid(bashPid, NULL, 0);
                pthread_mutex_unlock(&processingMutex);
            }
            // Log file to save
            else if(strcmp(token, "log")){
                //TODO append log to database
            }else{
                printf("ERROR Server.c : processInformation function received a packet with a unknown command '%s'\n", token);
            }
            // Mutex to avoid concurrencies
            
            
            break;
        }
        // The user request to read
        case 'r':{
            if(strcmp(token, "rq")){
                pthread_mutex_lock(&processingMutex);
                    pid_t bashPid = fork();
                    // printf("Inside bashPid if statm // BashPid = %d || CurrPid = %d || ParentPid = %d\n", bashPid, getpid(), getppid());
                    // If its the child process, execute the bash script
                    if(bashPid == 0){
                        char *const argvForBash[] = {
                            "./DatabaseHandler.sh",
                            "readQuestions",
                            voteId,
                            NULL // Without the NULL, bash doesn't start
                        };
                        execv("./DatabaseHandler.sh", argvForBash);
                    }else{
                        printf("Starting to prepare the pipe\n");
                        int pipeFd = open(FIFO_PATH, O_RDONLY | O_NONBLOCK);
                        if(pipeFd < 0){
                            printf("ERROR processInformation : Fifo file wasn't able to be opened returned with the value %d\n", pipeFd);
                            return NULL;
                        }
    
                        char* fileContent = malloc(MAX_BUF);
                        ssize_t readSize = 0;
                        // Wait inside a while loop to avoid race conditions with the child process
                        while(readSize <= 0){
                            readSize = read(pipeFd, fileContent, MAX_BUF);
                        }
                        socklen_t tempCliLen = sizeof(struct sockaddr_in);
                        rc = sendto(*sd, fileContent, MAX_BUF, 0, (struct sockaddr*) cliAddr, tempCliLen);
                        printf("Reader got from %s:%d\n", inet_ntoa(cliAddr->sin_addr), ntohs(cliAddr->sin_port));
                        if(rc < 0){
                            printf("ERROR Server.c processInformation : sendto function returned %d\n", rc);
                            printf("Got sd = %d // cliAddr = %u:%d\n", *sd, cliAddr->sin_addr.s_addr, cliAddr->sin_port);
                        }
                        // rc = sendto(sd, formatedMessage, packet->hostnameSize + MAX_BUF_MESSAGE, 0, (struct sockaddr*) &servAddr, sizeof(servAddr));

                        free(fileContent);
                    }
                    waitpid(bashPid, NULL, 0);
                pthread_mutex_unlock(&processingMutex);
            }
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
    cliAddr = malloc(sizeof(struct sockaddr_in));

    cliAddr->sin_family = AF_INET;
    // cliLen = malloc(sizeof(socklen_t));
    // cliLen = sizeof(socklen_t);

    char buff[MAX_BUF];
    buff[0] = '\0';

    mkfifo(FIFO_PATH, 0666);
    
    sd = malloc(sizeof(int));
    *sd = socket(AF_INET, SOCK_DGRAM, 0);
    
    if (*sd < 0) FATAL("socket");
    
    servAddr.sin_family = AF_INET;
    servAddr.sin_addr.s_addr = htonl(INADDR_ANY);
    servAddr.sin_port = htons(LOCAL_SERVER_PORT);
    
    rc = bind(*sd, (struct sockaddr *)&servAddr, sizeof(servAddr));
    
    if (rc < 0) FATAL("bind");
    
    printf("%s: attente des clients sur le port UDP %u\n", argv[0], LOCAL_SERVER_PORT);
    printf("Got sd = %d // servAddr = %u:%d // cliAddr = %u:%d\n", *sd, servAddr.sin_addr.s_addr, servAddr.sin_port, cliAddr->sin_addr.s_addr, cliAddr->sin_port);
    char testMessage[] = {"SERVER : Message received"};
    while (1){
        // sendto(*sd, testMessage, MAX_BUF, 0, (struct sockaddr*) &cliAddr, sizeof(cliAddr));
        // sendto(*sd, &buff, MAX_BUF, 0, (struct sockaddr*) &servAddr, sizeof(servAddr));
        // rc = recvfrom(*sd, &buff, MAX_BUF, 0, (struct sockaddr*) &cliAddr, &cliLen);
        // if(rc < 0){
        //     printf("Houla\n");
        // }
        cliLen = sizeof(struct sockaddr_in);
        rc = recvfrom(*sd, buff, MAX_BUF, 0, (struct sockaddr*) cliAddr, &cliLen);
        if (rc < 0) {
            perror("recvfrom");
            continue;
        }
        printf("Received from %s:%d\n", inet_ntoa(cliAddr->sin_addr), ntohs(cliAddr->sin_port));
        
        if(buff[0] != '\0'){
            // It is freed at the end of the thread
            char* tempBuff = malloc(MAX_BUF);
            memcpy(tempBuff, buff, MAX_BUF);
            buff[0] = '\0';

            // printf("RECU : '%s'\n", tempBuff);
            pthread_t thread;
            pthread_create(&thread, NULL, processInformation, (void*)tempBuff);


            // free(tempBuff);

            // sendto(sd, &testMessage, MAX_BUF, 0, (struct sockaddr*) &cliAddr, sizeof(cliAddr));
        }
    }
    free(buff);
    close(*sd);
    return 0;
}