.model tiny
.code
org 100h

SAVE_REGS MACRO
    PUSH AX
	PUSH BX
	PUSH CX
	PUSH DX
	PUSH SI
	PUSH DI
	PUSH BP
    PUSH SP
	PUSH ES
    PUSH DS
	PUSHF
ENDM

RESTORE_REGS MACRO
	POPF
    POP DS
	POP ES
    POP SP
	POP BP
	POP DI
	POP SI
	POP DX
	POP CX
	POP BX
	POP AX
ENDM

Start:

    MOV AX, 3509h               ; AH = 35h, AL = 9h
    INT 21h                     ; ES:[BX] - segment and offset 9 interrupt

    MOV WORD PTR [Old_Int_9], BX
    MOV WORD PTR [Old_Int_9+2], ES

    ; cli
    ; MOV AX, 2509h               ; AH = 25h, AL = 9h
    ; PUSH DS
    ; PUSH CS
    ; POP DS
    ; MOV DX, OFFSET New_Int_9    ; DS:[DX] - segment and offset NEW 9 interrupt
    ; INT 21h
    ; POP DS
    ; sti

    ; Expectation:
	; 	MOV AH, 00h			; function take one click
	; 	INT 16h				;
	; 	CMP AL, 13			; "Enter"
	; 	JNE Expectation		;



    ; cli
	; MOV AX, 2509h           ; AH = 25h, AL = 9h
    ; PUSH DS
    ; LDS DX, [Old_Int_9]     ; DS:[DX] = Old_Int_9
    ; INT 21h
    ; POP DS
    ; sti


    cli
    mov ax, 2509h
    lea dx, New_Int_9
    int 21h
    sti

    ; MOV AL, 58h
    ; OUT 60h, AL
    ; int 09h
    ; CMP Window_Visible, 0
    ; JE Finish

    ; CALL Restore_Screen
    ; MOV Window_Visible, 0
    ; MOV Saved_Counter, 0

    mov ax, 3100h
    lea dx, EOP
    shr dx, 2
    inc dx
    int 21h

    ; Finish:
    ;     MOV AX, 4C00h           ; finish
    ;     INT 21h




New_Int_9:

    SAVE_REGS

    IN AL, 60h              ; in AL from 60 port
    CMP AL, Hot_Key
    JNE Exit_New_Int_9

    TEST AL, 10000000b      ; 7 bit = 0 - pressing (1 - letting go)
    JNZ Exit_New_Int_9

    PUSH CS
    POP DS

    CMP CS:Window_Visible, 0
    JE Show_Window

    CALL Restore_Screen
    MOV CS:Window_Visible, 0
    MOV CS:Saved_Counter, 0
    JMP Exit_New_Int_9

    Show_Window:
        CALL Print_Window

        CALL Print_Registers

        CALL Print_Flags

        MOV CS:Window_Visible, 1

    Exit_New_Int_9:

    RESTORE_REGS

    db 0EAh
    Old_Int_9         dd 0




;--------------------------------------------------------------------
; Print_Flags - writes the names of flags and their meanings
;
; Input:   none
;
; Output:  none
;--------------------------------------------------------------------

Print_Flags:
    SAVE_REGS

    PUSHF
    PUSHF
    PUSHF
    PUSHF
    PUSHF
    PUSHF
    PUSHF
    PUSHF

    MOV AL, 1               ; number line
    MOV AH, 76              ; number column
    CALL Calculate_Offset

    MOV BH, 30h             ; attribute
    XOR BP, BP
    XOR SI, SI

    MOV CX, 8

    Record_Meaning_Flag:

        MOV BL, CS:Names_Flags[BP]         ;
        MOV ES:[DI], BX                 ; name flag

        MOV ES:[DI+2], 303Dh            ; '='

        POP AX
        AND AX, CS:Masks_Flags[SI]
        CMP AX, 0
        JNE Record_One

        MOV ES:[DI+4], 3030h
        JMP Next_Record_Meaning_Flag

        Record_One:
            MOV ES:[DI+4], 3031h

        Next_Record_Meaning_Flag:

        INC BP
        ADD SI, 2
        ADD DI,160

        LOOP Record_Meaning_Flag


    RESTORE_REGS

    RET




;--------------------------------------------------------------------
; Print_Registers - writes the names of the registers and their values
;
; Input:   none
;
; Output:  none
;--------------------------------------------------------------------

Print_Registers:

    SAVE_REGS

    PUSH AX                 ; push for ip

    PUSH CS
    PUSH SS
    PUSH ES
    PUSH DS

    PUSH SP

    PUSH BP
    PUSH DI
    PUSH SI
    PUSH DX
    PUSH CX
    PUSH BX
    PUSH AX

    MOV BP, SP

    SUB WORD PTR SS:[BP+14], 26     ; change sp

    MOV AX, SS:[BP+62]
    SUB AX, 3
    MOV SS:[BP+24], AX              ; change ip

    MOV AL, 1               ; number line
    MOV AH, 80              ;
    SUB	AH, 15		        ; number column
    CALL Calculate_Offset

    MOV BH, 30h             ; attribute
    XOR BP, BP

    MOV CX, 13

    Record_One_Register:
        POP AX
        CALL Print_Meaning_Register
        LOOP Record_One_Register

    RESTORE_REGS

    RET




