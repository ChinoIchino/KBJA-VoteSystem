/**
 * Calling the main with argv[1] =
 *  -1 : Connect to the server
 *  -2 : Start the listener
 *  -3 : Start the writter
 *  -4 : Send a packet read or write request
 *  -5 : Send a "special" packet (NOT IMPLEMENTED FOR NOW)
 */

#include <sys/types.h>
#include <sys/stat.h>
#include <fcntl.h>
#include <sys/socket.h>
#include <netinet/in.h>
#include <arpa/inet.h>
#include <netdb.h>
#include <stdio.h>
#include <unistd.h>
#include <stdlib.h>
#include <signal.h>
#include <string.h>
#include <pthread.h>

#include "Packet.c"

#define FATAL(m) {perror(m);exit(1);}
// #define LOCAL_SERVER_PORT 21121
#define LOCAL_SERVER_PORT 10021
#define MAX_BUF 10000
#define MAX_BUF_MESSAGE 8192

#define FIFO_PATH "/tmp/.KBJA_Client_FIFO.fifo"

static volatile int isRunning = 1;

int fd, pipeFD, sd, rc, servLen;
struct sockaddr_in cliAddr, servAddr;
int isWaitingForResponse = 0;

void safeExit(int signal){
    printf("\nDETECTED NON-SAFE EXIT\n");
    isRunning = 0;
}

void* serverWritter(void* arg){
    int *sdTemp = (int*) arg;
    printf("Writter Got sd = %d // servAddr = %u:%d // cliAddr = %u:%d\n", sd, servAddr.sin_addr.s_addr, servAddr.sin_port, cliAddr.sin_addr.s_addr, cliAddr.sin_port);
    // printf("writter called !\n");
    // Prepare the Packet struct
    char *tempHostname = malloc(sizeof(char) * 128);
    gethostname(tempHostname, 128);
    
    Packet *packet = malloc(sizeof(Packet));
    initPacket(packet, tempHostname, MAX_BUF_MESSAGE);
    
    free(tempHostname);
    
    char *formatedMessage = malloc(packet->hostnameSize + MAX_BUF_MESSAGE);
    
    // Openning the pipe here, because it will stop the program until another process open it also
    pipeFD = open(FIFO_PATH, O_RDONLY);
    if(pipeFD < 0){
        printf("\nERROR Client.c serverWritter : trying to open pipe on read only returned %d\n", pipeFD);
        return NULL;
    }
    while(isRunning){
        ssize_t readSize = read(pipeFD, packet->buffer, MAX_BUF_MESSAGE);
        if(readSize > 0){
            // printf("Client got from fifo : %s", packet->buffer);
            formatedMessage = getFormatedPacket(packet);

            rc = sendto(*sdTemp, formatedMessage, packet->hostnameSize + MAX_BUF_MESSAGE, 0, (struct sockaddr*) &servAddr, sizeof(servAddr));
            // isWaitingForResponse = 1;
            formatedMessage[0] = '\0';
            if(rc < 0){
                printf("ERROR Client.c serverWritter : sendto function returned %d\n", rc);
            }
        }
    }

    free(formatedMessage);
    free(packet);

    return NULL;
}

void* serverListener(void* arg){
    int *sdTemp = (int*) arg;
    // sd = socket(AF_INET,SOCK_DGRAM,0);
    if(*sdTemp<0){
        FATAL("L26 : socket error");
    }

    char* listenerBuff = malloc(MAX_BUF);
    ssize_t receivedSize;
    while(isRunning){
        receivedSize = recvfrom(*sdTemp, listenerBuff, MAX_BUF, 0, (struct sockaddr *) &servAddr, &servLen);
        // printf("Received %lu\n", receivedSize);
        if(receivedSize > 0){
            // 
            printf("Client.c : received : '%s'\n", listenerBuff);
        }
    }

    free(listenerBuff);
    
    return NULL;
}

void connectToServer(){

    // Creating the pipe for messages
    mkfifo(FIFO_PATH, 0666);
    
    // Connecting to the socket
    sd = socket(AF_INET,SOCK_DGRAM,0);
    if(sd<0){
        FATAL("L26 : socket error");
    } 
    // printf("Socket established !\n");
    
    // Init values for the server
    servAddr.sin_family = AF_INET;
    servAddr.sin_addr.s_addr = htonl(INADDR_ANY);
    servAddr.sin_port = htons(LOCAL_SERVER_PORT);
    printf("Client serv info : %u:%d\n", servAddr.sin_addr.s_addr, servAddr.sin_port);
    
    // rc = bind(sd, (struct sockaddr*) &cliAddr, sizeof(cliAddr));
    // if(rc<0) FATAL("L32 : bind error");

    pthread_t writterThread;
    pthread_create(&writterThread, NULL, serverWritter, (void*) &sd);
    
    pthread_t readerThread;
    pthread_create(&readerThread, NULL, serverListener, (void*) &sd);

    // Only stop when both thread have stoped cleanly
    pthread_join(writterThread, NULL);
    pthread_join(readerThread, NULL);

    exit(0);
}


void sendMessage(int argc, char* argv[]){
    int writePipeFD = open(FIFO_PATH, O_WRONLY);
    if(writePipeFD < 0){
        printf("ERROR sendMessage : open function returned with the value %d\n", writePipeFD);
        return;
    }

    // type should have a size of 1, but just in case I use strlen
    size_t totalToMalloc = 0;
    for(int i = 2; i < argc; i++){
        totalToMalloc += strlen(argv[i]);
    }

    // printf("Got the totalToMalloc : %ld\n", totalToMalloc);

    char* concatenatedMessage = malloc(totalToMalloc + (argc - 1));
    concatenatedMessage[0] = '\0';

    // Append all the informations into concatenatedMessage
    // strcpy(concatenatedMessage, argv[2]);
    for(int i = 2; i < argc; i++){
        strcat(concatenatedMessage, argv[i]);
        if(i != argc - 1){
            strcat(concatenatedMessage, "$");
        }
        // strcat(concatenatedMessage, "$");

    }
    // strcat(concatenatedMessage, content);

    // Sent it to the server
    write(writePipeFD, concatenatedMessage, MAX_BUF_MESSAGE);
    free(concatenatedMessage);

    exit(0);
}

int main(int argc, char* argv[]){
    printf("Pid of client : %d\n", getpid());
    // if(argc >= 5){
    //     printf("Got .txt:\n%s\n", argv[4]);
    // }

    signal(SIGINT, safeExit);
    signal(SIGTERM, safeExit);
    
    // printf("argc=%d // argv=%s", argc, argv[2]);
    if(argc < 2){
        return 1;
    }
    
    char choice = *argv[1];
    switch(choice){
        case '1':{
            connectToServer();
            break;
        }
        // case '2':{
        //     serverWritter();
        // }
        // case '3':{
        //     // serverListener();
        // }
        case '4':{
            if(argc == 6){
                sendMessage(argc, argv);
            }else{
                printf(
                    "ERROR Client.c : sendMessage was ignored, expected 5 arguments got %d\n     Need to use format : %s 4 id_vote type command content\n"
                    , argc - 1, argv[0]
                );
                return 0;
            }
            break;
        }
        case '5':{
            if(argc == 4){
                sendMessage(argc, argv);
            }else{
                printf(
                    "ERROR Client.c : sendMessage was ignored, expected 4 arguments got %d\n     Need to use format : %s 5 type command\n"
                    , argc - 1, argv[0]
                );
                return 0;
            }
            break;
        }
        default:{
            printf("\nERROR Client.c : %s isn't a known flag\n", argv[1]);
            break;
        }
    }
    exit(0);
}