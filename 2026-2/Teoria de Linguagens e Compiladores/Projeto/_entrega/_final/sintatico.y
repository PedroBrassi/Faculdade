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

%{
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

int yylex();
void yyerror(const char *);
extern FILE *yyin;

#include "utils.c"

static int nparametros;
static int topo_antes_funcao;
static int proximo_rotulo = 1;
static int tipo_declarado;
static int nglobais;
static int em_funcao;
static int nlocais;

static int endereco_variavel(int indice)
{
    int endereco = tabsimb[indice].end;

    if (indice >= nglobais &&
        indice <= topo_antes_funcao + nparametros) {
        endereco = endereco - nparametros - 2;
    }

    return endereco;
}

typedef struct {
    char nome[30];
    int rotulo;
    int quantidade_parametros;
    int tipo_retorno;
    int tipos_parametros[TAMTAB];
} Funcao;

static Funcao funcoes_declaradas[100];
static int total_funcoes;
static int funcao_atual;

static int busca_funcao(const char *nome)
{
    for (int i = 0; i < total_funcoes; i++) {
        if (strcmp(funcoes_declaradas[i].nome, nome) == 0)
            return i;
    }

    return -1;
}

%}

%token T_PROG
%token T_INICIO
%token T_FIM
%token T_LEIA
%token T_ESCREVA
%token T_ENQTO
%token T_FACA
%token T_FIMENQTO
%token T_SE
%token T_ENTAO
%token T_SENAO
%token T_FIMSE
%token T_ATRIB
%token T_VEZES
%token T_DIV
%token T_MAIS
%token T_MENOS
%token T_MAIOR
%token T_MENOR
%token T_IGUAL
%token T_E
%token T_OU
%token T_V
%token T_F
%token T_NAO
%token T_ABRE
%token T_FECHA
%token T_LOGICO
%token T_INTEIRO
%token T_FN
%token T_FIMFN
%token T_RETORNE

%token <numero> T_NUMERO
%token T_ABRE_FUNCAO
%token <nome> T_IDENTIF

%define parse.error custom

%left T_E T_OU
%left T_IGUAL
%left T_MAIOR T_MENOR
%left T_MAIS T_MENOS
%left T_VEZES T_DIV

%union {
    int numero;
    char nome[30];
    struct {
        int quantidade;
        int tipos[100];
    } lista;
}

%type <numero> tipo
%type <numero> expressao termo chamada

%type <lista> argumentos lista_argumentos

%%

programa
    : cabecalho
      { printf("\tINPP\n"); }
      variaveis
      {
          if (nglobais > 0)
              printf("\tAMEM\t%d\n", nglobais);
          printf("\tDSVS\tL0\n");
      }
      funcoes
      { printf("L0\tNADA\n"); }
      T_INICIO lista_comandos T_FIM
      {
          if (nglobais > 0)
              printf("\tDMEM\t%d\n", nglobais);
          printf("\tFIMP\n");
      }
    ;

cabecalho
    : T_PROG T_IDENTIF
    ;

variaveis
    : %empty
    | declaracao_variaveis
    ;

funcao
    : T_FN tipo T_IDENTIF T_ABRE_FUNCAO
      {
          topo_antes_funcao = topotab;
          nparametros = 0;
          em_funcao = 1;
          nlocais = 0;
          if (busca_funcao($3) >= 0) {
              fprintf(stderr, "Funcao ja declarada: %s\n", $3);
              YYABORT;
          }

          if ((size_t)total_funcoes >=
              sizeof funcoes_declaradas / sizeof funcoes_declaradas[0]) {
              fprintf(stderr, "Tabela de funcoes cheia.\n");
              YYABORT;
          }

          funcao_atual = total_funcoes;
          strcpy(funcoes_declaradas[funcao_atual].nome, $3);
          funcoes_declaradas[funcao_atual].rotulo = proximo_rotulo++;
          funcoes_declaradas[funcao_atual].tipo_retorno = $2;
          total_funcoes++;
      }
      parametros T_FECHA
      {
          funcoes_declaradas[funcao_atual].quantidade_parametros = nparametros;
          printf("L%d\tENSP\n", funcoes_declaradas[funcao_atual].rotulo);
      }
      variaveis
      { if (nlocais > 0) printf("\tAMEM\t%d\n", nlocais); }
      T_INICIO lista_comandos T_FIMFN
      {
          /* Remove os parâmetros e as variáveis locais da tabela ao sair da função. */
          topotab = topo_antes_funcao;
          em_funcao = 0;
      }
    ;

