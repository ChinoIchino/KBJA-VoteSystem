// #include <sys/types.h>
// #include <sys/stat.h>
// #include <fcntl.h>
#include <sys/socket.h>
#include <netinet/in.h>
#include <arpa/inet.h>
#include <netdb.h>
#include <stdio.h>
#include <unistd.h> /* close() */
// #include <string.h> /* memset() */
#include <stdlib.h>
#define FATAL(m)   \
    {              \
        perror(m); \
        exit(1);   \
    }
#define LOCAL_SERVER_PORT 21121
#define MAX_BUF 10000
#define MAX_NOM 100
int main(int argc, char *argv[])
{
    int sd, rc, cliLen;
    struct sockaddr_in cliAddr, servAddr;
    char buff[MAX_BUF];
    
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
        rc = recvfrom(sd, buff, MAX_BUF, 0, (struct sockaddr *) &cliAddr, &cliLen);
        if(rc < 0){
            printf("Houla\n");
        }
        if(buff[0] != '\0'){
            printf("RECU : '%s'\n", buff);
            buff[0] = '\0';

            sendto(sd, &testMessage, MAX_BUF, 0, (struct sockaddr*) &cliAddr, sizeof(cliAddr));
        }
    }
    close(sd);
    return 0;
}