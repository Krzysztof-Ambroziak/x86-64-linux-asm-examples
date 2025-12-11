format ELF64 executable

bufferMaxSize = 65535

entry _start

segment readable executable
_start:
    ; Wyświetla pytanie.
    mov rax, 1
    mov rdi, 1
    lea rsi, [firstQuestion]
    mov rdx, firstQuestionSize
    syscall

    ; Wczytuje pierwszą liczbę.
    xor al, al
    xor dil, dil
    lea rsi, [numberA]
    mov dx, bufferMaxSize
    syscall

    ; Analiza wczytanego tekstu
    dec ax
    jz _end
    movzx r8, ax                       ; R8 := ilość cyfr w A
    lea r9, [numberA]                  ; R9 := adres A

    ; Wyświetla pytanie.
    mov ax, 1
    mov dil, 1
    lea rsi, [secondQuestion]
    mov dx, secondQuestionSize
    syscall

    ; Wczytuje drugą liczbę.
    xor al, al
    xor dil, dil
    lea rsi, [numberB]
    mov dx, bufferMaxSize
    syscall

    ; Analiza wczytanego tekstu
    dec ax
    jz _end
    movzx r10, ax                      ; R10 := ilość cyfr w B
    lea r11, [numberB]                 ; R11 := adres B

    ; Zmienia rejestry tak, żeby R8W (długość) i R9 (adres) wskazywały dłuższegy łańcuch
    cmp r8w, r10w
    jae _offsetsPreparing
    xchg r8w, r10w
    xchg r9, r11

    ; Ustawa wskaźniki na końce łańcuchów (po ostatniej cyfrze)
_offsetsPreparing:
    lea rsi, [sum + bufferMaxSize]     ; Wskaźnik wyniku
    mov rax, r9                        
    add rax, r8                        ; Wskaźnik dłuższej liczby
    mov rbx, r11
    add rbx, r10                       ; Wskaźnik krótszej liczby
    mov rcx, r10                       ; Ilość przebiegów pętli (ilość znaków krótszego łańcucha)

    xor r12b, r12b                     ; R12 := przeniesienie (Carry)

_mainLoop:
    ; Konwertuje cyfry ASCII na reprezentacje bitowe  [ 39 ]
    mov dil, [rax - 1]
    add dil, [rbx - 1]
    add dil, r12b

    and dil, 0x1f                      ; Usuwa bitowy prefix z dodawania dwóch znaków ASCII (011x xxxx)
    xor r12b, r12b

    ; Jeśli A[i]+B[j]+Carry >= 10
    cmp dil, 10
    jc _digitOk
    sub dil, 10
    mov r12b, 1

_digitOk:
    ; Zapisuje wynik dodawania jako znak ASCII
    or dil, 0x30
    mov [rsi - 1], dil

    ; Przygotowuje wskaźniki do następnej iteracji
    dec rax
    dec rbx
    dec rsi
    loop _mainLoop

; KONIEC KRÓTSZEJ  LICZBY

    mov cx, r8w
    sub cx, r10w
    jecxz _checkFinalCarry

_remnantDigitLoop:
    ; Konwertuje cyfrę ASCII na reprezentację bitową
    mov dil, [rax - 1]
    add dil, r12b

    and dil, 0x0f                      ; Usuwa bitowy prefix z dodawania dwóch znaków ASCII (011x xxxx)

    ; Ustawia nową wartość dla przeniesienia
    xor r12b, r12b

    ; Jeśli A[i]+Carry >= 10
    cmp dil, 10
    jc _remnantDigitOk
    sub dil, 10
    mov r12b, 1

_remnantDigitOk:
    ; Zapisuje wynik dodawania jako znak ASCII
    or dil, 0x30
    mov [rsi - 1], dil

    ; Przygotowuje wskaźniki do następnej iteracji
    dec rax
    dec rsi
    loop _remnantDigitLoop

    ; Sprawdza przeniesienie z ostatniego dodawania
_checkFinalCarry:
    cmp r12b, 0
    je _resultPrinting
    mov byte[rsi - 1], 0x31
    dec rsi

    inc r8w

    ; Wyświetla wynik
_resultPrinting:
    mov rax, 1
    mov rdi, 1
    mov rdx, r8
    syscall

    ; zakończenie
_end:
    mov rax, 60
    mov rdi, 0
    syscall

segment readable
    firstQuestion db "Podaj pierwszą liczbę: "
    firstQuestionSize = $ - firstQuestion
    secondQuestion db "Podaj drugą liczbę: "
    secondQuestionSize = $ - secondQuestion

segment readable writable
    numberA rb bufferMaxSize
    numberB rb bufferMaxSize
    sum rb bufferMaxSize
