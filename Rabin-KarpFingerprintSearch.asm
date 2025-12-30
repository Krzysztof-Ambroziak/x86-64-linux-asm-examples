format ELF64 executable

; --- System Call Numbers ---
SYS_READ = 0
SYS_WRITE = 1
SYS_OPEN = 2
SYS_CLOSE = 3
SYS_LSEEK = 8
SYS_EXIT = 60

; --- File Constants ---
STDOUT = 1
STDERR = 2
O_RDONLY = 0
SEEK_SET = 0
SEEK_END = 2

; --- Error Codes ---
ENOENT = 2      ; No such file or directory
EACCES = 13     ; Permission denied
EARGSNUM = 101  ; Wrong number of arguments
EZEROS   = 102  ; Zero size file
ENOPAT = 103    ; Empty search pattern
ENOFOUND = 104  ; Pattern not found

; --- Algorithm Constants ---
BUFFER_SIZE  = 0x1000000          ; 16 777 216
BASE         = 257                ; Prime number
Q            = 70000006660000007  ; Duża liczba pierwsza

; ./Rabin-KarpFingerprintSearch path pattern
entry _start

segment readable executable
_start:
    ; Sprawdza czy podano dwa argumenty wywołania
    cmp dword[rsp], 3
    mov rax, -EARGSNUM
    jnz _errorHandler
    
    ; Otwiera plik do odczytu
    mov rax, SYS_OPEN
    mov rdi, [rsp + 16]
    mov rsi, O_RDONLY
    syscall
    
    test rax, rax
    js _errorHandler
    mov r12, rax                       ; R12 := Deskryptor otwartego pliku
    
    ; Odczytuje wielkość pliku (długość tekstu)
    mov rax, SYS_LSEEK
    mov rdi, r12
    xor rsi, rsi
    mov rdx, SEEK_END
    syscall
    mov r13, rax                       ; R13 := Długość tekstu (rozmiar pliku)
    mov rax, SYS_LSEEK
    mov rdx, SEEK_SET
    syscall
    
    ; Odczytuje długość wzorca
    mov rdi, [rsp + 3*8]
    call _strlen
    
    mov rdi, r12                       ; RDI := deskryptor pliku
    mov rsi, [rsp + 3*8]               ; RSI := Wskaźnik na wzorzec
    mov rdx, r13                       ; RDX := Długość tekstu
    mov rcx, rax                       ; RCX := Długość wzorca
    mov r8, BASE                       ; R8  := Podstawa
    mov r9, Q                          ; R9  := Duża liczba pierwsza
    call _rabinKarpMatcher
    push rax
    
    ; Zamyka plik
    mov rax, SYS_CLOSE
    mov rdi, r12
    syscall
    
    pop rax
    test rax, rax
    js _errorHandler
    
    mov rax, SYS_WRITE
    mov rdi, STDOUT
    lea rsi, [patternFoundMessage]
    mov rdx, patternFoundMessageSize
    syscall
    xor eax, eax                       ; Jesli znaleziono, to kończy z kodem wyjścia 0
    jmp _exit

_errorHandler:
    neg rax
    cmp rax, ENOENT
    je _enoent
    cmp rax, EACCES
    je _eacces
    cmp rax, EARGSNUM
    je _eargsnum
    cmp rax, EZEROS
    je _ezeros
    cmp rax, ENOPAT
    je _enopat
    cmp rax, ENOFOUND
    je _enofound
_enoent:
    lea rsi, [enoentMessage]
    mov rdx, enoentMessageSize
    jmp _printError
_eacces:
    lea rsi, [eaccesMessage]
    mov rdx, eaccesMessageSize
    jmp _printError
_eargsnum:
    lea rsi, [eargsnumMessage]
    mov rdx, eargsnumMessageSize
    jmp _printError
_ezeros:
    lea rsi, [ezerosMessage]
    mov rdx, ezerosMessageSize
    jmp _printError
_enopat:
    lea rsi, [enopatMessage]
    mov rdx, enopatMessageSize
    jmp _printError
_enofound:
    lea rsi, [enofoundMessage]
    mov rdx, enofoundMessageSize
    jmp _printError
_printError:
    push rax
    mov eax, SYS_WRITE
    mov edi, STDERR
    syscall
    pop rax
    
_exit:
    mov rdi, rax
    mov rax, SYS_EXIT                            ; RDI będzie ustawione wcześniej.
    syscall

; _strlen - Oblicza długość łańcucha znaków
; RDI := adres pierwszego znaku (&str[0])
; RAX := długość łańcucha
_strlen:
    xor eax, eax
    cmp byte[rdi], 0
    je _endStrLoop
