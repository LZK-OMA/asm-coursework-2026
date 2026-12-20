/*=========================================================
 * hw6.c  --  作业六：输出日历
 *   输入年份(1900~2099)和月份(1~12)，输出该月月历
 *   编译: gcc -O0 -Wall -o hw6c.exe hw6.c
 *   运行: hw6c
 *=========================================================*/
#include <stdio.h>

static const char *mon_name[12] = {
    "January", "February", "March",     "April",   "May",      "June",
    "July",    "August",   "September", "October", "November", "December"
};

/* 闰年判断 */
static int is_leap(int y)
{
    return (y % 400 == 0) || (y % 4 == 0 && y % 100 != 0);
}

/* 某年某月有多少天 */
static int days_in(int y, int m)
{
    static const int t[12] = { 31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31 };

    if (m == 2 && is_leap(y))
        return 29;
    return t[m - 1];
}

/* 某年某月 1 号是星期几：0=星期日 */
static int weekday(int y, int m)
{
    int d = 0, i;

    for (i = 1900; i < y; i++)          /* 整年累加 */
        d += 365 + is_leap(i);
    for (i = 1; i < m; i++)             /* 整月累加 */
        d += days_in(y, i);
    return (d + 1) % 7;                 /* 1900-01-01 是星期一 */
}

int main(void)
{
    int y, m, w, d, col;

    printf("Please input year (1900-2099): ");
    if (scanf("%d", &y) != 1 || y < 1900 || y > 2099) {
        printf("bad input.\n");
        return 1;
    }
    printf("Please input month (1-12): ");
    if (scanf("%d", &m) != 1 || m < 1 || m > 12) {
        printf("bad input.\n");
        return 1;
    }

    w = weekday(y, m);

    printf("\n%d  %s\n", y, mon_name[m - 1]);
    printf("Su Mo Tu We Th Fr Sa\n");

    for (d = 0; d < w; d++)             /* 1 号前面的空格 */
        printf("   ");
    col = w;
    for (d = 1; d <= days_in(y, m); d++) {
        printf("%2d ", d);
        if (++col == 7) {
            printf("\n");
            col = 0;
        }
    }
    if (col)
        printf("\n");
    return 0;
}
