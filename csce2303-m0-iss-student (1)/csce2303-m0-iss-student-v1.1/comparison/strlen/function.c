unsigned measured(const char *s) 
{
    const char *p = s;
    while (*p != '\0') //continues until we reach the null
    {
        ++p;
    }
    return (unsigned)(p - s); //casts to an unsigned integer to get the length of the string
}