funcoes
    : %empty
    | funcao funcoes
    ;

parametros
    : %empty
    | lista_parametros
    ;

declaracao_variaveis
    : declaracao
    | declaracao_variaveis declaracao
    ;

declaracao
    : tipo
      { tipo_declarado = $1; }
      lista_variaveis
    ;

tipo
    : T_LOGICO  { $$ = LOG; }
    | T_INTEIRO { $$ = INT; }
    ;

lista_variaveis
    : lista_variaveis T_IDENTIF
      {
          tiptab variavel;
          strcpy(variavel.nome, $2);
          variavel.tipo = tipo_declarado;
          if (em_funcao) {
              variavel.end = nlocais;
              nlocais++;
          } else {
              variavel.end = nglobais;
              nglobais++;
          }
          int primeiro = em_funcao ? topo_antes_funcao + 1 : 0;
          if (!inseresimbolo(variavel, primeiro)) {
              YYABORT;
          }
      }
    | T_IDENTIF
      {
          tiptab variavel;
          strcpy(variavel.nome, $1);
          variavel.tipo = tipo_declarado;
          if (em_funcao) {
              variavel.end = nlocais;
              nlocais++;
          } else {
              variavel.end = nglobais;
              nglobais++;
          }
          int primeiro = em_funcao ? topo_antes_funcao + 1 : 0;
          if (!inseresimbolo(variavel, primeiro)) {
              YYABORT;
          }
      }
    ;

lista_comandos
    : %empty
    | comando lista_comandos
    ;

lista_parametros
    : tipo T_IDENTIF
      {
          tiptab parametro;

          strcpy(parametro.nome, $2);
          parametro.tipo = $1;
          parametro.end = nparametros;

          if (!inseresimbolo(parametro, topo_antes_funcao + 1)) {
              YYABORT;
          }
          funcoes_declaradas[funcao_atual].tipos_parametros[nparametros] = parametro.tipo;
          nparametros++;
      }
    | lista_parametros tipo T_IDENTIF
      {
          tiptab parametro;

          strcpy(parametro.nome, $3);
          parametro.tipo = $2;
          parametro.end = nparametros;

          if (!inseresimbolo(parametro, topo_antes_funcao + 1)) {
              YYABORT;
          }
          funcoes_declaradas[funcao_atual].tipos_parametros[nparametros] = parametro.tipo;
          nparametros++;
      }
    ;

comando
    : leitura
    | escrita
    | repeticao
    | selecao
    | atribuicao
    | retorno
    ;

leitura
    : T_LEIA T_IDENTIF
      {
          int indice = buscasimbolo($2);
          if (indice < 0) {
              YYABORT;
          }

          printf("\tLEIA\n");
          printf("\tARZG\t%d\n", tabsimb[indice].end);
      }
    ;

escrita
    : T_ESCREVA expressao
    { printf("\tESCR\n"); }
    ;

retorno
    : T_RETORNE
      {
          if (!em_funcao) {
              fprintf(stderr, "retorne fora de funcao.\n");
              YYABORT;
          }
      }
      expressao[valor]
      {
          if ($valor != funcoes_declaradas[funcao_atual].tipo_retorno) {
          fprintf(stderr, "Tipo de retorno incompativel em %s.\n",
                  funcoes_declaradas[funcao_atual].nome);
          YYABORT;
          }
            /* O espaço do retorno fica antes dos parâmetros e dos dois dados de controle. */
            printf("\tARZL\t%d\n", -(nparametros + 3));
          if (nlocais > 0)
              printf("\tDMEM\t%d\n", nlocais);
          printf("\tRTSP\t%d\n", nparametros);
      }
    ;

repeticao
    : T_ENQTO
      <numero>{
          $$ = proximo_rotulo++;
          printf("L%d\tNADA\n", $$);
      }[rotulo_inicio]
      expressao T_FACA
      <numero>{
          $$ = proximo_rotulo++;
          printf("\tDSVF\tL%d\n", $$);
      }[rotulo_saida]
      lista_comandos T_FIMENQTO
      {
          printf("\tDSVS\tL%d\n", $rotulo_inicio);
          printf("L%d\tNADA\n", $rotulo_saida);
      }
    ;

