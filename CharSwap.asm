format ELF64 executable
segment readable executable

entry start
start:
    ; Inicjalizacja wykorzystywanych rejestrów
    xor rax, rax
    xor rdi, rdi
    xor rsi, rsi
    xor rdx, rdx

    ; Wyświetlenie zapytania
    mov rax, 1
    mov rdi, 1
    lea rsi, [question]
    mov rdx, questionSize
    syscall

    ; Wczytanie łańcucha znaków do bufora 100 bajtowego
    mov rax, 0
    mov rdi, 0
    lea rsi, [buffer]
    mov rdx, 100
    syscall                            ; Po read() w RAX jest ilość wczytanych bajtów (łącznie z LF)

    mov rcx, rax                       ; Przenosimy ilość bajtów do rcx
    dec rcx                            ; Zmniejszamy o 1 żeby nie przenosić znaku przejścia do nowej linii
    jrcxz koniec                       ; Jeśli ilość cyfr jest 0 (naciśnięto tylko Enter), to omijamy pętlę i przechodzimy do zakończenia

    dec rcx
    jrcxz poZamianie                   ; Jeśli jest tylko jedna cyfra, to też nie trzeba nic zamieniać

    inc rcx
    shr rcx, 1                         ; Dzielimy tą wartość przez 2 zaokrąglając w dół (ilość zamian miejscami)
                                       ; Np.: dla '2641': 4/2=2; dla '26418': 5/2=2

    ; Offsety indeksów
    xor rbx, rbx                       ; Wskaźnik początkowy. [RSI + RBX] wskazuje indeks początkowy
    mov rdx, rax                       ; Wskaźnik końcowy. [RSI + RDX] wskazuje indeks końcowy
    dec rdx
    dec rdx

petla:
    mov r8b, [rsi + rbx]               ; Do R8B przenosimy cyfrę z początkowego wskaźnika
    mov r9b, [rsi + rdx]               ; Do R9B przenosimy cyfrę z końcowego wskaźnika
    mov [rsi + rbx], r9b
    mov [rsi + rdx], r8b
    inc rbx                            ; Przesuwamy wskaźnik początkowy na kolejną pozycje
    dec rdx                            ; Przesuwamy wskaźnik końcowy na poprzednią pozycję
    loop petla

poZamianie:
    ; Pokazujemy wynik
    mov rdx, rax                       ; RAX cały czas zawiera oryginalną długość wczytanego łańcucha (łącznie ze znakiem LF)
    mov rax, 1
    mov rdi, 1
    lea rsi, [buffer]
    syscall

koniec:
    ; Kończymy program poprzez exit()
    mov rax, 60
    mov rdi, 0
    syscall

segment readable
    question db "Podaj liczbę: "
    questionSize = $ - question

segment readable writable
    buffer rb 100
