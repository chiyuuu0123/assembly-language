#include <stdint.h>
#include <stdio.h>

enum { ROW_COUNT = 21, ROW_SIZE = 16, INCOME = 5, EMPLOYEES = 10, AVERAGE = 13 };

static const uint32_t incomes[ROW_COUNT] = {
    16,22,382,1356,2390,8000,16000,24486,50065,97479,140417,197514,
    345980,590827,803530,1183000,1843000,2759000,3753000,4649000,5937000
};
static const uint16_t employees[ROW_COUNT] = {
    3,7,9,13,28,38,130,220,476,778,1001,1442,2258,2793,4037,5635,8226,
    11542,14430,15257,17800
};

static void put_le(unsigned char *field, uint32_t value, unsigned width)
{
    unsigned i;
    for (i = 0; i < width; ++i) {
        field[i] = (unsigned char)value;
        value >>= 8;
    }
}

static uint32_t get_le(const unsigned char *field, unsigned width)
{
    uint32_t value = 0;
    while (width) {
        value = (value << 8) | field[--width];
    }
    return value;
}

static int build_table(unsigned char table[ROW_COUNT][ROW_SIZE])
{
    unsigned i;
    for (i = 0; i < ROW_COUNT; ++i) {
        unsigned char *row = table[i];
        uint32_t average;
        char year[5];
        unsigned j;
        if (!employees[i]) {
            return 0;
        }
        average = incomes[i] / employees[i];
        if (average > UINT16_MAX) {
            return 0;
        }
        snprintf(year, sizeof year, "%u", 1975U + i);
        for (j = 0; j < 4; ++j) {
            row[j] = (unsigned char)year[j];
        }
        row[4] = row[9] = row[12] = row[15] = ' ';
        put_le(row + INCOME, incomes[i], 4);
        put_le(row + EMPLOYEES, employees[i], 2);
        put_le(row + AVERAGE, average, 2);
    }
    return 1;
}

int main(void)
{
    unsigned char table[ROW_COUNT][ROW_SIZE];
    unsigned i;
    if (!build_table(table)) {
        fputs("Invalid table: zero employees or average exceeds one word.\n", stderr);
        return 1;
    }
    for (i = 0; i < ROW_COUNT; ++i) {
        const unsigned char *row = table[i];
        printf("%.4s        %-12lu%-12u%u\n", (const char *)row,
               (unsigned long)get_le(row + INCOME, 4),
               (unsigned)get_le(row + EMPLOYEES, 2),
               (unsigned)get_le(row + AVERAGE, 2));
    }
    return 0;
}
