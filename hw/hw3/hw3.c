/*=========================================================
 * hw3.c  --  作业三：求和
 *   1) 1+2+...+100 并输出
 *   2) 输入 1~100 的 n，求 1+2+...+n 并输出
 *   编译: gcc -O0 -Wall -o sumc.exe hw3.c
 *   运行: sumc
 *=========================================================*/
#include <stdio.h>

int main(void)
{
    int i, n, sum;

    /* ---- 第一部分：1+2+...+100 ---- */
    sum = 0;
    for (i = 1; i <= 100; i++)
        sum += i;
    printf("%d\n", sum);

    /* ---- 第二部分：输入 n，求 1+2+...+n ---- */
    printf("n (1-100): ");
    if (scanf("%d", &n) != 1)
        return 1;
    if (n < 1 || n > 100) {
        printf("bad input\n");
        return 1;
    }

    sum = 0;
    for (i = 1; i <= n; i++)
        sum += i;
    printf("%d\n", sum);

    return 0;
}