selecao
    : T_SE expressao T_ENTAO
      <numero>{
          $$ = proximo_rotulo++;
          printf("\tDSVF\tL%d\n", $$);
      }[rotulo_senao]
      lista_comandos T_SENAO
      <numero>{
          $$ = proximo_rotulo++;
          printf("\tDSVS\tL%d\n", $$);
          printf("L%d\tNADA\n", $rotulo_senao);
      }[rotulo_fim]
      lista_comandos T_FIMSE
      {
          printf("L%d\tNADA\n", $rotulo_fim);
      }
    ;

atribuicao
    : T_IDENTIF T_ATRIB expressao
      {
          int indice = buscasimbolo($1);
          if (indice < 0) {
              YYABORT;
          }

          int endereco = endereco_variavel(indice);
          if (indice < nglobais) {
              printf("\tARZG\t%d\n", endereco);
          } else {
              printf("\tARZL\t%d\n", endereco);
          }
      }
    ;

expressao
    : expressao T_VEZES expressao
      {
          printf("\tMULT\n");
          $$ = INT;
      }
    | expressao T_DIV expressao
      {
          printf("\tDIVI\n");
          $$ = INT;
      }
    | expressao T_MAIS expressao
      {
          printf("\tSOMA\n");
          $$ = INT;
      }
    | expressao T_MENOS expressao
      {
          printf("\tSUBT\n");
          $$ = INT;
      }
    | expressao T_MAIOR expressao
      {
          printf("\tCMMA\n");
          $$ = LOG;
      }
    | expressao T_MENOR expressao
      {
          printf("\tCMME\n");
          $$ = LOG;
      }
    | expressao T_IGUAL expressao
      {
          printf("\tCMIG\n");
          $$ = LOG;
      }
    | expressao T_E expressao
      {
          printf("\tCONJ\n");
          $$ = LOG;
      }
    | expressao T_OU expressao
      {
          printf("\tDISJ\n");
          $$ = LOG;
      }
    | termo
      { $$ = $1; }
    ;

termo
    : T_IDENTIF
      {
          int indice = buscasimbolo($1);
          if (indice < 0) {
              YYABORT;
      }

          if (indice < nglobais) {
          printf("\tCRVG\t%d\n", tabsimb[indice].end);
          } else {
              int endereco = endereco_variavel(indice);
          printf("\tCRVL\t%d\n", endereco);
      }
          $$ = tabsimb[indice].tipo;
      }
    | T_NUMERO
      {
          printf("\tCRCT\t%d\n", $1);
          $$ = INT;
      }
    | T_V
      {
          printf("\tCRCT\t1\n");
          $$ = LOG;
      }
    | T_F
      {
          printf("\tCRCT\t0\n");
          $$ = LOG;
      }
    | T_NAO termo
      {
          printf("\tNEGA\n");
          $$ = LOG;
      }
    | T_ABRE expressao T_FECHA
      { $$ = $2; }
    | chamada
      { $$ = $1; }
    ;

chamada
    : T_IDENTIF T_ABRE_FUNCAO
      { printf("\tAMEM\t1\n"); }
      argumentos[args] T_FECHA
      {
          int indice = busca_funcao($1);
          if (indice < 0) {
              fprintf(stderr, "Funcao nao declarada: %s\n", $1);
              YYABORT;
          }

          int esperado = funcoes_declaradas[indice].quantidade_parametros;
          int recebido = $[args].quantidade;

          if (recebido != esperado) {
              fprintf(stderr, "%s espera %d argumento(s), recebeu %d.\n",
                      $1, esperado, recebido);
              YYABORT;
          }

          for (int i = 0; i < recebido; i++) {
              if ($[args].tipos[i] != funcoes_declaradas[indice].tipos_parametros[i]) {
                  fprintf(stderr, "Tipo incompativel no argumento %d de %s.\n",
                          i + 1, $1);
                  YYABORT;
              }
          }

          printf("\tSVCP\n");
          printf("\tDSVS\tL%d\n", funcoes_declaradas[indice].rotulo);
          $$ = funcoes_declaradas[indice].tipo_retorno;
      }
    ;

argumentos
    : %empty
      { $$.quantidade = 0; }
    | lista_argumentos
      { $$ = $1; }
    ;

lista_argumentos
    : expressao
      {
          $$.quantidade = 1;
          $$.tipos[0] = $1;
      }
    | lista_argumentos expressao
      {
          $$ = $1;
          if ((size_t)$$.quantidade >= sizeof $$.tipos / sizeof $$.tipos[0]) {
              fprintf(stderr, "Argumentos demais.\n");
              YYABORT;
          }
          $$.tipos[$$.quantidade] = $2;
          $$.quantidade++;
      }
    ;