;--------------------------------------------------------------------
; Print_Meaning_Register - writes the name of the register and its value
;
; Input:   ES:[DI] - offset to start recording
;          AX      - meaning
;          BH      - attribute
;          BP      - offset in Names_Registers
;
; Output:  DI      - NEW offset to start recording
;          BP      - NEW offset in Names_Registers
;--------------------------------------------------------------------

Print_Meaning_Register:

	PUSH AX
    PUSH BX
    PUSH CX
	PUSH DX
	PUSH SI
	PUSH ES
	PUSHF

    MOV BL, CS:Names_Registers[BP]
    MOV ES:[DI], BX

    MOV BL, CS:Names_Registers[BP+1]
    MOV ES:[DI+2], BX

    ADD BP, 2
    ADD DI, 6
    MOV CX, 4
    MOV SI, 16


    Breakdown_numbers:
        XOR DX, DX

        DIV SI              ; ax = whole part, dx = remainder (0..15)
        PUSH DX

        LOOP Breakdown_numbers

    MOV CX, 4

    Print_Digit:
        POP DX
        CMP DL, 9
        JA Letter

        ADD DL, 30h                 ; + '0'
        JMP Record_Digit

        Letter:
            ADD DL, 37h             ; - 10 + 'A'

        Record_Digit:
            MOV DH, 30h             ; attribute
            MOV ES:[DI], DX
            ADD DI, 2
            LOOP Print_Digit

    ADD DI, 146                     ; + (160 - 7*2)

    POPF
	POP ES
    POP SI
	POP DX
	POP CX
    POP BX
    POP AX

    RET




;--------------------------------------------------------------------
; Print_Window - draws a filled turquoise rectangle with a white
;                double border and two compartments
;
; Input:   none
;
; Output:  none
;--------------------------------------------------------------------

Print_Window:

	SAVE_REGS

	MOV BX, 3F20h         	; BX = attribute + symbol (white on light blue space)

	MOV AL, 0				; number line
    MOV DX, 17				; vertical length

	MOV CX, 18				; horizontal lenght
    MOV AH, 80              ;
    SUB	AH, CL		        ; number column

    CALL Print_Rectangle

	CALL Print_Frame

    MOV AH, 79
    SUB AH, 4
    CALL Calculate_Offset
    MOV ES:[DI], 3FD1h

    INC AL
    MOV CX, DX
    SUB CX, 2
    MOV BX, 3FB3h
    CALL Print_Column

    MOV AL, 16
    CALL Calculate_Offset
    MOV ES:[DI], 3FCFh

	RESTORE_REGS

	RET




;--------------------------------------------------------------------
; Print_Rectangle - draws a rectangle of symbol, saves old values ​​and
;					offsets cells in Array_Values and Array_Offsets
;
; Input:   AL = line (0-24)
;          AH = column (0-79)
;          BX = word (BH = attribute, BL = symbol)
;          CX = horizontal length (from 0 to 80-AL)
;          DX = vertical length (from 0 to 25-AH)
;
; Output:  none
;--------------------------------------------------------------------

Print_Rectangle:

	JCXZ Finish_Print_Rectangle

	CMP DX, 0
	JE Finish_Print_Rectangle

	SAVE_REGS

	CALL Calculate_Offset
	MOV AX, BX				; AX = attribute + symbol

	Repeat_New_Line:

		PUSH CX

		Saved_Record_Symbol_Line:

			MOV SI, CS:Saved_Counter
			SHL SI, 1

			MOV CS:Array_Offsets[SI], DI

			MOV BX, ES:[DI]
			MOV CS:Array_Values[SI], BX

			INC CS:Saved_Counter

			MOV ES:[DI], AX
			ADD DI, 2

			LOOP Saved_Record_Symbol_Line

		POP CX

		ADD DI, 160			; new line

		SUB DI, CX			;
		SUB DI, CX			; move start

		DEC DX
		CMP DX, 0
		JNE Repeat_New_Line

	RESTORE_REGS

	Finish_Print_Rectangle:

		RET




;--------------------------------------------------------------------
; Print_Frame - draws a rectangular two-lane frame
;
; Input:   AL = line (0-24)
;          AH = column (0-79)
;          BH = attribute
;          CX = horizontal length (from 0 to 80-AL)
;          DX = vertical length (from 0 to 25-AH)
;
; Output:  none
;--------------------------------------------------------------------

