%code requires {
    #include "sem.h"
}
%{
    #include <stdio.h>
    #include "errors.h"

    int yylex(void);
    void yyerror(const char *msg);
    extern int yylineno;
%}
/*to track err pos*/
%locations
/*produce more info syntax err mess*/
%define parse.error verbose
/*kind of value each token carry*/
%union {
    char *str;
    int ival;
    float fval;
    char cval;
    Type type;
}
%token HAJIME MATTE /*"hajime" ,"matte" */
%token T_INT T_FLOAT T_STRING T_CHAR T_VOID /* "Soto","Uchi","Kochi","Chi","Void"  */
%token PRINT READ IF ELSE LOOP BREAK RETURN END /*"Kiai","Ukemi","Renrakuwaza","Kaeshi" ,"Tomoe-nage","Kuzushi","Seoi-nage","Osaekomi"*/
%token AND OR NOT CAST INC DEC /*and,or,not,/tai_otchi/,/+,/-*/
%token OPENPARENTH CLOSEPARENTH BAR OPENGR CLOSEGR /* ^_ , _^,|,(,) */ /* FIX 1: comment was not closed, it swallowed the next %token line */
%token DECLAREINIT ASSIGN /* : , ~ */
%token EQ NE GE LE GT LT PLUS MINUS STAR SLASH MOD
%token <str>  IDENT STRING_LIT
%token <ival> INT_LIT
%token <fval> FLOAT_LIT
%token <cval> CHAR_LIT

/*value type of non-terminal symbol*/
%type <type> type expr call

%nonassoc BARE_RETURN
%nonassoc IDENT

/*
  OR < AND < EQ < PLUS < STAR < NOT < CAST
  in case of (aorb)==c
 */
%left  OR
%left  AND
%nonassoc EQ NE LT GT LE GE
%left  PLUS MINUS
%left  STAR SLASH MOD
/*Not(Not A)*/
%right NOT
%left  CAST

%%

program:
    functions HAJIME { sem_main_begin(); }
    stmts MATTE      { sem_main_end(); }
    ;

functions : /* empt */ | functions function ;

function:
    type IDENT OPENPARENTH { sem_func_begin($1, $2, @2.first_line); }
    params CLOSEPARENTH stmts END
    { sem_func_end(@8.first_line); } /* FIX 2: the mid-rule action counts as a symbol, so END is @8 not @7 */
    ;

params : /* empt */ | param_list ;

param_list:
    type IDENT                     { sem_param($1, $2, @2.first_line); }
    | param_list BAR type IDENT      { sem_param($3, $4, @4.first_line); }
    ;
/*converts that keyword into an internal Type value "sem.c"*/
type:
    T_INT    { $$ = TY_INT; }
    | T_FLOAT  { $$ = TY_FLOAT; }
    | T_STRING { $$ = TY_STRING; }
    | T_CHAR   { $$ = TY_CHAR; }
    | T_VOID   { $$ = TY_VOID; }
    ;
stmts : /* empty */ | stmts stmt ;

stmt:
    type IDENT DECLAREINIT expr   { sem_declare($1, $2, $4, @2.first_line); }
    | IDENT ASSIGN expr             { sem_assign($1, $3, @1.first_line); }
    | IDENT INC                     { sem_incdec($1, 1, @1.first_line); }
    | IDENT DEC                     { sem_incdec($1, 0, @1.first_line); }
    | PRINT expr                    { sem_print($2, @1.first_line); }
    | READ IDENT                    { sem_read($2, @1.first_line); }
    | BREAK                         { sem_break(@1.first_line); }
    | RETURN expr                   { sem_return($2, 1, @1.first_line); }
    | RETURN %prec BARE_RETURN      { sem_return(TY_VOID, 0, @1.first_line); }
    | call
    | IF OPENPARENTH expr CLOSEPARENTH { sem_condition($3, @3.first_line); }
      stmts else_part END
    | LOOP OPENPARENTH expr CLOSEPARENTH
      { sem_condition($3, @3.first_line); sem_loop_enter(); }
      stmts END
      { sem_loop_leave(); }
    ;

else_part : /* empt */ | ELSE stmts ;
call:
    IDENT OPENPARENTH { sem_call_begin($1, @1.first_line); }
    args CLOSEPARENTH { $$ = sem_call_end(@1.first_line); }
    ;
args : /* empt */ | arg_list ;
arg_list:
    expr                          { sem_call_arg($1, @1.first_line); }
    | arg_list BAR expr             { sem_call_arg($3, @3.first_line); }
    ;

expr:
    expr PLUS  expr  { $$ = sem_binop(OP_ADD, $1, $3, @2.first_line); }
    | expr MINUS expr  { $$ = sem_binop(OP_SUB, $1, $3, @2.first_line); }
    | expr STAR  expr  { $$ = sem_binop(OP_MUL, $1, $3, @2.first_line); }
    | expr SLASH expr  { $$ = sem_binop(OP_DIV, $1, $3, @2.first_line); }
    | expr MOD   expr  { $$ = sem_binop(OP_MOD, $1, $3, @2.first_line); }
    | expr LT expr     { $$ = sem_binop(OP_LT,  $1, $3, @2.first_line); }
    | expr GT expr     { $$ = sem_binop(OP_GT,  $1, $3, @2.first_line); }
    | expr LE expr     { $$ = sem_binop(OP_LE,  $1, $3, @2.first_line); }
    | expr GE expr     { $$ = sem_binop(OP_GE,  $1, $3, @2.first_line); }
    | expr EQ expr     { $$ = sem_binop(OP_EQ,  $1, $3, @2.first_line); }
    | expr NE expr     { $$ = sem_binop(OP_NE,  $1, $3, @2.first_line); }
    | expr AND expr    { $$ = sem_binop(OP_AND, $1, $3, @2.first_line); }
    | expr OR  expr    { $$ = sem_binop(OP_OR,  $1, $3, @2.first_line); }
    | NOT expr         { $$ = sem_not($2, @1.first_line); }
    | expr CAST type   { $$ = sem_cast($1, $3, @2.first_line); }
    | OPENGR expr CLOSEGR { $$ = $2; }
    | call             { $$ = $1; }
    | IDENT            { $$ = sem_ident($1, @1.first_line); }
    | INT_LIT          { $$ = TY_INT; }
    | FLOAT_LIT        { $$ = TY_FLOAT; }
    | STRING_LIT       { $$ = TY_STRING; }
    | CHAR_LIT         { $$ = TY_CHAR; }
    ;
%%
void yyerror(const char *msg) {
    report_error(yylineno, "%s", msg);
}