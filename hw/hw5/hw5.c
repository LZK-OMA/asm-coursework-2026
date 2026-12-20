/*=========================================================
 * hw5.c  --  作业五：递归求斐波那契数列
 *   F(0)=0, F(1)=1, F(n)=F(n-1)+F(n-2)
 *   用 __int128 保存结果，n 到 100 都不会溢出
 *   编译: gcc -O2 -Wall -o hw5c.exe hw5.c
 *   运行: hw5c
 *=========================================================*/
#include <stdio.h>

#define MAXN 101

static unsigned __int128 memo[MAXN];    /* 记忆表 */
static int done[MAXN];                  /* 标记算过没有 */

/* 递归求 F(n)，带记忆化 */
static unsigned __int128 fib(int n)
{
    if (n <= 1)
        return (unsigned __int128)n;
    if (done[n])
        return memo[n];
    memo[n] = fib(n - 1) + fib(n - 2);
    done[n] = 1;
    return memo[n];
}

/* 输出 128 位无符号数（printf 不支持） */
static void print128(unsigned __int128 v)
{
    char buf[64];
    int i = 0;

    if (v == 0) {
        putchar('0');
        return;
    }
    while (v > 0) {
        buf[i++] = (char)('0' + (int)(v % 10));
        v /= 10;
    }
    while (i-- > 0)
        putchar(buf[i]);
}

int main(void)
{
    int n;

    printf("n (1-100): ");
    if (scanf("%d", &n) != 1 || n < 1 || n > 100) {
        printf("bad input, need 1-100.\n");
        return 1;
    }

    printf("F(n) = ");
    print128(fib(n));
    printf("\n");
    return 0;
}
