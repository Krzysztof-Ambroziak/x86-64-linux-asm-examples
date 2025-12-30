# ASM Program Examples
Welcome to the repository containing various low-level programming examples written in FASM assembly language for the 64-bit Linux environment.

These programs focus on utilizing syscalls and optimizing register usage to solve common algorithmic problems efficiently.

### Architecture and tools
* **Format:** ELF64 executable
* **Architecture:** x86-64
* **Operating System:** Linux
* **Assembler:** FASM (Flat Assembler)

### Compilation and Execution
#### 1. Assembly
```bash
fasm <filename>.asm
```
#### 2. Execution
```bash
./filename
```
or
```bash
chmod a+x ./filename
./filename
```

### System Calls Used
The program relies on the following Linux system calls:
1. [read()](https://man7.org/linux/man-pages/man2/read.2.html) (syscall 0): Used to read characters from the standard input (`stdin`, file descriptor 0) into the buffer.
2. [write()](https://man7.org/linux/man-pages/man2/write.2.html) (syscall 1): Used to display the prompt and the final reversed string to the standard output (`stdout`, file descriptor 1).
3. [exit()](https://man7.org/linux/man-pages/man2/exit.2.html) (syscall 60): Used to terminate the program execution.

## CharSwap: String Reversal using In-Place Swap
This program reads a string of characters (e.g., a multi-digit number) from standard input and reverses its order using an in-place swap algorithm. The implementation is highly optimized to minimize memory access.

### Computational Complexity
The solution operates on the input string of length $m$ (number of characters read).
|Metric               |Complexity|Description|
|---------------------|----------|-----------|
|Time&nbsp;Complexity |$O(m)$    |The program iterates exactly $m/2$ times, making the execution time linearly dependent on the input size $m$.|
|Space&nbsp;Complexity|$O(1)$    |Memory usage is constant, defined by the fixed-size buffer (100 bytes) and a constant number of registers, independent of the input size $m$.|

## AddingBigNumber: Summation of Multi-Digit Numbers
This program reads two arbitrarily long numbers (up to 65534 digits) as strings from standard input and calculates their decimal sum. The calculation is performed using iterative digit-by-digit addition in ASCII format, managing the carry bit explicitly using the R12B register. The result is built in place, moving backward through the dedicated output buffer. This approach avoids built-in CPU decimal arithmetic, providing robust handling for numbers exceeding standard 64-bit limits.

### Computational Complexity
The solution operates on two input strings of lengths $n$ and $m$.
|Metric               |Complexity       |Description|
|---------------------|-----------------|-----------|
|Time&nbsp;Complexity |$O(\max\{m, n\})$|The process involves two sequential loops that iterate over the length of the longest input string, resulting in linear time complexity dependent on the maximum number length.|
|Space&nbsp;Complexity|$O(1)$    |Memory usage is constant, defined by the fixed-size buffers (bufferMaxSize = 65535) and a constant number of registers, independent of the actual number length, up to the maximum buffer size.|

## Rabin-KarpFingerprintSearch: Efficient Pattern Matching using Rolling Hash
This program searches for a specific pattern within a file using the Rabin-Karp string-searching algorithm implemented in pure x86-64 assembly. The high performance of this implementation stems from the use of a rolling hash function combined with a large 64-bit prime modulus ($70000006660000007$) and a prime base ($257$). Instead of comparing strings character by character at every position, the program compares numerical "fingerprints". By utilizing efficient modulo operations and pre-calculating the hash of the pattern, it can skip the vast majority of character-level comparisons, making it significantly faster for large-scale text processing.

### Computational Complexity
The solution operates on a text of length $n$ and a pattern of length $m$.
|Metric               |Complexity|Description|
|---------------------|----------|-----------|
|Time&nbsp;Complexity |$O(n + m)$|In the average and best case, the algorithm runs in linear time. The worst case is $O(n \cdot m)$, but it is practically avoided by the large 64-bit prime modulus.|
|Space&nbsp;Complexity|$O(1)$    |The program uses a fixed-size 16MB buffer and a constant number of registers, maintaining constant space complexity relative to the input file size.|

### Key Performance Driver
- The core of this algorithm's speed is the **Rolling Hash** technique. In a naive search, shifting the search window by one character requires $O(m)$ operations to re-compare or re-hash the entire window. Rolling Hash reduces this to $O(1)$ per shift.