Print_Frame:

	JCXZ Finish_Print_Frame

	CMP DX, 0
	JE Finish_Print_Frame

	SAVE_REGS

	MOV BL, 0CDh
	CALL Print_Line

	ADD AL, DL
	SUB AL, 1
	CALL Print_Line

	MOV BL, 0BAh
	SUB AL, DL
	ADD AL, 1
	XCHG CX, DX
	CALL Print_Column

	ADD AH, DL
	SUB AH, 1
	CALL Print_Column
	SUB AH, DL
	ADD AH, 1
	XCHG CX, DX

	CALL Calculate_Offset
	MOV BL, 0C9h
	MOV ES:[DI], BX

	ADD DI, CX
	ADD DI, CX
	SUB DI, 2
	MOV BL, 0BBh
	MOV ES:[DI], BX

	ADD AL, DL
	DEC AL
	CALL Calculate_Offset
	MOV BL, 0C8h
	MOV ES:[DI], BX

	ADD DI, CX
	ADD DI, CX
	SUB DI, 2
	MOV BL, 0BCh
	MOV ES:[DI], BX

	RESTORE_REGS

	Finish_Print_Frame:

		RET




;--------------------------------------------------------------------
; Print_Column - draws a vertical column of symbol
;
; Input:   AL = line (0-24)
;          AH = column (0-79)
;          BX = word (BH = attribute, BL = symbol)
;          CX = vertical length (from 0 to 25-AH)
;
; Output:  none
;--------------------------------------------------------------------

Print_Column:

	JCXZ Finish_Print_Column

	SAVE_REGS

	CALL Calculate_Offset
	MOV AX, BX				; AX = attribute + symbol

	Record_Symbol_Column:

		MOV ES:[DI], AX
		ADD DI, 160

		LOOP Record_Symbol_Column

	RESTORE_REGS

	Finish_Print_Column:

		RET




;--------------------------------------------------------------------
; Print_Line - draws a horizontal line of symbol
;
; Input:   AL = line (0-24)
;          AH = column (0-79)
;          BX = word (BH = attribute, BL = symbol)
;          CX = horizontal lenght (from 0 to 80-AL)
;
; Output:  none
;--------------------------------------------------------------------

Print_Line:

	JCXZ Finish_Print_Line

	SAVE_REGS

	CALL Calculate_Offset
	MOV AX, BX				; AX = attribute + symbol

	CLD 					; DF = 0 (right)
	REP STOSW				; AX in ES:[DI] and DI+=2

	RESTORE_REGS

	Finish_Print_Line:

		RET




;--------------------------------------------------------------------
; Restore_Screen - restores all saved screen cells from Array_Values
;                  and Array_Offsets
;
; Input:   AL = line (0-24)
;          AH = column (0-79)
;          BX = word (BH = attribute, BL = symbol)
;          CX = length line (from 0 to 80-AL)
;
; Output:  none
;--------------------------------------------------------------------

Restore_Screen:

    SAVE_REGS

	MOV CX, CS:Saved_Counter
    JCXZ Finish_Restore_Screen

    MOV AX, 0B800h
    MOV ES, AX
	XOR SI, SI

	Record_Saved_Symbol:

		MOV BX, CS:Array_Offsets[SI]	; offset
		MOV AX, CS:Array_Values[SI]	; word
		MOV ES:[BX], AX
		ADD SI, 2

		LOOP Record_Saved_Symbol

	Finish_Restore_Screen:

		RESTORE_REGS

		RET




;--------------------------------------------------------------------
; Calculate_Offset - computes byte offset in video memory and sets ES
;
; Input:   AL = line (0-24)
;          AH = column (0-79)
;
;
; Output:  ES = B800
;          DI = 80 * line + column
;--------------------------------------------------------------------

Calculate_Offset:

	PUSH AX
	PUSH CX
	PUSH DX
	PUSHF

	MOV DL, AH				;
	XOR DH, DH				; DX = 00DL

	MOV CL, 80				; CL = 80
	MUL CL					; AX = AL * CL

	ADD AX, DX				; AX = 80 * line + column
	SHL AX, 1				; AX *= 2

	MOV DI, AX				; DI = position

	MOV AX, 0B800h			;
	MOV ES, AX				; ES = B800

	POPF
	POP DX
	POP CX
	POP AX

	RET



Data:
    Hot_Key           equ 58h               ; scan code F12

    Window_Visible    dw 0                  ; 0 - repaid, 1 - withdrawn
    Array_Offsets     dw 8612 dup (0)		; max 17*18 = 306 cell
	Array_Values      dw 8612 dup (0)
	Saved_Counter     dw 0
    Names_Registers   db 'axbxcxdxsidibpspdsessscsip'
    Names_Flags       db 'czsopaid'
    Masks_Flags       dw 0001h, 0040h, 0080h, 0800h, 0004h, 0010h, 0200h, 0400h


EOP:

end Start


