#ifndef ERRORS_H
#define ERRORS_H

/* prints "Line N: message" on stderr and counts the error */
void report_error(int line, const char *fmt, ...);
int  error_count(void);

#endif