_strLoop:
    inc rax
    cmp byte [rdi + rax], 0
    jne _strLoop
_endStrLoop:
    ret

; _hashCompute - Oblicza hash wzorca.
; RDI := Wskaźnik na początek wzorca
; RSI := Długość wzorca
; RDX := Podstawa B
; RCX := Duża liczba pierwsza Q
; RAX := Hash z wzorca
_hashCompute:
;    movzx eax, byte[rdi + 1]
;    test al, al
;    mov al, byte[rdi]
    movzx eax, byte[rdi]
    dec esi
    jz .hashComputeExit
    push rbx
    push r12
    mov r12d, edx                       ; R8 := podstawa B
    xor edx, edx
    .hashComputeLoop:                  ; Dla i-tej iteracji:
    mul r12                            ; RAX := a_i * B
    inc rdi                            ; Przesuwamy wskaźnik na kolejną literę wzorca
    movzx ebx, byte[rdi]               ; RBX := a_{i+1}
    add rax, rbx                       ; RAX := RAX + a_{i+1} (RBX)
    div rcx                            ; Dzielimy wynik przez dużą liczbę pierwszą Q
    mov rax, rdx                       ; RAX := RAX mod Q
    dec rsi                            ; Zmniejszamy licznik
    jnz .hashComputeLoop               ; Jeśli spadnie do zera, to DEC automatycznie ustawi flagę ZF (nie musimy stosować instrukcji TEST)
    pop r12
    pop rbx
    .hashComputeExit:
    ret

; _maxBasePower - Oblicza podstawę B w największej potędze dla hasha modulo Q (P := B^{k-1} mod Q).
; RDI := Podstawa B
; RSI := Długość wzorca k
; RDX := Moduł Q
; RAX := Modulo Q z podstawy P pomnożonej k-1 razy przez siebie
_maxBasePower:
    mov eax, 0x01
    dec rsi
    jz _maxBasePowerExit
    mov rcx, rdx
    _maxBasePowerLoop:
    mul rdi
    div rcx
    mov rax, rdx
    dec rsi
    jnz _maxBasePowerLoop
_maxBasePowerExit:
    ret

; _rollHash - Oblicza nowy hash z poprzedniego
; RDI := Poprzedni hash H_old
; RSI := Litera usuwana c_k
; RDX := Nowa litera c_(k+m)
; RCX := Stała pre-computed B^(m-1)
; R8  := Podstawa B
; R9  := Duża liczba pierwsza Q
; RAX := Hash
_rollHash:
    push r12
    mov r12d, edx
    mov eax, esi
    mul rcx
    div r9
    mov rax, rdi
    sub rax, rdx
    jns .rollHashNoUnderflow
    add rax, r9
    .rollHashNoUnderflow:
    mul r8
    add rax, r12
    div r9
    mov rax, rdx
    pop r12
    ret

; _fillBufferFrom - Wypełnia bufor danymi z pliku od pozycji kursora
; [Parametry]:
; RDI := Deskryptor pliku
; RSI := Pozycja od początku pliku
; [Wyjście]:
; RAX := Ilość wczytanych bajtów
_fillBufferFrom:
    mov eax, SYS_LSEEK
    mov edx, SEEK_SET
    syscall
    mov rax, SYS_READ
    lea rsi, [buffer]
    mov edx, BUFFER_SIZE
    syscall
    ret

; _rabinKarpMatcher - Szuka wystąpienia wzorca w podanym przez deskryptor pliku.
; RDI := Deskryptor pliku
; RSI := Łańcuch wzorca
; RDX := Wielkość pliku
; RCX := Długość wzorca
; R8  := Podstawa B
; R9  := Duża liczba pierwsza dla operacji modulo
; RAX := Indeks pierwszego wystąpienia wzorca. -1 w przypadku nieodnalezienia wzorca
_rabinKarpMatcher:
    ; Zachowuje rejestry callee-saved
    push rbx
    push r12
    push r13
    push r14
    push r15
    ; Sprawdza wstępnie długości tekstu i wzorca
    test rdx, rdx                      ; Sprawdza wielkość pliku
    jz .rkmZeroSizeFile
    test rcx, rcx                      ; Sprawdza długość wzorca
    jz .rkmEmptyPattern
    cmp rdx, rcx                       ; Sprawdza czy długość wzorca mieści się w tekście
    js .rkmNoFound
    ; Oblicza hash wzorca
    push rdi
    push rsi
    push rdx
    push rcx
    mov rdi, rsi                       ; Łańcuch wzorca
    mov esi, ecx                       ; Wielkość wzorca
    mov edx, r8d                       ; Podbstawa B
    mov rcx, r9                        ; Duża liczba pierwsza Q
    call _hashCompute
    mov rbx, rax                       ; RBX := Hash wzorca
    ; Wczytuje pierwszy fragment do bufora
    mov rax, SYS_READ
    mov rdi, [rsp + 24]
    lea rsi, [buffer]
    mov edx, BUFFER_SIZE
    syscall
    ; Oblicza hash z pierwszych m liter bufora
    lea rdi, [buffer]
    mov rsi, [rsp]
    mov edx, r8d
    mov rcx, r9
    call _hashCompute
    mov r10, rax                       ; R10 := Hash porównywanego tekstu
    ; Oblicza $B^{m-1}$ dla wzorca długości $m$
    mov edi, r8d
    mov rsi, [rsp]
    mov rdx, r9
    call _maxBasePower
    mov r11, rax                       ; R11 := $B^{m-1} mod Q$
    ; Przywraca rejestry
    pop rcx
    pop rdx
    pop rsi
    pop rdi
    
    xor r12d, r12d                     ; R12 := Indeks iteracji
    mov r13, rdx                       ; R13 := Maksymalna ilość powtórzeń pętli
    sub r13, rcx
    inc r13
    mov r14d, ecx                      ; R14 := Offset bufora
