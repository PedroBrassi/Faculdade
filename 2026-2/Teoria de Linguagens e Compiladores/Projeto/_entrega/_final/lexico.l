 /*+--------------------------------------------------------------------
 | UNIFAL-MG - Universidade Federal de Alfenas
 | Bacharelado em Ciência da Computação
 |
 | Trabalho   : Função com retorno
 | Disciplina : Teoria de Linguagens e Compiladores
 | Professor  : Luiz Eduardo da Silva
 | Aluno      : Pedro Brassi Luccas
 | Matrícula  : 2022.2.08.009
 | Data       : 05/12/2026
 +--------------------------------------------------------------------*/

identificador [a-zA-Z]([a-zA-Z0-9])*
numero [0-9]+
espaco [ \t]+
novalinha [\n]

%x coment
%x apos_identificador

%{
    int nlin = 1;
%}

%%
programa      return (T_PROG);
inicio        return (T_INICIO);
fimprograma   return (T_FIM);
leia          return (T_LEIA);
escreva       return (T_ESCREVA);
se            return (T_SE);
entao         return (T_ENTAO);
senao         return (T_SENAO);
fimse         return (T_FIMSE);
enquanto      return (T_ENQTO);
fimenquanto   return (T_FIMENQTO);
inteiro       return (T_INTEIRO);
logico        return (T_LOGICO);

"+"          return (T_MAIS);
"-"          return (T_MENOS);
"*"          return (T_VEZES);
"<-"         return (T_ATRIB);
div          return (T_DIV);
">"          return (T_MAIOR);
"<"          return (T_MENOR);
"="          return (T_IGUAL);
e            return (T_E);
ou           return (T_OU);
nao          return (T_NAO);
"("          return (T_ABRE);
")"          return (T_FECHA);

"V"          return (T_V);
"F"          return (T_F);

"//".*          ;
"/*"            BEGIN(coment);
<coment>"*/"    BEGIN(INITIAL);
<coment>.       ;
<coment>\n      nlin++;

faca         return (T_FACA);
fn           return (T_FN);
fimfn        return (T_FIMFN);
retorne      return (T_RETORNE);

{identificador} {
    if ((size_t)yyleng >= sizeof yylval.nome)
        return YYUNDEF;

    memcpy(yylval.nome, yytext, (size_t)yyleng + 1);
    BEGIN(apos_identificador);
    return T_IDENTIF;
}
{numero}          { yylval.numero = atoi(yytext); return T_NUMERO; }
{espaco}          ;
{novalinha}       nlin++;

    /* Distingue o parêntese colado ao identificador do parêntese de uma expressão. */
<apos_identificador>"("    { BEGIN(INITIAL); return T_ABRE_FUNCAO; }
<apos_identificador>(.|\n) { BEGIN(INITIAL); yyless(0); }

%%

int yywrap() { return 1; }
