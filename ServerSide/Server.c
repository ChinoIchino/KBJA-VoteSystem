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
    pthread_mutex_lock(&processingMutex);
    char* packet = (char*) rawPacket;
    
    // pthread_mutex_lock(&processingMutex);
    char* token = malloc(MAX_BUF);
    
    // Save the hostname
    token = strtok(packet, "$");
    char* hostname = malloc(128);
    hostname = token;

    // Save vote id
    token = strtok(NULL, "$");    
    char* voteId = malloc(20);
    voteId = token;

    // Look at the type
    token = strtok(NULL, "$");
    switch (*token){
        // The user request a modification
        case 'w':{
            token = strtok(NULL, "$");
            // Override Question File
            if(strcmp(token, "nq") == 0){
                    pid_t bashPid = fork();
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
                }
                // Log file to save
                else if(strcmp(token, "nl") == 0){
                    pid_t bashPid = fork();
                    if(bashPid == 0){
                        char *const argvForBashForLog[] = {
                            "./DatabaseHandler.sh",
                            "saveLog",
                            voteId,
                            strtok(NULL, "$"),
                            NULL
                        };
                        execv("./DatabaseHandler.sh", argvForBashForLog);
                    }
                    waitpid(bashPid, NULL, 0);
                }
                // Answer file to save
                else if(strcmp(token, "na") == 0){
                    pid_t bashPid = fork();
                    if(bashPid == 0){
                        char *const argvForBashForLog[] = {
                            "./DatabaseHandler.sh",
                            "saveAnswers",
                            voteId,
                            strtok(NULL, "$"),
                            strtok(NULL, "$"),
                            NULL
                        };
                        execv("./DatabaseHandler.sh", argvForBashForLog);
                    }
                    waitpid(bashPid, NULL, 0);
                }else{
                    printf("ERROR Server.c : processInformation function received a packet with a unknown command '%s'\n", token);
                }

                break;
            }
            // The user request to read
            case 'r':{
                token = strtok(NULL, "$");
                if(strcmp(token, "rq") == 0){
                    pid_t bashPid = fork();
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
                        close(pipeFd);
                        fileContent[readSize] = '\0';

                        socklen_t tempCliLen = sizeof(struct sockaddr_in);
                        rc = sendto(*sd, fileContent, readSize, 0, (struct sockaddr*) cliAddr, tempCliLen);
                        if(rc < 0){
                            printf("ERROR Server.c processInformation : sendto function returned %d\n", rc);
                        }
                        
                        free(fileContent);
                    }
                    waitpid(bashPid, NULL, 0);
                }
                else if(strcmp(token, "rl") == 0){
                    pid_t bashPid = fork();
                    // If its the child process, execute the bash script
                    if(bashPid == 0){
                        char *const argvForBash[] = {
                            "./DatabaseHandler.sh",
                            "readLogs",
                            voteId,
                            NULL // Without the NULL, bash doesn't start
                        };
                        execv("./DatabaseHandler.sh", argvForBash);
                    }else{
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
                        close(pipeFd);
                        fileContent[readSize] = '\0';

                        socklen_t tempCliLen = sizeof(struct sockaddr_in);
                        rc = sendto(*sd, fileContent, readSize, 0, (struct sockaddr*) cliAddr, tempCliLen);
                        if(rc < 0){
                            printf("ERROR Server.c processInformation : sendto function returned %d\n", rc);
                        }
                        
                        free(fileContent);
                    }
                    waitpid(bashPid, NULL, 0);
                }
                else if(strcmp(token, "ra") == 0){
                    pid_t bashPid = fork();
                    // If its the child process, execute the bash script
                    if(bashPid == 0){
                        char *const argvForBash[] = {
                            "./DatabaseHandler.sh",
                            "readAnswers",
                            voteId,
                            NULL // Without the NULL, bash doesn't start
                        };
                        execv("./DatabaseHandler.sh", argvForBash);
                    }else{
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
                        close(pipeFd);
                        fileContent[readSize] = '\0';

                        socklen_t tempCliLen = sizeof(struct sockaddr_in);
                        rc = sendto(*sd, fileContent, readSize, 0, (struct sockaddr*) cliAddr, tempCliLen);
                        if(rc < 0){
                            printf("ERROR Server.c processInformation : sendto function returned %d\n", rc);
                        }
                        
                        free(fileContent);
                    }
                    waitpid(bashPid, NULL, 0);
                }else{
                    printf("ERROR Server.c : processInformation function received a packet with a unknown command '%s'\n", token);
                }

                break;
            }
            // To delete a vote entirely
            case 's':{
                token = strtok(NULL, "$");
                if(strcmp(token, "dall") == 0){
                    pid_t bashPid = fork();
                    if(bashPid == 0){
                        char *const argvForBashForLog[] = {
                            "./DatabaseHandler.sh",
                            "deleteVote",
                            voteId,
                            hostname,
                            NULL
                        };
                        execv("./DatabaseHandler.sh", argvForBashForLog);
                    }
                    waitpid(bashPid, NULL, 0);
                }
                break;
            }
            default:{
                printf("ERROR Server.c : processInformation function received a packet with a unknown type '%s'\n", token);
                break;
            }
        }
        
        free(rawPacket);
        pthread_mutex_unlock(&processingMutex);
}

int main(int argc, char *argv[]){
    cliAddr = malloc(sizeof(struct sockaddr_in));

    cliAddr->sin_family = AF_INET;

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
    char testMessage[] = {"SERVER : Message received"};
    while (1){
        cliLen = sizeof(struct sockaddr_in);
        rc = recvfrom(*sd, buff, MAX_BUF, 0, (struct sockaddr*) cliAddr, &cliLen);
        if(rc < 0){
            perror("recvfrom");
            continue;
        }
        if(rc == 0){
            continue;
        }

        // It is freed at the end of the thread
        char* tempBuff = malloc(rc + 1);
        memcpy(tempBuff, buff, rc);
        tempBuff[rc] = '\0';
        buff[0] = '\0';
        

        pthread_t thread;
        pthread_create(&thread, NULL, processInformation, (void*)tempBuff);
        pthread_detach(thread);
    }

    free(buff);
    close(*sd);
    return 0;
}