%%

#include "lexico.c"

void yyerror(const char *mensagem)
{
    fprintf(stderr, "Erro Interno: %s\n", mensagem);
}

static const char *nome_token(yysymbol_kind_t token)
{
    static const char *nomes[] = {
        [YYSYMBOL_T_PROG]      = "programa",
        [YYSYMBOL_T_INICIO]    = "início",
        [YYSYMBOL_T_FIM]       = "fim",
        [YYSYMBOL_T_IDENTIF]   = "identificador",
        [YYSYMBOL_T_LEIA]      = "leia",
        [YYSYMBOL_T_ESCREVA]   = "escreva",
        [YYSYMBOL_T_ENQTO]     = "enquanto",
        [YYSYMBOL_T_FACA]      = "faça",
        [YYSYMBOL_T_FIMENQTO]  = "fim-enquanto",
        [YYSYMBOL_T_SE]        = "se",
        [YYSYMBOL_T_ENTAO]     = "então",
        [YYSYMBOL_T_SENAO]     = "senão",
        [YYSYMBOL_T_FIMSE]     = "fim-se",
        [YYSYMBOL_T_ATRIB]     = "atribuição",
        [YYSYMBOL_T_VEZES]     = "'*'",
        [YYSYMBOL_T_DIV]       = "'/'",
        [YYSYMBOL_T_MAIS]      = "'+'",
        [YYSYMBOL_T_MENOS]     = "'-'",
        [YYSYMBOL_T_MAIOR]     = "'>'",
        [YYSYMBOL_T_MENOR]     = "'<'",
        [YYSYMBOL_T_IGUAL]     = "'='",
        [YYSYMBOL_T_E]         = "e",
        [YYSYMBOL_T_OU]        = "ou",
        [YYSYMBOL_T_V]         = "verdadeiro",
        [YYSYMBOL_T_F]         = "falso",
        [YYSYMBOL_T_NUMERO]    = "número",
        [YYSYMBOL_T_NAO]       = "não",
        [YYSYMBOL_T_ABRE]      = "'('",
        [YYSYMBOL_T_FECHA]     = "')'",
        [YYSYMBOL_T_LOGICO]    = "lógico",
        [YYSYMBOL_T_INTEIRO]   = "inteiro"
    };

    if (token >= 0 &&
        token < sizeof(nomes) / sizeof(nomes[0]) &&
        nomes[token] != NULL)
        return nomes[token];

    return "símbolo desconhecido";
}

static int yyreport_syntax_error(const yypcontext_t *ctx)
{
    yysymbol_kind_t token;
    yysymbol_kind_t expected[10];

    token = yypcontext_token(ctx);

    fprintf(stderr, "Erro de sintaxe.\n");
    fprintf(stderr, "  Símbolo encontrado: %s\n",
            nome_token(token));

    fprintf(stderr, "  Símbolos esperados: ");

    int n = yypcontext_expected_tokens(ctx, expected, 10);

    for (int i = 0; i < n; i++) {
        if (i > 0)
            fprintf(stderr, ", ");

        fprintf(stderr, "%s", nome_token(expected[i]));
    }
    fprintf(stderr, "\n\n");
    return 0;
}

int main(int argc, char *argv[]) {
    if (argc < 2) {
        printf("Uso:\n \t%s <nomeprog.simples>\n\n", argv[0]);
        exit(20);
    }
    const char *nome = argv[1];
    const char extensao[] = ".simples";
    size_t tamanho = strlen(nome);
    size_t tamanho_extensao = sizeof extensao - 1;

    yyin = fopen(nome, "r");

    if (yyin == NULL &&
        (tamanho < tamanho_extensao ||
        strcmp(nome + tamanho - tamanho_extensao, extensao) != 0)) {
        char *nome_com_extensao = malloc(tamanho + sizeof extensao);
        if (nome_com_extensao == NULL) {
            fprintf(stderr, "Memoria insuficiente.\n");
            return 1;
        }

        strcpy(nome_com_extensao, nome);
        strcat(nome_com_extensao, extensao);
        yyin = fopen(nome_com_extensao, "r");
        free(nome_com_extensao);
    }

    if (yyin == NULL) {
        fprintf(stderr, "Nao foi possivel abrir '%s'.\n", nome);
        return 1;
    }

    int resultado = yyparse();
    fclose(yyin);
    return resultado;
}
