unsigned long long sum(const unsigned long long *a) //we will have the input array have unsigned integers
{
    unsigned long long total = 0;
    for (unsigned i = 0; i < 16; ++i)
    {
        total += a[i]; //finds the sum of the elements in the array
    }
    return total;
}