.rkmLoop:
    ; RDI := Deskryptor pliku
    ; RSI := Wzorzec
    ; RDX := Długość teksu
    ; RCX := Długość wzorca
    ; R8  := Baza B
    ; R9  := Duża liczba pierwsza Q
    ; RBX := Hash wzorca
    ; R10 := Hash tekstu z bufora
    ; R11 := B^{m-1} mod Q
    ; R12 := Indeks iteracji
    ; R13 := Maksymalna ilość iteracji
    ; R14 := Offset bufora
    cmp rbx, r10
    jne .rkmNextRollHash
    push rdi
    push rsi
    push rcx
    lea rdi, [buffer + r14]
    sub rdi, rcx
    repe cmpsb
    pop rcx
    pop rsi
    pop rdi
    jnz .rkmNextRollHash
    mov rax, r12
    jmp .rkmEnd

    ; "Zdejmuje" najstarszą literę z hasha i "dodaje" nową
    .rkmNextRollHash:
    push rdi
    push rsi
    push rdx
    push rcx
    mov rdi, r10
    lea rsi, [buffer + r14]
    sub rsi, rcx
    movzx esi, byte[rsi]
    movzx edx, byte[buffer + r14]
    mov rcx, r11
    call _rollHash
    mov r10, rax
    pop rcx
    pop rdx
    pop rsi
    pop rdi
    ;Zwiększa liczniki iteracji oraz offset bufora
    inc r12
    inc r14d
    ; Uzupełnia bufor nowymi danymi tekstu jeśli osiągnięto koniec bufora
    cmp r14d, BUFFER_SIZE
    jnz .rkmIterationCounterCheck      ; Jeśli nie, to kontynuuje iterację
    push rsi
    push rdx
    push rcx
    push r11
    mov rsi, r12
    call _fillBufferFrom
    pop r11
    pop rcx
    pop rdx
    pop rsi
    mov r14d, ecx
    ; Sprawdza czy wykonano wszystkie iteracje
    .rkmIterationCounterCheck:
    cmp r13, r12
    jnz .rkmLoop
    ; Jeśli przeiterowano maksymalną ilość razy, to nie znaleziono wzorca
    jmp .rkmNoFound
.rkmZeroSizeFile:
    mov rax, -EZEROS
    jmp .rkmEnd
.rkmEmptyPattern:
    mov rax, -ENOPAT
    jmp .rkmEnd
.rkmNoFound:
    mov rax, -ENOFOUND
    jmp .rkmEnd
.rkmEnd:
    ; Przywraca rejestry callee-saved
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

segment readable writable
    buffer rb BUFFER_SIZE

segment readable
    enoentMessage db 'No such file or directory', 0Ah
    enoentMessageSize = $ - enoentMessage
    eaccesMessage db 'Permission denied', 0Ah
    eaccesMessageSize = $ - eaccesMessage
    eargsnumMessage db 'Wrong number of arguments', 0Ah
    eargsnumMessageSize = $ - eargsnumMessage
    ezerosMessage db 'Zero size file', 0Ah
    ezerosMessageSize = $ - ezerosMessage
    enopatMessage db 'Empty search pattern', 0Ah
    enopatMessageSize = $ - enopatMessage
    enofoundMessage db 'Pattern not found', 0Ah
    enofoundMessageSize = $ - enofoundMessage
    patternFoundMessage db 'Pattern has been found!', 0Ah
    patternFoundMessageSize = $ - patternFoundMessage
