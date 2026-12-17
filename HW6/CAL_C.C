#include <stdio.h>
#include <string.h>

static const int month_days[] = {31,28,31,30,31,30,31,31,30,31,30,31};
static const char *const month_names[] = {
    "January", "February", "March", "April", "May", "June",
    "July", "August", "September", "October", "November", "December"
};

static int read_number(const char *prompt, const char *error, int low, int high)
{
    char line[128];
    for (;;) {
        size_t i, len;
        int value = 0;
        fputs(prompt, stdout);
        fflush(stdout);
        if (!fgets(line, sizeof line, stdin)) {
            return 0;
        }
        len = strcspn(line, "\n");
        if (line[len] == '\0' && !feof(stdin)) {
            int ch;
            do { ch = getchar(); } while (ch != '\n' && ch != EOF);
        } else if (len >= 1 && len <= 4) {
            for (i = 0; i < len && line[i] >= '0' && line[i] <= '9'; ++i) {
                value = value * 10 + line[i] - '0';
            }
            if (i == len && value >= low && value <= high) {
                return value;
            }
        }
        puts(error);
    }
}

static int days_in_month(int year, int month)
{
    int leap = year % 4 == 0 && (year % 100 != 0 || year % 400 == 0);
    return month_days[month - 1] + (month == 2 && leap);
}

static int first_weekday(int year, int month)
{
    int previous = year - 1;
    int offset = year - 1899 + previous / 4 - previous / 100 + previous / 400 - 460;
    int m;
    for (m = 1; m < month; ++m) {
        offset += days_in_month(year, m);
    }
    return offset % 7;
}

static void print_calendar(int year, int month)
{
    int col = first_weekday(year, month);
    int last = days_in_month(year, month);
    int day, i;
    printf("\n%d  %s\n", year, month_names[month - 1]);
    puts("Su Mo Tu We Th Fr Sa");
    for (i = 0; i < col; ++i) {
        fputs("   ", stdout);
    }
    for (day = 1; day <= last; ++day) {
        printf("%2d", day);
        if (day == last || col == 6) {
            putchar('\n');
            col = 0;
        } else {
            putchar(' ');
            ++col;
        }
    }
}

int main(void)
{
    int year = read_number("Please input year (1900-2099): ", "Invalid year.", 1900, 2099);
    int month;
    if (!year) {
        return 1;
    }
    month = read_number("Please input month (1-12): ", "Invalid month.", 1, 12);
    if (!month) {
        return 1;
    }
    print_calendar(year, month);
    return 0;
}
