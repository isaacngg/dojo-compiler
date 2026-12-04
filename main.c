#include <stdio.h>
#include "sem.h"
#include "errors.h"

extern FILE *yyin;
int yyparse(void);

int main(int argc, char **argv) {
    if (argc < 2) { fprintf(stderr, "Usage: ./dojo file.dojo\n"); return 2; }
    yyin = fopen(argv[1], "r");
    if (!yyin) { perror(argv[1]); return 2; }

    sem_init();
    int syntax_failed = yyparse();
    int sem_failed = sem_finish();
    // 1 if any error was reported (lexer, parser or semantic)
    fclose(yyin);

    if (syntax_failed || sem_failed) return 1;
    printf("OK\n");
    return 0;
}
