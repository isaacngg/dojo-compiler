.PHONY: test clean conflicts

CC      = gcc
BISON   = win_bison
FLEX    = win_flex
CFLAGS  = -Wall -g -I.
OBJS    = parser.tab.o lex.yy.o main.o sem.o symtab.o errors.o

dojo.exe: $(OBJS)
	$(CC) $(CFLAGS) -o $@ $(OBJS)


parser.tab.c parser.tab.h: parser.y sem.h
	$(BISON) -d -v -o parser.tab.c parser.y


lex.yy.c: lexer.l parser.tab.h
	$(FLEX) -o lex.yy.c lexer.l


%.o: %.c
	$(CC) $(CFLAGS) -c $< -o $@

main.o sem.o symtab.o errors.o parser.tab.o lex.yy.o: sem.h errors.h symtab.h

test: dojo.exe
	bash ./tests/run_tests.sh

conflicts: parser.y sem.h
	$(BISON) -d -v -o parser.tab.c parser.y
	grep -ci conflict parser.output || true

clean:
	del /Q dojo.exe *.o parser.tab.c parser.tab.h parser.output lex.yy.c 2>NUL